import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { isOnline } from "@/lib/kaitan";
import { listRuns } from "@/lib/kaitan-store";
import { queueCommand } from "@/lib/kaitan-control";
import { gameOfRun } from "@/lib/kaitan-games";

export const dynamic = "force-dynamic";

/**
 * POST /api/kaitan/farm — { game, start: boolean, ids?: string[] }
 *
 * Start (or stop) farming on every online Kaitan account of one game that is
 * not already in that state (only the listed ones when `ids` is given, e.g. a
 * carry group). Answers how many were sent the command.
 */
export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const owner = (session?.user as any)?.discordId as string | undefined;

    if (!owner) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });

    const body = await req.json().catch(() => ({}));
    const game = typeof body?.game === "string" ? body.game : "";
    if (typeof body?.start !== "boolean" || game === "") {
        return NextResponse.json({ error: "game and start are required" }, { status: 400 });
    }

    const ids = Array.isArray(body?.ids) ? new Set(body.ids.filter((id: unknown) => typeof id === "string")) : null;

    const runs = listRuns(owner).filter(
        (run) =>
            run.mode === "kaitan" &&
            (!ids || ids.has(run.robloxId)) &&
            gameOfRun(run) === game &&
            isOnline(run.lastSeenAt) &&
            typeof (run.state as any)?.Farming === "boolean" &&
            (run.state as any).Farming !== body.start,
    );

    for (const run of runs) queueCommand(owner, run.robloxId, "KaitanFarm", body.start);

    return NextResponse.json({ ok: true, sent: runs.length });
}
