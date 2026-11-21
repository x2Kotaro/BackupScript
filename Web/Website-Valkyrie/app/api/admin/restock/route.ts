import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { arrayOf, id, inputErrorMessage, isRecord, readJson, str } from "@/lib/security/input";

// POST: Add license keys to a product
export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "restock");
    if (denied) return denied;

    try {
        const body = await readJson(req, { maxBytes: 3_000_000 });
        if (!isRecord(body) || !Array.isArray(body.keys) || body.keys.length === 0) {
            return NextResponse.json({ error: "กรุณาระบุ Product ID และ License Keys" }, { status: 400 });
        }

        // productId must be an id string (not a Prisma filter object) and every
        // key a bounded string; a non-string key used to crash on .trim().
        let productId: string;
        let keys: string[];
        try {
            productId = id(body.productId, "productId");
            keys = arrayOf(body.keys, "keys", (v, f) => str(v, f, { max: 500 }), { max: 5000 });
        } catch (error) {
            const message = inputErrorMessage(error);
            if (message) return NextResponse.json({ error: message }, { status: 400 });
            throw error;
        }

        // Verify product exists
        const product = await (prisma as any).product.findUnique({ where: { id: productId } });
        if (!product) {
            return NextResponse.json({ error: "ไม่พบสินค้า (Product not found)" }, { status: 404 });
        }

        // Filter empty keys
        const validKeys = keys.map((k: string) => k.trim()).filter((k: string) => k.length > 0);
        if (validKeys.length === 0) {
            return NextResponse.json({ error: "ไม่พบ License Key ที่ถูกต้อง" }, { status: 400 });
        }

        // Create keys and update product stock in a transaction
        let result;
        try {
            result = await prisma.$transaction(async (tx) => {
                const db = tx as any;
                if (!db.productKey || !db.product) throw new Error("Models missing");

                const keysToCreate = validKeys.map((item: string) => {
                    const parts = item.split('|');
                    return {
                        productId,
                        key: parts[0].trim(),
                        note: parts[1] ? parts[1].trim() : null,
                        status: "available",
                    };
                });

                const createdKeys = await db.productKey.createMany({
                    data: keysToCreate,
                });

                await db.product.update({
                    where: { id: productId },
                    data: { stock: { increment: validKeys.length } },
                });

                return createdKeys;
            });
        } catch (txError) {
            console.log("Restock POST: Falling back to Raw SQL");
            const now = new Date().toISOString().slice(0, 19).replace('T', ' ');

            for (const item of validKeys) {
                const parts = item.split('|');
                const key = parts[0].trim();
                const note = parts[1] ? parts[1].trim() : null;
                const id = `ck${Math.random().toString(36).substr(2, 9)}`;

                await prisma.$executeRaw`
                    INSERT INTO "ProductKey" (id, "productId", "key", note, status, "createdAt") 
                    VALUES (${id}, ${productId}, ${key}, ${note}, 'available', ${new Date()})
                `;
            }

            await prisma.$executeRaw`
                UPDATE "Product" SET stock = stock + ${validKeys.length} WHERE id = ${productId}
            `;

            result = { count: validKeys.length };
        }

        return NextResponse.json({
            success: true,
            message: `เพิ่ม ${validKeys.length} keys สำเร็จ`,
            count: validKeys.length,
        });
    } catch (error: any) {
        console.error("Restock API Error:", error);
        return NextResponse.json({
            error: `เกิดข้อผิดพลาด: ${error.message || "Internal Server Error"}`,
        }, { status: 500 });
    }
}

// GET: Get keys for a product (with optional productId query param)
export async function GET(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "restock");
    if (denied) return denied;

    try {
        const { searchParams } = new URL(req.url);
        const productId = searchParams.get("productId");

        const where: any = {};
        if (productId) where.productId = productId;

        let keys;
        const db = prisma as any;
        try {
            if (!db.productKey) throw new Error("Model missing");
            keys = await db.productKey.findMany({
                where,
                orderBy: { createdAt: "desc" },
                take: 200,
                include: {
                    product: { select: { id: true, name: true, image: true } },
                    buyer: { select: { id: true, name: true, discordId: true } },
                },
            });
        } catch (err) {
            console.log("Restock GET: Falling back to Raw SQL");
            if (productId) {
                keys = await prisma.$queryRaw`
                    SELECT pk.*, p.name as "productName", p.image as "productImage", b.name as "buyerName", b."discordId" as "buyerDiscordId" 
                    FROM "ProductKey" pk 
                    LEFT JOIN "Product" p ON pk."productId" = p.id 
                    LEFT JOIN "User" b ON pk."soldTo" = b.id 
                    WHERE pk."productId" = ${productId} 
                    ORDER BY pk."createdAt" DESC LIMIT 200
                `;
            } else {
                keys = await prisma.$queryRaw`
                    SELECT pk.*, p.name as "productName", p.image as "productImage", b.name as "buyerName", b."discordId" as "buyerDiscordId" 
                    FROM "ProductKey" pk 
                    LEFT JOIN "Product" p ON pk."productId" = p.id 
                    LEFT JOIN "User" b ON pk."soldTo" = b.id 
                    ORDER BY pk."createdAt" DESC LIMIT 200
                `;
            }
            // Map raw results
            keys = (keys as any[]).map(k => ({
                ...k,
                product: { name: k.productName, image: k.productImage },
                buyer: k.soldTo ? { name: k.buyerName, discordId: k.buyerDiscordId } : null
            }));
        }

        return NextResponse.json(keys);
    } catch (error: any) {
        console.error("Restock GET Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

// DELETE: Delete a single key
export async function DELETE(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "restock");
    if (denied) return denied;

    try {
        const { searchParams } = new URL(req.url);
        const keyId = searchParams.get("id");

        if (!keyId) {
            return NextResponse.json({ error: "Missing key ID" }, { status: 400 });
        }

        const existingKey = await (prisma as any).productKey.findUnique({ where: { id: keyId } });
        if (!existingKey) {
            return NextResponse.json({ error: "Key not found" }, { status: 404 });
        }

        // Only delete available keys
        if (existingKey.status === "sold") {
            return NextResponse.json({ error: "ไม่สามารถลบ Key ที่ขายไปแล้วได้" }, { status: 400 });
        }

        try {
            await prisma.$transaction(async (tx) => {
                const db = tx as any;
                if (!db.productKey || !db.product) throw new Error("Models missing");
                await db.productKey.delete({ where: { id: keyId } });
                await db.product.update({
                    where: { id: existingKey.productId },
                    data: { stock: { decrement: 1 } },
                });
            });
        } catch (txError) {
            console.log("Restock DELETE: Falling back to Raw SQL");
            await prisma.$executeRaw`DELETE FROM "ProductKey" WHERE id = ${keyId}`;
            await prisma.$executeRaw`
                UPDATE "Product" SET stock = stock - 1 WHERE id = ${existingKey.productId}
            `;
        }

        return NextResponse.json({ success: true, message: "ลบ Key สำเร็จ" });
    } catch (error: any) {
        console.error("Restock DELETE Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
