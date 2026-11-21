import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { SCRIPT_MODES, isOnline, type KaitanState, type ScriptMode } from "@/lib/kaitan";
import { listRuns } from "@/lib/kaitan-store";
import { blockedIds } from "@/lib/kaitan-blocks";
import { gameOfRun } from "@/lib/kaitan-games";

export const dynamic = "force-dynamic";

function listState(state: KaitanState | undefined): KaitanState {
    if (!state) return {};
    const { Controls: _controls, Sections: _sections, ...rest } = state;
    return rest;
}

/**
 * GET /api/kaitan/accounts[?mode=manual|kaitan] — every run currently reporting
 * under this user's key, optionally only one mode. `counts` always covers both
 * modes so the page can label its tabs without a second request.
 */
export async function GET(req: Request) {
    const session = await getServerSession(authOptions);
    const owner = (session?.user as any)?.discordId as string | undefined;

    if (!owner) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const requested = new URL(req.url).searchParams.get("mode");
    const mode = SCRIPT_MODES.includes(requested as ScriptMode) ? (requested as ScriptMode) : null;

    // A disconnected account can linger on a process that hasn't had a report
    // from it since the block; it is hidden rather than shown as offline.
    const blocked = await blockedIds();
    const all = listRuns(owner).filter((run) => !blocked.has(run.robloxId));
    const counts = Object.fromEntries(
        SCRIPT_MODES.map((m) => [m, all.filter((run) => run.mode === m).length]),
    ) as Record<ScriptMode, number>;
    const runs = mode ? all.filter((run) => run.mode === mode) : all;

    const accounts = runs.map((run) => ({
        robloxId: run.robloxId,
        mode: run.mode,
        game: gameOfRun(run),
        robloxName: run.robloxName,
        displayName: run.displayName,
        avatarUrl: run.avatarUrl,
        phase: run.phase,
        action: run.action,
        onboarding: run.onboarding,
        executor: run.executor,
        progress: run.progress,
        done: run.done,
        uptime: run.uptime,
        players: run.players,
        jobId: run.jobId,
        online: isOnline(run.lastSeenAt),
        firstSeenAt: new Date(run.firstSeenAt).toISOString(),
        lastSeenAt: new Date(run.lastSeenAt).toISOString(),
        // The list polls every few seconds, so it carries only what a row shows.
        // Controls and Sections (the account page's panels), goal and parts are
        // served by /api/kaitan/accounts/[robloxId] instead.
        state: listState(run.state),
    }));

    return NextResponse.json({
        accounts,
        counts,
        summary: {
            total: accounts.length,
            online: accounts.filter((a) => a.online).length,
            done: accounts.filter((a) => a.done).length,
            averageProgress:
                accounts.length === 0
                    ? 0
                    : accounts.reduce((sum, a) => sum + a.progress, 0) / accounts.length,
        },
    });
}
