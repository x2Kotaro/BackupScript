import { isOnline } from "@/lib/kaitan";
import { gameOfRun } from "@/lib/kaitan-games";
import type { KaitanRun } from "@/lib/kaitan-store";

/**
 * Everything one run has reported, in the shape the account detail page reads.
 * The owner's page (/account/kaitan/[robloxId]) and the admin view of the same
 * page (/dashboard/kaitan/[robloxId]) both serve this, so they render alike.
 */
export function runDetailPayload(run: KaitanRun) {
    return {
        account: {
            robloxId: run.robloxId,
            mode: run.mode,
            robloxName: run.robloxName,
            displayName: run.displayName,
            avatarUrl: run.avatarUrl,
            hidden: run.hidden === true,
            placeId: run.placeId,
            game: gameOfRun(run),
            jobId: run.jobId,
            players: run.players,
            phase: run.phase,
            action: run.action,
            onboarding: run.onboarding,
            executor: run.executor,
            progress: run.progress,
            done: run.done,
            uptime: run.uptime,
            online: isOnline(run.lastSeenAt),
            firstSeenAt: new Date(run.firstSeenAt).toISOString(),
            lastSeenAt: new Date(run.lastSeenAt).toISOString(),
            state: run.state,
            goal: run.goal,
            parts: run.parts,
        },
        samples: run.samples.map((sample) => ({
            createdAt: new Date(sample.at).toISOString(),
            progress: sample.progress,
            rebirth: sample.rebirth,
            tower: sample.tower,
            money: sample.money,
        })),
    };
}
