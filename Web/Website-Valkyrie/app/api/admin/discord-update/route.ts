import { randomUUID } from "crypto";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { STATUS_KEYS, parseJson } from "@/lib/discord-status";
import { UPDATE_KEYS, cleanUpdateConfig } from "@/lib/discord-update";

/**
 * Discord script update posts (see lib/discord-update.ts for how the bot picks them up).
 *   GET   draft + the bot's channel list + the last post result
 *   PUT   save the draft
 *   POST  ask the bot to post the saved draft
 */

async function read(key: string) {
    const row = await prisma.setting.findUnique({ where: { key } });
    return row?.value ?? null;
}

async function write(key: string, value: unknown) {
    const text = JSON.stringify(value);
    await prisma.setting.upsert({ where: { key }, create: { key, value: text }, update: { value: text } });
}

export async function GET() {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const [config, guild, result] = await Promise.all([
            read(UPDATE_KEYS.config),
            read(STATUS_KEYS.guild),
            read(UPDATE_KEYS.result),
        ]);
        return NextResponse.json({
            config: cleanUpdateConfig(parseJson(config)),
            guild: parseJson(guild),
            result: parseJson(result),
        });
    } catch (error) {
        console.error("Discord update GET error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function PUT(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const body = await req.json();
        const config = cleanUpdateConfig(body?.config);
        await write(UPDATE_KEYS.config, config);
        return NextResponse.json({ ok: true, config });
    } catch (error) {
        console.error("Discord update PUT error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function POST() {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const config = cleanUpdateConfig(parseJson(await read(UPDATE_KEYS.config)));
        if (!config.channelId) {
            return NextResponse.json({ error: "เลือกห้องก่อน แล้วกดบันทึก" }, { status: 400 });
        }
        const request = { id: randomUUID(), at: Date.now(), by: session?.user?.name ?? null };
        await write(UPDATE_KEYS.request, request);
        return NextResponse.json({ ok: true, request });
    } catch (error) {
        console.error("Discord update POST error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
