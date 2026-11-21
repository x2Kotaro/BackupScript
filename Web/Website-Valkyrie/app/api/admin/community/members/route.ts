import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { levelFor, weekKey } from "@/lib/community";

/**
 * Community members (bot table community_xp).
 *   GET  ?board=all|weekly&q=name-or-id  -> top 100
 *   POST { discordId, action: "add" | "set" | "ban" | "unban" | "reset", xp? }
 * XP changes recompute the level; rewards for a higher level are handed out by the
 * bot the next time that member earns XP or opens the panel.
 */

interface Row {
    discord_id: string;
    name: string;
    xp: bigint | number;
    level: number;
    messages: number;
    voice_minutes: number;
    weekly_xp: number;
    week: string;
    streak: number;
    banned: number;
}

const plain = (row: Row) => ({
    discordId: String(row.discord_id),
    name: row.name,
    xp: Number(row.xp),
    level: Number(row.level),
    messages: Number(row.messages),
    voiceMinutes: Number(row.voice_minutes),
    weeklyXp: row.week === weekKey() ? Number(row.weekly_xp) : 0,
    streak: Number(row.streak),
    banned: Number(row.banned) === 1,
});

export async function GET(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    const url = new URL(req.url);
    const weekly = url.searchParams.get("board") === "weekly";
    const q = (url.searchParams.get("q") ?? "").trim().slice(0, 64);
    const like = `%${q}%`;
    const week = weekKey();
    try {
        const rows = q
            ? await prisma.$queryRaw<Row[]>`
                SELECT CAST(discord_id AS CHAR) AS discord_id, name, xp, level, messages, voice_minutes, weekly_xp, week, streak, banned
                FROM community_xp WHERE name LIKE ${like} OR CAST(discord_id AS CHAR) = ${q}
                ORDER BY xp DESC LIMIT 100`
            : weekly
                ? await prisma.$queryRaw<Row[]>`
                    SELECT CAST(discord_id AS CHAR) AS discord_id, name, xp, level, messages, voice_minutes, weekly_xp, week, streak, banned
                    FROM community_xp WHERE week = ${week} AND weekly_xp > 0
                    ORDER BY weekly_xp DESC LIMIT 100`
                : await prisma.$queryRaw<Row[]>`
                    SELECT CAST(discord_id AS CHAR) AS discord_id, name, xp, level, messages, voice_minutes, weekly_xp, week, streak, banned
                    FROM community_xp WHERE xp > 0
                    ORDER BY xp DESC LIMIT 100`;
        return NextResponse.json({ members: rows.map(plain) });
    } catch (error) {
        console.error("Community members GET error:", error);
        return NextResponse.json({ error: "Community tables not found - restart the bot once", members: [] }, { status: 503 });
    }
}

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    const body = await req.json().catch(() => null);
    const discordId = String(body?.discordId ?? "").replace(/\D/g, "");
    const action = String(body?.action ?? "");
    if (!discordId || !["add", "set", "ban", "unban", "reset"].includes(action)) {
        return NextResponse.json({ error: "Invalid request" }, { status: 400 });
    }

    try {
        if (action === "ban" || action === "unban") {
            const banned = action === "ban" ? 1 : 0;
            await prisma.$executeRaw`
                INSERT INTO community_xp (discord_id, banned) VALUES (${discordId}, ${banned})
                ON DUPLICATE KEY UPDATE banned = ${banned}`;
            return NextResponse.json({ ok: true });
        }

        const rows = await prisma.$queryRaw<{ xp: bigint | number }[]>`
            SELECT xp FROM community_xp WHERE discord_id = ${discordId}`;
        const current = rows[0] ? Number(rows[0].xp) : 0;
        const value = Math.round(Number(body?.xp));
        if (action !== "reset" && (!Number.isFinite(value) || Math.abs(value) > 10_000_000)) {
            return NextResponse.json({ error: "Invalid XP" }, { status: 400 });
        }
        const xp = action === "reset" ? 0 : Math.max(0, action === "add" ? current + value : value);
        const { level } = levelFor(xp);
        if (action === "reset") {
            await prisma.$executeRaw`
                UPDATE community_xp SET xp = 0, level = 0, weekly_xp = 0, daily_xp = 0, streak = 0
                WHERE discord_id = ${discordId}`;
        } else {
            await prisma.$executeRaw`
                INSERT INTO community_xp (discord_id, xp, level) VALUES (${discordId}, ${xp}, ${level})
                ON DUPLICATE KEY UPDATE xp = ${xp}, level = ${level}`;
        }
        return NextResponse.json({ ok: true, xp, level });
    } catch (error) {
        console.error("Community members POST error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
