import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { Prisma } from "@prisma/client";
import { NextResponse } from "next/server";
import { isOwnerSession } from "@/lib/permissions";
import { escapeLike } from "@/lib/security/input";

// Key generation log. Owner only.
//
// Every generated key lands in `redeem_keys` — the Discord bot writes there directly,
// and the website restock writes there too (app/api/admin/restock/generate). That table
// is therefore the single source of truth for "who generated what".
//
// Source is inferred: a key that also exists in ProductKey came from the website,
// anything else came from the bot. Actor name is resolved from User (website login)
// falling back to whitelist_tokens.discord_name (bot-side), else the raw Discord ID.
//
// redeem_keys/whitelist_tokens are the bot's own tables, not Prisma models, so this
// goes through raw SQL. created_by is BIGINT — cast to CHAR so it survives JSON.

function missingTable(error: any) {
    return /doesn't exist|does not exist|Unknown table/i.test(error?.message || "");
}

type LogRow = {
    id: number;
    key_value: string;
    map_name: string;
    max_uses: number | null;
    current_uses: number | null;
    duration_days: number | null;
    created_by: string | null;
    created_at: Date | null;
    is_active: number | null;
    actor_name: string | null;
    actor_image: string | null;
    product_name: string | null;
    product_key_id: string | null;
};

// redeem_keys is utf8mb4_0900_ai_ci (bot-created) while the Prisma tables are
// utf8mb4_unicode_ci. MySQL refuses to compare them without an explicit collation.
const COL = Prisma.raw("COLLATE utf8mb4_unicode_ci");

export async function GET(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwnerSession(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const { searchParams } = new URL(req.url);
        const page = Math.max(1, Number(searchParams.get("page") || 1));
        const perPage = Math.min(100, Math.max(10, Number(searchParams.get("perPage") || 25)));
        const search = (searchParams.get("search") || "").trim();
        const source = (searchParams.get("source") || "all").trim(); // all | website | bot
        const mapName = (searchParams.get("map") || "").trim();
        const offset = (page - 1) * perPage;

        const filters: Prisma.Sql[] = [];
        if (search) {
            // Bound parameter + escaped wildcards: `%` and `_` typed in the box match literally.
            const like = `%${escapeLike(search.slice(0, 100))}%`;
            filters.push(
                Prisma.sql`(rk.key_value LIKE ${like} OR rk.map_name LIKE ${like} OR CAST(rk.created_by AS CHAR) LIKE ${like} OR u.name LIKE ${like} OR wt.discord_name LIKE ${like})`
            );
        }
        if (mapName) {
            filters.push(Prisma.sql`rk.map_name = ${mapName}`);
        }
        if (source === "website") {
            filters.push(Prisma.sql`pk.id IS NOT NULL`);
        } else if (source === "bot") {
            filters.push(Prisma.sql`pk.id IS NULL`);
        }

        const where = filters.length
            ? Prisma.sql`WHERE ${Prisma.join(filters, " AND ")}`
            : Prisma.empty;

        // ProductKey.key is unique, so this join can't fan the row count out.
        const joins = Prisma.sql`
            FROM redeem_keys rk
            LEFT JOIN ProductKey pk ON pk.\`key\` ${COL} = rk.key_value ${COL}
            LEFT JOIN Product p ON p.id = pk.productId
            LEFT JOIN User u ON u.discordId ${COL} = CAST(rk.created_by AS CHAR) ${COL}
            LEFT JOIN whitelist_tokens wt ON wt.discord_id = rk.created_by
        `;

        const [rows, countRes, stats, maps] = await Promise.all([
            prisma.$queryRaw<LogRow[]>`
                SELECT
                    rk.id,
                    rk.key_value,
                    rk.map_name,
                    rk.max_uses,
                    rk.current_uses,
                    rk.duration_days,
                    CAST(rk.created_by AS CHAR) AS created_by,
                    rk.created_at,
                    rk.is_active,
                    COALESCE(u.name, wt.discord_name) AS actor_name,
                    u.image AS actor_image,
                    p.name AS product_name,
                    pk.id AS product_key_id
                ${joins}
                ${where}
                ORDER BY rk.created_at DESC, rk.id DESC
                LIMIT ${perPage} OFFSET ${offset}
            `,
            prisma.$queryRaw<{ total: bigint }[]>`
                SELECT COUNT(*) AS total ${joins} ${where}
            `,
            prisma.$queryRaw<
                { total: bigint; today: bigint; week: bigint; website: bigint; active: bigint }[]
            >`
                SELECT
                    COUNT(*) AS total,
                    SUM(CASE WHEN DATE(rk.created_at) = CURDATE() THEN 1 ELSE 0 END) AS today,
                    SUM(CASE WHEN rk.created_at >= DATE_SUB(NOW(), INTERVAL 7 DAY) THEN 1 ELSE 0 END) AS week,
                    SUM(CASE WHEN pk.id IS NOT NULL THEN 1 ELSE 0 END) AS website,
                    SUM(CASE WHEN rk.is_active = 1 THEN 1 ELSE 0 END) AS active
                FROM redeem_keys rk
                LEFT JOIN ProductKey pk ON pk.\`key\` ${COL} = rk.key_value ${COL}
            `,
            prisma.$queryRaw<{ map_name: string }[]>`
                SELECT DISTINCT map_name FROM redeem_keys ORDER BY map_name ASC
            `,
        ]);

        const total = Number(countRes[0]?.total || 0);
        const s = stats[0];

        const logs = rows.map((r) => ({
            id: r.id,
            key: r.key_value,
            mapName: r.map_name,
            maxUses: r.max_uses ?? 1,
            currentUses: r.current_uses ?? 0,
            durationDays: r.duration_days,
            createdBy: r.created_by,
            createdAt: r.created_at,
            isActive: r.is_active === 1,
            actorName: r.actor_name || null,
            actorImage: r.actor_image || null,
            productName: r.product_name || null,
            // A key mirrored into ProductKey was generated by the website restock flow.
            source: r.product_key_id ? "website" : "bot",
        }));

        return NextResponse.json({
            logs,
            page,
            perPage,
            total,
            totalPages: Math.max(1, Math.ceil(total / perPage)),
            maps: maps.map((m) => m.map_name).filter(Boolean),
            stats: {
                total: Number(s?.total || 0),
                today: Number(s?.today || 0),
                week: Number(s?.week || 0),
                website: Number(s?.website || 0),
                bot: Number(s?.total || 0) - Number(s?.website || 0),
                active: Number(s?.active || 0),
            },
        });
    } catch (error: any) {
        console.error("KeyLogs GET Error:", error);
        if (missingTable(error)) {
            return NextResponse.json(
                { error: "ยังไม่มีตาราง redeem_keys — เปิดบอท Discord ให้สร้างตารางในฐานข้อมูลก่อน" },
                { status: 503 }
            );
        }
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
