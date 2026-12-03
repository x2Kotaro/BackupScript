import {
    FORGET_AFTER_MS,
    MAX_ACCOUNTS_PER_OWNER,
    SAMPLE_EVERY_MS,
    SAMPLE_LIMIT,
    type KaitanGoal,
    type KaitanPart,
    type KaitanState,
    type ScriptMode,
} from "@/lib/kaitan";
import { publishRun } from "@/lib/kaitan-live";

/**
 * Where live Kaitan runs are kept: process memory, nothing else.
 *
 * This is deliberate. The data is a status line that every running script
 * repeats every fifteen seconds, so it is cheaper to let it expire and be
 * re-sent than to write it to a database that then has to be cleaned up. The
 * cost is that a restart empties the dashboard for one report cycle, and that
 * two server instances each see only the runs that happened to hit them —
 * anything that must survive either of those belongs in Discord, which is why
 * the script sends milestones there itself.
 */

export interface KaitanRun {
    robloxId: string;
    mode: ScriptMode;
    robloxName: string | null;
    displayName: string | null;
    avatarUrl: string | null;
    /** the script's Hide Name is on: names are "Valkyrie Hub" and there is no headshot */
    hidden?: boolean;
    placeId: string | null;
    jobId: string | null;
    players: number;
    phase: string | null;
    action: string | null;
    onboarding: string | null;
    executor: string | null;
    progress: number;
    done: boolean;
    uptime: number;
    state: KaitanState;
    goal: KaitanGoal;
    parts: KaitanPart[];
    firstSeenAt: number;
    lastSeenAt: number;
    samples: KaitanSample[];
}

export interface KaitanSample {
    at: number;
    progress: number;
    rebirth: number;
    tower: number;
    money: number;
}

type OwnerMap = Map<string, Map<string, KaitanRun>>;

// Next reloads modules on every edit in dev, and a plain module-level Map
// would be a fresh empty one each time. Hanging it off globalThis keeps the
// runs that already reported.
const globalRef = globalThis as unknown as { __kaitanStore?: OwnerMap };
const store: OwnerMap = globalRef.__kaitanStore ?? new Map();

if (!globalRef.__kaitanStore) {
    globalRef.__kaitanStore = store;
}

/** Drop runs nothing has heard from in a while. Called on every read/write. */
function sweep() {
    const cutoff = Date.now() - FORGET_AFTER_MS;

    for (const [owner, runs] of store) {
        for (const [robloxId, run] of runs) {
            if (run.lastSeenAt < cutoff) runs.delete(robloxId);
        }

        if (runs.size === 0) store.delete(owner);
    }
}

export function listRuns(owner: string): KaitanRun[] {
    sweep();

    const runs = store.get(owner);

    if (!runs) return [];

    return [...runs.values()].sort(
        (a, b) => Number(a.done) - Number(b.done) || b.progress - a.progress || b.lastSeenAt - a.lastSeenAt,
    );
}

export function getRun(owner: string, robloxId: string): KaitanRun | null {
    sweep();

    return store.get(owner)?.get(robloxId) ?? null;
}

export function deleteRun(owner: string, robloxId: string): boolean {
    return store.get(owner)?.delete(robloxId) ?? false;
}

/**
 * Every run this process holds, with the Discord account it reports under.
 * For the admin monitor. Like everything here it is per process: with several
 * server instances each one lists the runs that happened to report to it.
 */
export function listAllRuns(): { owner: string; run: KaitanRun }[] {
    sweep();

    const out: { owner: string; run: KaitanRun }[] = [];
    for (const [owner, runs] of store) {
        for (const run of runs.values()) out.push({ owner, run });
    }
    return out;
}

/** The run for this Roblox account under whichever owner holds it. */
export function findRun(robloxId: string): { owner: string; run: KaitanRun } | null {
    sweep();

    for (const [owner, runs] of store) {
        const run = runs.get(robloxId);
        if (run) return { owner, run };
    }
    return null;
}

/** Drop this Roblox account from every owner (an admin disconnected it). */
export function deleteRunEverywhere(robloxId: string): boolean {
    let removed = false;
    for (const [owner, runs] of store) {
        if (runs.delete(robloxId)) removed = true;
        if (runs.size === 0) store.delete(owner);
    }
    return removed;
}

/**
 * Write one report in. Returns the stored run, or null when the owner is
 * already holding as many accounts as they are allowed.
 */
export function putRun(
    owner: string,
    robloxId: string,
    incoming: Omit<KaitanRun, "robloxId" | "firstSeenAt" | "lastSeenAt" | "samples">,
): KaitanRun | null {
    sweep();

    let runs = store.get(owner);

    if (!runs) {
        runs = new Map();
        store.set(owner, runs);
    }

    const now = Date.now();
    const existing = runs.get(robloxId);

    if (!existing && runs.size >= MAX_ACCOUNTS_PER_OWNER) {
        return null;
    }

    const run: KaitanRun = {
        ...incoming,
        robloxId,
        firstSeenAt: existing?.firstSeenAt ?? now,
        lastSeenAt: now,
        samples: existing?.samples ?? [],
        // a picture and a username do not change, so once one report has them
        // a later one that omits them must not blank them out
        // (except while the name is hidden: then there is no picture at all)
        avatarUrl: incoming.hidden ? null : (incoming.avatarUrl ?? existing?.avatarUrl ?? null),
        robloxName: incoming.robloxName ?? existing?.robloxName ?? null,
        displayName: incoming.displayName ?? existing?.displayName ?? null,
    };

    const last = run.samples[run.samples.length - 1];

    if (!last || now - last.at >= SAMPLE_EVERY_MS) {
        run.samples.push({
            at: now,
            progress: run.progress,
            rebirth: Number(run.state?.Rebirth ?? 0),
            tower: Number(run.state?.Tower ?? 0),
            money: Number(run.state?.Money ?? 0),
        });

        if (run.samples.length > SAMPLE_LIMIT) {
            run.samples.splice(0, run.samples.length - SAMPLE_LIMIT);
        }
    }

    runs.set(robloxId, run);
    publishRun(owner, robloxId, run);

    return run;
}
