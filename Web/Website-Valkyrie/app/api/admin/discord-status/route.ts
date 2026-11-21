import { randomUUID } from "crypto";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { STATUS_KEYS, WEAO_HEADERS, WEAO_URL, cleanStatusConfig, parseJson, type WeaoExploit } from "@/lib/discord-status";

/**
 * Discord script status board (see lib/discord-status.ts for how the bot picks it up).
 *   GET   config + the bot's channel/emoji list + the last send result + WEAO executors
 *   PUT   save the config
 *   POST  { action: "update" | "send" } ask the bot to edit the posted board / post a new one
 */

async function read(key: string) {
    const row = await prisma.setting.findUnique({ where: { key } });
    return row?.value ?? null;
}

async function write(key: string, value: unknown) {
    const text = JSON.stringify(value);
    await prisma.setting.upsert({ where: { key }, create: { key, value: text }, update: { value: text } });
}

/** WEAO executor list for the editor's picker and preview ([] when WEAO is down). */
async function weao(): Promise<WeaoExploit[]> {
    try {
        const res = await fetch(WEAO_URL, { headers: WEAO_HEADERS, next: { revalidate: 120 }, signal: AbortSignal.timeout(8000) });
        if (!res.ok) return [];
        const data = await res.json();
        if (!Array.isArray(data)) return [];
        return data
            // executors only (extype wexecutor / aexecutor / iexecutor / mexecutor), no externals
            .filter((e: any) => typeof e?.title === "string" && String(e.extype ?? "").endsWith("executor"))
            .map((e: any) => ({
                title: e.title,
                platform: String(e.platform ?? ""),
                version: String(e.version ?? ""),
                updateStatus: e.updateStatus === true,
            }));
    } catch {
        return [];
    }
}

export async function GET() {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const [config, guild, result, request, exploits] = await Promise.all([
            read(STATUS_KEYS.config),
            read(STATUS_KEYS.guild),
            read(STATUS_KEYS.result),
            read(STATUS_KEYS.request),
            weao(),
        ]);
        return NextResponse.json({
            config: cleanStatusConfig(parseJson(config)),
            saved: config !== null,
            guild: parseJson(guild),
            result: parseJson(result),
            request: parseJson(request),
            exploits,
        });
    } catch (error) {
        console.error("Discord status GET error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function PUT(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const body = await req.json();
        const config = cleanStatusConfig(body?.config);
        await write(STATUS_KEYS.config, config);
        return NextResponse.json({ ok: true, config });
    } catch (error) {
        console.error("Discord status PUT error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const body = await req.json();
        const action = body?.action === "send" ? "send" : "update";
        const config = cleanStatusConfig(parseJson(await read(STATUS_KEYS.config)));
        if (!config.channelId) {
            return NextResponse.json({ error: "เลือกห้องก่อน แล้วกดบันทึก" }, { status: 400 });
        }
        const request = { id: randomUUID(), action, at: Date.now(), by: session?.user?.name ?? null };
        await write(STATUS_KEYS.request, request);
        return NextResponse.json({ ok: true, request });
    } catch (error) {
        console.error("Discord status POST error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
