import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { cleanupSoldProductKeys } from "@/lib/product-key-retention";
import { NextResponse } from "next/server";
import { id, isRecord, readJson } from "@/lib/security/input";

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);

    if (!session || !session.user || !(session.user as any).discordId) {
        return NextResponse.json({ error: "โปรดเข้าสู่ระบบก่อนดำเนินการ (Unauthorized)" }, { status: 401 });
    }

    try {
        // Enforce retention policy: remove sold keys older than 30 days.
        await cleanupSoldProductKeys(30);

        // productId must be a plain id string; an object would reach Prisma
        // as a filter and the raw SQL below as a serialized value.
        const body = await readJson(req, { maxBytes: 4_000 });
        let productId: string;
        try {
            productId = id(isRecord(body) ? body.productId : undefined, "productId");
        } catch {
            return NextResponse.json({ error: "ข้อมูลไม่ครบถ้วน (Missing Product ID)" }, { status: 400 });
        }

        // Get Product
        const product = await (prisma as any).product.findUnique({
            where: { id: productId }
        });

        if (!product) {
            return NextResponse.json({ error: "ไม่พบสินค้าที่คุณต้องการ (Product not found)" }, { status: 404 });
        }

        if (product.status !== "active" || !product.isVisible) {
            return NextResponse.json({ error: "สินค้านี้ยังไม่เปิดให้ขาย (Product is not active)" }, { status: 400 });
        }

        if (product.stock <= 0) {
            return NextResponse.json({ error: "สินค้าหมด (Out of stock)" }, { status: 400 });
        }

        // Get User (fresh from DB)
        const user = await prisma.user.findUnique({
            where: { discordId: (session.user as any).discordId }
        });

        if (!user) {
            return NextResponse.json({ error: "ไม่พบข้อมูลผู้ใช้ (User not found)" }, { status: 404 });
        }

        // Check Balance
        if (user.balance < product.price) {
            return NextResponse.json({
                error: `ยอดเงินคงเหลือไม่เพียงพอ (Insufficient balance). ต้องการ: ${product.price}฿ คงเหลือ: ${user.balance}฿`
            }, { status: 400 });
        }

        // Execute Purchase Transaction
        let result;
        try {
            result = await prisma.$transaction(async (tx) => {
                const db = tx as any;
                if (!db.productKey || !db.product) throw new Error("Models missing from tx client");

                // 1. Find an available key for this product
                const availableKey = await db.productKey.findFirst({
                    where: {
                        productId: product.id,
                        status: "available",
                    },
                    orderBy: { createdAt: "asc" }, // FIFO: oldest key first
                });

                if (!availableKey) {
                    throw new Error("สินค้าหมด - ไม่พบ License Key ที่พร้อมขาย (No available keys)");
                }

                // 2. Mark key as sold
                await db.productKey.update({
                    where: { id: availableKey.id },
                    data: {
                        status: "sold",
                        soldTo: user.id,
                        soldAt: new Date(),
                    },
                });

                // 3. Deduct user balance
                const updatedUser = await tx.user.update({
                    where: { id: user.id },
                    data: { balance: { decrement: product.price } }
                });

                // 4. Update product stock and sales
                await db.product.update({
                    where: { id: product.id },
                    data: {
                        stock: { decrement: 1 },
                        sales: { increment: 1 }
                    }
                });

                // 5. Create Transaction record with the purchased key
                const transaction = await db.transaction.create({
                    data: {
                        userId: user.id,
                        type: "purchase",
                        amount: product.price,
                        detail: `ซื้อสินค้า: ${product.name}`,
                        purchasedKey: availableKey.key,
                        purchasedNote: availableKey.note,
                        status: "success"
                    }
                });

                // 6. Log User Activity
                await db.activity.create({
                    data: {
                        userId: user.id,
                        action: "Purchase",
                        details: `ซื้อ ${product.name} ในราคา ${product.price}฿`,
                    }
                });

                // Verification check: if Prisma Client is out of sync, the transaction 
                // might have been created without purchasedKey despite it being in the 'data' object.
                if (!transaction.purchasedKey && availableKey.key) {
                    console.log("Prisma Client out of sync: purchasedKey was stripped. Falling back to Raw SQL.");
                    throw new Error("CLIENT_OUT_OF_SYNC");
                }

                return {
                    transaction,
                    newBalance: updatedUser.balance,
                    key: availableKey.key,
                    productName: product.name,
                };
            });
        } catch (txError: any) {
            console.error("Purchase Transaction Error:", txError);

            if (txError.message.includes("สินค้าหมด")) {
                throw txError;
            }

            console.log("Purchase: Falling back to Raw SQL");

            // Raw SQL Fallback
            // 1. Find available key
            const keys: any[] = await prisma.$queryRaw`
                SELECT * FROM "ProductKey" WHERE "productId" = ${product.id} AND status = 'available' ORDER BY "createdAt" ASC LIMIT 1
            `;

            if (!keys || keys.length === 0) {
                throw new Error("สินค้าหมด - ไม่พบ License Key ที่พร้อมขาย (No available keys)");
            }

            const availableKey = keys[0];

            // Extract key/note with robust casing checks
            const extractedKey = availableKey.key || availableKey.Key || availableKey.licenseKey || availableKey.LICENSEKEY;
            const extractedNote = availableKey.note || availableKey.Note || availableKey.description || "";

            if (!extractedKey) {
                console.error("Key extraction failed from record:", availableKey);
                throw new Error("ระบบไม่สามารถดึงรหัส License Key ได้ (Key field missing in DB)");
            }

            // 2. Perform updates in sequence
            // Mark key as sold
            await prisma.$executeRaw`
                UPDATE "ProductKey" SET status = 'sold', "soldTo" = ${user.id}, "soldAt" = ${new Date()} WHERE id = ${availableKey.id}
            `;

            // Deduct balance
            await prisma.$executeRaw`
                UPDATE "User" SET balance = balance - ${product.price} WHERE id = ${user.id}
            `;

            // Update product stock
            await prisma.$executeRaw`
                UPDATE "Product" SET stock = stock - 1, sales = sales + 1 WHERE id = ${product.id}
            `;

            // Create transaction record
            const transId = `tr${Math.random().toString(36).substr(2, 9)}`;
            await prisma.$executeRaw`
                INSERT INTO "Transaction" (id, "userId", type, amount, detail, "purchasedKey", "purchasedNote", status, "createdAt") 
                VALUES (${transId}, ${user.id}, 'purchase', ${product.price}, ${`ซื้อสินค้า: ${product.name}`}, ${extractedKey}, ${extractedNote}, 'success', ${new Date()})
            `;

            // Log activity
            const actId = `ac${Math.random().toString(36).substr(2, 9)}`;
            await prisma.$executeRaw`
                INSERT INTO "Activity" (id, "userId", action, details, "createdAt") 
                VALUES (${actId}, ${user.id}, 'Purchase', ${`ซื้อ ${product.name} ในราคา ${product.price}฿`}, ${new Date()})
            `;

            result = {
                key: extractedKey,
                productName: product.name,
                newBalance: user.balance - product.price
            };
        }

        return NextResponse.json({
            success: true,
            message: "ซื้อสินค้าสำเร็จ (Purchase successful)",
            data: result
        });

    } catch (error: any) {
        console.error("Purchase API Error:", error);
        return NextResponse.json({
            error: error.message || `เกิดข้อผิดพลาดในการซื้อสินค้า: Internal Server Error`
        }, { status: 500 });
    }
}
