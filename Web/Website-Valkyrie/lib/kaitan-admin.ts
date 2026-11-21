import { isOnline } from "@/lib/kaitan";
import { gameOfRun } from "@/lib/kaitan-games";
import type { KaitanRun } from "@/lib/kaitan-store";

/** Block lengths an admin can pick, in minutes. `null` = until reconnected. */
export const DISCONNECT_MINUTES = [15, 60, 360, 1440, 10080, 43200] as const;

/** One row of the admin monitor: what a list shows, nothing heavy. */
export function runSummary(run: KaitanRun) {
    return {
        robloxId: run.robloxId,
        mode: run.mode,
        game: gameOfRun(run),
        robloxName: run.robloxName,
        displayName: run.displayName,
        avatarUrl: run.avatarUrl,
        hidden: run.hidden === true,
        executor: run.executor,
        phase: run.phase,
        action: run.action,
        progress: run.progress,
        done: run.done,
        uptime: run.uptime,
        players: run.players,
        online: isOnline(run.lastSeenAt),
        firstSeenAt: new Date(run.firstSeenAt).toISOString(),
        lastSeenAt: new Date(run.lastSeenAt).toISOString(),
        stats: Array.isArray(run.state?.Stats) ? run.state.Stats.slice(0, 6) : [],
    };
}
