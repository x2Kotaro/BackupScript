import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { DEFAULT_DURATION_DAYS, isLifetimeType, isPremierType } from "@/lib/license";
import { NextResponse } from "next/server";

// Auto-generate redeem codes for a product during restock.
//
// A product is linked to one bot "map" (product.mapName). Each generated code is
// written to BOTH:
//   - redeem_keys  (the Discord bot's table) so the buyer can redeem it in Discord
//   - ProductKey   (the shop) so the code can be sold and delivered on the website
// The code string is the join between the two systems.

function generateCode(): string {
    // Matches the bot's generate_redeem_key(): "Valkyrie-XXXX-XXXX-XXXX".
    // Same alphabet as the bot's CODE_ALPHABET, with the glyphs buyers cannot
    // tell apart left out — O/0, I/1/L, S/5, B/8, Z/2 — because these codes are
    // read off a screen and retyped by hand.
    const chars = "ACDEFGHJKMNPQRTUVWXY34679";
    const block = () => Array.from({ length: 4 }, () => chars[Math.floor(Math.random() * chars.length)]).join("");
    return `Valkyrie-${block()}-${block()}-${block()}`;
}

async function notifyBotLog(payload: {
    actor: string; map_name: string; amount: number; uses: number; duration_days: number | null;
}) {
    const url = process.env.BOT_API_URL;
    const secret = process.env.BOT_API_SECRET;
    if (!url) return; // logging is optional
    try {
        await fetch(`${url.replace(/\/$/, "")}/api/log_generate`, {
            method: "POST",
            headers: { "Content-Type": "application/json", ...(secret ? { Authorization: secret } : {}) },
            body: JSON.stringify(payload),
            // don't let a slow bot hang the restock
            signal: AbortSignal.timeout(4000),
        });
    } catch (e) {
        console.warn("Bot generate-log notify failed:", (e as any)?.message);
    }
}

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "restock");
    if (denied) return denied;

    try {
        const body = await req.json();
        const amount = parseInt(body?.amount, 10);
        const uses = body?.uses ? parseInt(body.uses, 10) : 1;
        const productId = String(body?.productId || "");

        if (!productId) {
            return NextResponse.json({ error: "กรุณาเลือกสินค้า" }, { status: 400 });
        }
        if (!Number.isInteger(amount) || amount < 1 || amount > 500) {
            return NextResponse.json({ error: "จำนวนต้องอยู่ระหว่าง 1 - 500" }, { status: 400 });
        }
        if (!Number.isInteger(uses) || uses < 1) {
            return NextResponse.json({ error: "จำนวนการใช้งานต่อคีย์ไม่ถูกต้อง" }, { status: 400 });
        }

        const product = await prisma.product.findUnique({ where: { id: productId } });
        if (!product) {
            return NextResponse.json({ error: "ไม่พบสินค้า" }, { status: 404 });
        }

        // Two independent axes, same as the bot:
        //   scope    -> "*" (every map) vs one specific mapName
        //   duration -> NULL (permanent) vs a number of days
        const licenseType = product.licenseType || "lifetime";
        const isPremier = isPremierType(licenseType);
        const isLifetime = isLifetimeType(licenseType);

        if (!isPremier && !product.mapName) {
            return NextResponse.json(
                { error: "สินค้านี้ยังไม่ได้ผูกกับแมพของบอท (ตั้งค่า Map Name ในหน้าแก้ไขสินค้าก่อน)" },
                { status: 400 }
            );
        }

        const durationDays = isLifetime ? null : (product.durationDays ?? DEFAULT_DURATION_DAYS);
        if (durationDays !== null && (!Number.isInteger(durationDays) || durationDays < 1)) {
            return NextResponse.json({ error: "จำนวนวันของสินค้านี้ไม่ถูกต้อง (ตั้งค่าในหน้าแก้ไขสินค้า)" }, { status: 400 });
        }

        const mapName = isPremier ? "*" : product.mapName!;

        // A map that ships more than one build sells each build under its own map
        // name ("Haze Seas" and "Haze Seas Kaitan"), and the Map Name field is free
        // text. A typo there is silent and expensive: the codes generate fine, the
        // buyer redeems fine, and the loader then asks about a name no grant was
        // ever written for. Refuse instead, while the mistake is still one field.
        if (!isPremier) {
            const known = await prisma.maps.findFirst({
                where: { map_name: mapName },
                select: { id: true },
            });
            if (!known) {
                const all = await prisma.maps.findMany({
                    select: { map_name: true },
                    orderBy: { map_name: "asc" },
                });
                return NextResponse.json(
                    {
                        error:
                            `ไม่มีแมพ "${mapName}" ในตาราง maps — ` +
                            `แก้ Map Name ให้ตรง หรือเพิ่มแมพก่อน ` +
                            `(node scripts/add-map.mjs "${mapName}"). ` +
                            `แมพที่มี: ${all.map((m) => m.map_name).join(", ") || "-"}`,
                    },
                    { status: 400 }
                );
            }
        }

        const scopeLabel = isPremier ? "Premier · ทุกแมพ" : mapName;
        const planLabel = durationDays === null ? "ถาวร" : `${durationDays} วัน`;

        // created_by is BIGINT NOT NULL in the bot schema; use the admin's Discord id if numeric.
        const discordId = (session!.user as any).discordId as string | undefined;
        const createdBy = discordId && /^\d+$/.test(discordId) ? BigInt(discordId) : BigInt(0);

        // Generate unique-enough codes up front.
        const codes = Array.from({ length: amount }, () => generateCode());

        await prisma.$transaction(async (tx) => {
            for (const code of codes) {
                // Bot side — redeem_keys (raw SQL; not a Prisma model)
                await tx.$executeRaw`
                    INSERT INTO redeem_keys (key_value, map_name, max_uses, current_uses, duration_days, created_by, is_active)
                    VALUES (${code}, ${mapName}, ${uses}, 0, ${durationDays}, ${createdBy}, 1)
                `;
                // Shop side — ProductKey
                await tx.productKey.create({
                    data: {
                        productId,
                        key: code,
                        note: `${scopeLabel} · ${planLabel}`,
                        status: "available",
                    },
                });
            }

            await tx.product.update({
                where: { id: productId },
                data: { stock: { increment: amount } },
            });
        });

        // Best-effort: mirror this generation into the Discord log channel.
        await notifyBotLog({
            actor: (session!.user as any)?.name || "Website Admin",
            map_name: isPremier ? "Premier (all maps)" : mapName,
            amount,
            uses,
            duration_days: durationDays,
        });

        return NextResponse.json({
            success: true,
            message: `สร้าง ${amount} คีย์สำหรับ ${scopeLabel} (${planLabel}) สำเร็จ`,
            count: amount,
            codes,
            durationDays,
        });
    } catch (error: any) {
        console.error("Restock generate error:", error);
        if (/redeem_keys.*doesn't exist|Table.*redeem_keys/i.test(error?.message || "")) {
            return NextResponse.json(
                { error: "ยังไม่มีตาราง redeem_keys — เปิดบอท Discord ให้สร้างตารางในฐานข้อมูลก่อน" },
                { status: 503 }
            );
        }
        return NextResponse.json({ error: `เกิดข้อผิดพลาด: ${error?.message || "Internal Server Error"}` }, { status: 500 });
    }
}
