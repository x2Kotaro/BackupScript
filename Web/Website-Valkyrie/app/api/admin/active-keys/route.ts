import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { Prisma } from "@prisma/client";
import { NextResponse } from "next/server";
import { isOwnerSession } from "@/lib/permissions";
import { daysLeft, EXPIRING_SOON_DAYS, MAX_ADD_DAYS, parseAddDays } from "@/lib/license";
import { escapeLike } from "@/lib/security/input";

// Active keys, per person: which maps each customer holds and how long is left. Owner only.
//
// `whitelist_permissions` is what /api/whitelist/check authorises against, so the
// active rule here must stay the same as the one there: no expiry, or expiry in the
// future. One row per discord_id + map_name, "*" being the Premier grant.
//
// The list paginates people, not rows. Filters choose who is listed; everyone listed
// still shows all of their active maps.
//
// Blacklisting flips whitelist_tokens.is_active, the flag /api/whitelist/check and
// the Kaitan report already refuse on. User.role "banned" is display only and blocks
// nothing, so it isn't used here.

function missingTable(error: any) {
    return /doesn't exist|does not exist|Unknown table/i.test(error?.message || "");
}

// The bot's tables and the Prisma tables use different collations (see key-logs).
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
        const status = (searchParams.get("status") || "all").trim(); // all | expiring | lifetime | blacklisted
        const mapName = (searchParams.get("map") || "").trim();
        const offset = (page - 1) * perPage;

        const now = new Date();
        const soon = new Date(now.getTime() + EXPIRING_SOON_DAYS * 24 * 60 * 60 * 1000);
        const active = Prisma.sql`(wp.expires_at IS NULL OR wp.expires_at > ${now})`;

        // A blacklisted account stays reachable after its grants run out, otherwise it
        // could never be taken off the blacklist from this page.
        const filters: Prisma.Sql[] = [status === "blacklisted" ? Prisma.sql`wt.is_active = 0` : active];
        if (search) {
            // Bound parameter + escaped wildcards: `%` and `_` typed in the box match literally.
            const like = `%${escapeLike(search.slice(0, 100))}%`;
            filters.push(
                Prisma.sql`(wp.redeemed_key LIKE ${like} OR wp.map_name LIKE ${like} OR CAST(wp.discord_id AS CHAR) LIKE ${like} OR u.name LIKE ${like} OR wt.discord_name LIKE ${like})`
            );
        }
        if (mapName) {
            filters.push(Prisma.sql`wp.map_name = ${mapName}`);
        }
        if (status === "expiring") {
            filters.push(Prisma.sql`wp.expires_at <= ${soon}`);
        } else if (status === "lifetime") {
            filters.push(Prisma.sql`wp.expires_at IS NULL`);
        }

        const where = Prisma.sql`WHERE ${Prisma.join(filters, " AND ")}`;

        // User.discordId and whitelist_tokens.discord_id are both unique, so neither
        // join can fan out a permission row.
        const joins = Prisma.sql`
            FROM whitelist_permissions wp
            LEFT JOIN User u ON u.discordId ${COL} = CAST(wp.discord_id AS CHAR) ${COL}
            LEFT JOIN whitelist_tokens wt ON wt.discord_id = wp.discord_id
        `;

        const [people, countRes, stats, blacklist, maps] = await Promise.all([
            // Soonest expiry first, so whoever needs attention is on page one. Someone
            // holding only permanent grants has a NULL MIN and sorts last.
            prisma.$queryRaw<{ discord_id: string }[]>`
                SELECT CAST(wp.discord_id AS CHAR) AS discord_id
                ${joins}
                ${where}
                GROUP BY wp.discord_id
                ORDER BY MIN(wp.expires_at) IS NULL, MIN(wp.expires_at) ASC, wp.discord_id ASC
                LIMIT ${perPage} OFFSET ${offset}
            `,
            prisma.$queryRaw<{ total: bigint }[]>`
                SELECT COUNT(DISTINCT wp.discord_id) AS total ${joins} ${where}
            `,
            prisma.$queryRaw<{ people: bigint; grant_count: bigint; expiring: bigint; permanent: bigint }[]>`
                SELECT
                    COUNT(DISTINCT wp.discord_id) AS people,
                    COUNT(*) AS grant_count,
                    SUM(CASE WHEN wp.expires_at <= ${soon} THEN 1 ELSE 0 END) AS expiring,
                    SUM(CASE WHEN wp.expires_at IS NULL THEN 1 ELSE 0 END) AS permanent
                FROM whitelist_permissions wp
                WHERE ${active}
            `,
            prisma.$queryRaw<{ total: bigint }[]>`
                SELECT COUNT(DISTINCT wp.discord_id) AS total
                FROM whitelist_permissions wp
                JOIN whitelist_tokens wt ON wt.discord_id = wp.discord_id
                WHERE wt.is_active = 0
            `,
            prisma.$queryRaw<{ map_name: string }[]>`
                SELECT DISTINCT wp.map_name FROM whitelist_permissions wp WHERE ${active} ORDER BY wp.map_name ASC
            `,
        ]);

        const ids = people.map((p) => p.discord_id);
        const discordIds = ids.map((id) => BigInt(id));

        const [grants, tokens, users] = await Promise.all([
            prisma.whitelist_permissions.findMany({
                where: {
                    discord_id: { in: discordIds },
                    OR: [{ expires_at: null }, { expires_at: { gt: now } }],
                },
                select: { discord_id: true, map_name: true, redeemed_key: true, expires_at: true },
            }),
            prisma.whitelist_tokens.findMany({
                where: { discord_id: { in: discordIds } },
                select: { discord_id: true, discord_name: true, is_active: true },
            }),
            prisma.user.findMany({
                where: { discordId: { in: ids } },
                select: { discordId: true, name: true, image: true },
            }),
        ]);

        const total = Number(countRes[0]?.total || 0);
        const s = stats[0];

        const rows = ids.map((id) => {
            const user = users.find((u) => u.discordId === id);
            const token = tokens.find((t) => t.discord_id.toString() === id);
            return {
                discordId: id,
                name: user?.name || token?.discord_name || null,
                image: user?.image || null,
                // /api/whitelist/check refuses a disabled token even when its grants are
                // still in date, so the page has to say so rather than look healthy.
                blacklisted: token?.is_active === false,
                hasToken: !!token,
                grants: grants
                    .filter((g) => g.discord_id.toString() === id)
                    .map((g) => ({
                        mapName: g.map_name,
                        key: g.redeemed_key,
                        expiresAt: g.expires_at,
                        daysLeft: daysLeft(g.expires_at, now),
                    }))
                    .sort((a, b) => (a.daysLeft ?? Infinity) - (b.daysLeft ?? Infinity)),
            };
        });

        return NextResponse.json({
            people: rows,
            page,
            perPage,
            total,
            totalPages: Math.max(1, Math.ceil(total / perPage)),
            maps: maps.map((m) => m.map_name).filter(Boolean),
            stats: {
                people: Number(s?.people || 0),
                grants: Number(s?.grant_count || 0),
                expiring: Number(s?.expiring || 0),
                lifetime: Number(s?.permanent || 0),
                blacklisted: Number(blacklist[0]?.total || 0),
            },
        });
    } catch (error: any) {
        console.error("ActiveKeys GET Error:", error);
        if (missingTable(error)) {
            return NextResponse.json(
                { error: "ยังไม่มีตาราง whitelist_permissions — เปิดบอท Discord ให้สร้างตารางในฐานข้อมูลก่อน" },
                { status: 503 }
            );
        }
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

// TIMESTAMP columns overflow in January 2038. MySQL would reject the write anyway; the
// WHERE below turns that into a clear refusal instead of a 500.
const TIMESTAMP_LIMIT = "2038-01-01 00:00:00";

/** Audit lands on the customer's account, or the owner's when the customer never logged in. */
async function auditUserId(tx: Prisma.TransactionClient, discordId: string, actorDiscordId: string) {
    const users = await tx.user.findMany({
        where: { discordId: { in: [discordId, actorDiscordId] } },
        select: { id: true, discordId: true },
    });
    return (users.find((u) => u.discordId === discordId) || users.find((u) => u.discordId === actorDiscordId))?.id;
}

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwnerSession(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    const actorName = session?.user?.name || "owner";
    const actorDiscordId = String((session?.user as any)?.discordId || "");

    const body = await req.json().catch(() => null);
    const discordId = String(body?.discordId ?? "");
    const action = String(body?.action ?? "");
    if (!/^\d+$/.test(discordId)) {
        return NextResponse.json({ error: "Discord ID ไม่ถูกต้อง" }, { status: 400 });
    }
    const id = BigInt(discordId);

    try {
        if (action === "add-days") {
            const days = parseAddDays(body?.days);
            const mapName = String(body?.mapName ?? "");
            if (days === null) {
                return NextResponse.json({ error: `จำนวนวันต้องเป็นเลขจำนวนเต็ม 1 - ${MAX_ADD_DAYS}` }, { status: 400 });
            }

            const now = new Date();
            const result = await prisma.$transaction(async (tx) => {
                // In SQL so two clicks stack instead of the second overwriting the first.
                // GREATEST starts a grant that lapsed a moment ago from now, not its old date.
                const updated = await tx.$executeRaw`
                    UPDATE whitelist_permissions
                    SET expires_at = DATE_ADD(GREATEST(expires_at, ${now}), INTERVAL ${days} DAY)
                    WHERE discord_id = ${id}
                      AND map_name = ${mapName}
                      AND expires_at IS NOT NULL
                      AND DATE_ADD(GREATEST(expires_at, ${now}), INTERVAL ${days} DAY) < ${TIMESTAMP_LIMIT}
                `;
                const row = await tx.whitelist_permissions.findFirst({
                    where: { discord_id: id, map_name: mapName },
                    select: { expires_at: true },
                });
                if (updated === 0) return { row, updated };

                const userId = await auditUserId(tx, discordId, actorDiscordId);
                if (userId) {
                    await tx.activity.create({
                        data: { userId, action: "Key Days Added", details: `+${days} days on ${mapName} for ${discordId} by ${actorName}` },
                    });
                }
                return { row, updated };
            });

            if (!result.row) return NextResponse.json({ error: "ไม่พบสิทธิ์ของแมพนี้" }, { status: 404 });
            if (result.updated === 0) {
                return NextResponse.json(
                    { error: result.row.expires_at ? "วันหมดอายุเกินปี 2037 ไม่ได้" : "สิทธิ์นี้เป็นแบบถาวร เพิ่มวันไม่ได้" },
                    { status: 400 }
                );
            }
            return NextResponse.json({
                ok: true,
                expiresAt: result.row.expires_at,
                daysLeft: daysLeft(result.row.expires_at),
            });
        }

        if (action === "blacklist" || action === "unblacklist") {
            const blacklisted = action === "blacklist";
            const updated = await prisma.$transaction(async (tx) => {
                const { count } = await tx.whitelist_tokens.updateMany({
                    where: { discord_id: id },
                    data: { is_active: !blacklisted },
                });
                if (count === 0) return 0;

                const userId = await auditUserId(tx, discordId, actorDiscordId);
                if (userId) {
                    await tx.activity.create({
                        data: { userId, action: blacklisted ? "Key Blacklisted" : "Key Unblacklisted", details: `${discordId} by ${actorName}` },
                    });
                }
                return count;
            });
            if (updated === 0) {
                return NextResponse.json({ error: "บัญชีนี้ยังไม่มี Token จึง Blacklist ไม่ได้" }, { status: 404 });
            }
            return NextResponse.json({ ok: true, blacklisted });
        }

        return NextResponse.json({ error: "Invalid request" }, { status: 400 });
    } catch (error: any) {
        console.error("ActiveKeys POST Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
