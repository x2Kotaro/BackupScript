import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { isOnline } from "@/lib/kaitan";
import { getRun } from "@/lib/kaitan-store";
import { queueCommand } from "@/lib/kaitan-control";

export const dynamic = "force-dynamic";

/** The command a Kaitan script waits for before it farms (see Anime-Zero-KT.lua, Saved.Farm). */
const FARM_FLAG = "KaitanFarm";

/**
 * POST /api/kaitan/accounts/[robloxId]/farm — { start: boolean }
 *
 * Start (or stop) farming on one Kaitan account. Rides the Control Script
 * queue: the script picks it up on its next report (every few seconds while it
 * waits) and keeps the choice in its own file, so a rejoin carries on.
 */
export async function POST(req: Request, { params }: { params: Promise<{ robloxId: string }> }) {
    const { robloxId } = await params;
    const session = await getServerSession(authOptions);
    const owner = (session?.user as any)?.discordId as string | undefined;

    if (!owner) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    if (!/^\d{1,20}$/.test(robloxId)) return NextResponse.json({ error: "Not found" }, { status: 404 });

    const body = await req.json().catch(() => ({}));
    if (typeof body?.start !== "boolean") return NextResponse.json({ error: "start must be true or false" }, { status: 400 });

    const run = getRun(owner, robloxId);
    if (run && !isOnline(run.lastSeenAt)) {
        return NextResponse.json({ error: "สคริปต์ออฟไลน์อยู่ สั่งไม่ได้" }, { status: 409 });
    }

    const { command } = queueCommand(owner, robloxId, FARM_FLAG, body.start);
    return NextResponse.json({ ok: true, command });
}
