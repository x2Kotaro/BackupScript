import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { SETTINGS_GAMES } from "@/lib/kaitan-settings";
import { carryGroups, getCarry, putCarry } from "@/lib/kaitan-carry";

export const dynamic = "force-dynamic";

async function ownerOf(): Promise<string | null> {
    const session = await getServerSession(authOptions);
    return ((session?.user as any)?.discordId as string | undefined) ?? null;
}

function gameOf(value: unknown): string | null {
    return SETTINGS_GAMES.includes(value as any) ? (value as string) : null;
}

/** GET /api/kaitan/carry?game=anime-zero — { carry: { enabled, at }, groups: [{ carrier, kaitan }] } */
export async function GET(req: Request) {
    const owner = await ownerOf();
    if (!owner) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });

    const game = gameOf(new URL(req.url).searchParams.get("game"));
    if (!game) return NextResponse.json({ error: "Unknown game" }, { status: 400 });

    return NextResponse.json({ carry: getCarry(owner, game), groups: carryGroups(owner, game) });
}

/** PUT /api/kaitan/carry — { game, enabled, at }; newest `at` wins. */
export async function PUT(req: Request) {
    const owner = await ownerOf();
    if (!owner) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });

    const body = await req.json().catch(() => null);
    const game = gameOf(body?.game);
    if (!game) return NextResponse.json({ error: "Unknown game" }, { status: 400 });

    const at = Number(body?.at);
    if (typeof body?.enabled !== "boolean" || !Number.isFinite(at) || at > Date.now() + 60_000) {
        return NextResponse.json({ error: "Bad request" }, { status: 400 });
    }

    return NextResponse.json({ carry: putCarry(owner, game, body.enabled, at), groups: carryGroups(owner, game) });
}
