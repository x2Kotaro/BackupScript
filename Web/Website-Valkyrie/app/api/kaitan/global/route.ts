import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { SETTINGS_GAMES, cleanSettings, getSettings, putSettings } from "@/lib/kaitan-settings";

export const dynamic = "force-dynamic";

async function ownerOf(): Promise<string | null> {
    const session = await getServerSession(authOptions);
    return ((session?.user as any)?.discordId as string | undefined) ?? null;
}

function gameOf(value: unknown): string | null {
    return SETTINGS_GAMES.includes(value as any) ? (value as string) : null;
}

/**
 * GET /api/kaitan/global?game=anime-zero — this owner's Global Settings for a
 * game, or { settings: null } when this server instance has none (the page then
 * sends its own copy).
 */
export async function GET(req: Request) {
    const owner = await ownerOf();
    if (!owner) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });

    const game = gameOf(new URL(req.url).searchParams.get("game"));
    if (!game) return NextResponse.json({ error: "Unknown game" }, { status: 400 });

    return NextResponse.json({ settings: getSettings(owner, game) });
}

/**
 * PUT /api/kaitan/global — { game, values, at }
 *
 * Saves unless a newer copy is already here; answers what is stored. Values are
 * cleaned to what the script accepts, so the page shows exactly what will run.
 */
export async function PUT(req: Request) {
    const owner = await ownerOf();
    if (!owner) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });

    const body = await req.json().catch(() => null);
    const game = gameOf(body?.game);
    if (!game) return NextResponse.json({ error: "Unknown game" }, { status: 400 });

    const values = cleanSettings(game, body?.values);
    const at = Number(body?.at);
    const now = Date.now();

    if (!values || !Number.isFinite(at) || at > now + 60_000) {
        return NextResponse.json({ error: "Bad settings" }, { status: 400 });
    }

    return NextResponse.json({ settings: putSettings(owner, game, values, at) });
}
