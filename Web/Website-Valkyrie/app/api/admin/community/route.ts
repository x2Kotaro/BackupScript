import { randomUUID } from "crypto";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { STATUS_KEYS, parseJson } from "@/lib/discord-status";
import { COMMUNITY_KEYS, cleanCommunityConfig, weekKey } from "@/lib/community";

/**
 * Community levels settings (see lib/community.ts).
 *   GET   settings + the bot's channels/roles + maps + member/reward counts + panel result
 *   PUT   save settings
 *   POST  { action: "update" | "send" } ask the bot to refresh / post the member panel
 */

async function read(key: string) {
    const row = await prisma.setting.findUnique({ where: { key } });
    return row?.value ?? null;
}

async function write(key: string, value: unknown) {
    const text = JSON.stringify(value);
    await prisma.setting.upsert({ where: { key }, create: { key, value: text }, update: { value: text } });
}

/** Bot-owned tables may not exist until the bot has started once with this version. */
async function stats() {
    try {
        const week = weekKey();
        const rows = await prisma.$queryRaw<{ members: bigint; active: bigint; pending: bigint }[]>`
            SELECT
              (SELECT COUNT(*) FROM community_xp WHERE xp > 0) AS members,
              (SELECT COUNT(*) FROM community_xp WHERE week = ${week} AND weekly_xp > 0) AS active,
              (SELECT COUNT(*) FROM community_rewards WHERE status = 'pending') AS pending`;
        const row = rows[0];
        return { ready: true, members: Number(row.members), activeThisWeek: Number(row.active), pendingCredit: Number(row.pending) };
    } catch {
        return { ready: false, members: 0, activeThisWeek: 0, pendingCredit: 0 };
    }
}

async function maps() {
    try {
        const rows = await prisma.$queryRaw<{ map_name: string }[]>`SELECT map_name FROM maps ORDER BY map_name`;
        return rows.map((r) => r.map_name);
    } catch {
        return [];
    }
}

export async function GET() {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const [config, guild, result, counts, mapNames] = await Promise.all([
            read(COMMUNITY_KEYS.config),
            read(STATUS_KEYS.guild),
            read(COMMUNITY_KEYS.result),
            stats(),
            maps(),
        ]);
        return NextResponse.json({
            config: cleanCommunityConfig(parseJson(config)),
            saved: config !== null,
            guild: parseJson(guild),
            result: parseJson(result),
            stats: counts,
            maps: mapNames,
        });
    } catch (error) {
        console.error("Community GET error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function PUT(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const body = await req.json();
        const config = cleanCommunityConfig(body?.config);
        await write(COMMUNITY_KEYS.config, config);
        return NextResponse.json({ ok: true, config });
    } catch (error) {
        console.error("Community PUT error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const body = await req.json().catch(() => ({}));
        const config = cleanCommunityConfig(parseJson(await read(COMMUNITY_KEYS.config)));
        if (!config.panelChannelId) {
            return NextResponse.json({ error: "เลือกห้องของแผงก่อน แล้วกดบันทึก" }, { status: 400 });
        }
        const request = { id: randomUUID(), action: body?.action === "send" ? "send" : "update", at: Date.now() };
        await write(COMMUNITY_KEYS.request, request);
        return NextResponse.json({ ok: true, request });
    } catch (error) {
        console.error("Community POST error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
