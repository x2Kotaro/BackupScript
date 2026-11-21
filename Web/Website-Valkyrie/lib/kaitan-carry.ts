import { isOnline, type CarryReport, type CarryWant } from "@/lib/kaitan";
import { gameOfRun } from "@/lib/kaitan-games";
import { getRun, listRuns, type KaitanRun } from "@/lib/kaitan-store";

/**
 * Carry (แบกไก่) for Kaitan runs, grouped automatically.
 *
 * Nobody picks groups. Every account reports its real damage per second
 * (`damage`), the stage it would farm if somebody carried it (`want`) and
 * whether it clears that stage on its own (`can`). Accounts with every goal
 * done want the stage paying the most gems. Among one owner's running
 * accounts of a game:
 *
 * 1. Kaitan first (accounts that cannot clear the stage they want), bucketed
 *    by stage, biggest bucket first. Each bucket gets one carrier per five
 *    kaitan: the free accounts with the most damage that can take that stage
 *    (one that wants it anyway, or any raid-ready one for a raid / a stronger
 *    one for Story) - most damage always first (user 2026-10-11). The kaitan
 *    hide while the carrier clears.
 * 2. The accounts left over that want the same stage go in together: first
 *    into a group of that stage with room, else in new rooms led by the one
 *    with the most damage. They all fight - faster clears.
 *
 * A carrier keeps its group unless a free account has clearly more damage
 * (15 %), so small damage swings do not reshuffle groups between reports.
 * Only accounts that are online, have Start farm on and run a script that
 * reports `want` take part. The site only relays: on every report the reply
 * says which group the account is in, the stage the group plays and where the
 * other side is (JobId, place, room). Process memory only, like the runs
 * (lib/kaitan-store.ts); the on/off switch is kept like the Global Settings:
 * the page holds its own copy and sends it again when the server has an older
 * one, newest `at` wins.
 */

export const ROOM_SIZE = 6;
export const MAX_CHILDREN = ROOM_SIZE - 1;

export interface CarrySettings {
    enabled: boolean;
    /** when the page saved this (ms) */
    at: number;
}

export interface CarryGroup {
    carrier: string;
    kaitan: string[];
    /** the stage the group plays */
    stage: CarryWant;
    /** kaitan too weak for the stage: they stay out of the fight */
    hide: string[];
    /** the carrier left its own plan to carry this group */
    borrowed: boolean;
}

interface Memory {
    /** kaitan id -> carrier id */
    kids: Map<string, string>;
    /** stage group -> carriers of that bucket */
    leaders: Map<string, string[]>;
    /** stage group -> carrier borrowed for it */
    borrowed: Map<string, string>;
}

interface Member {
    id: string;
    power: number;
    damage: number | null;
    damagePct: number;
    can: boolean;
    raid: boolean;
    want: CarryWant;
}

const globalRef = globalThis as unknown as {
    __kaitanCarry?: Map<string, CarrySettings>;
    __kaitanCarryMemory?: Map<string, Memory>;
};
const store: Map<string, CarrySettings> = globalRef.__kaitanCarry ?? new Map();
// owner:game -> who carried whom last time, so groups do not reshuffle between reports
const memory: Map<string, Memory> = globalRef.__kaitanCarryMemory ?? new Map();

if (!globalRef.__kaitanCarry) globalRef.__kaitanCarry = store;
if (!globalRef.__kaitanCarryMemory) globalRef.__kaitanCarryMemory = memory;

function keyOf(owner: string, game: string) {
    return `${owner}:${game}`;
}

/** Stored switch; carry is on until the owner turns it off. */
export function getCarry(owner: string, game: string): CarrySettings {
    return store.get(keyOf(owner, game)) ?? { enabled: true, at: 0 };
}

/** Store unless something newer is already here. Answers what is stored afterwards. */
export function putCarry(owner: string, game: string, enabled: boolean, at: number): CarrySettings {
    const current = store.get(keyOf(owner, game));

    if (!current || at > current.at) {
        const next = { enabled, at };
        store.set(keyOf(owner, game), next);
        return next;
    }

    return current;
}

function reportOf(run: KaitanRun | null): CarryReport | undefined {
    return (run?.state as any)?.Carry as CarryReport | undefined;
}

/** Online kaitan runs of this game whose script reports what it wants (Start farm on or not). */
function reporting(owner: string, game: string) {
    return listRuns(owner).filter(
        (run) => run.mode === "kaitan" && gameOfRun(run) === game && isOnline(run.lastSeenAt) && !!reportOf(run)?.want,
    );
}

/** Accounts taking part right now: online, Start farm on, reporting what they want. */
function members(owner: string, game: string): Member[] {
    return reporting(owner, game)
        .filter((run) => (run.state as any)?.Farming === true)
        .map((run) => {
            const report = reportOf(run)!;
            return {
                id: run.robloxId,
                power: report.power ?? 0,
                damage: report.damage ?? null,
                damagePct: report.damagePct ?? 0,
                can: report.can === true,
                raid: report.raid === true,
                want: report.want!,
            };
        });
}

/**
 * Most damage first. Measured damage per second beats no measurement yet (a
 * fresh script); those fall back to the game's Damage %, then power.
 */
const harder = (a: Member, b: Member) =>
    Number(b.damage !== null) - Number(a.damage !== null) ||
    (b.damage ?? 0) - (a.damage ?? 0) ||
    b.damagePct - a.damagePct ||
    b.power - a.power ||
    a.id.localeCompare(b.id);

/** The last carriers stay unless a candidate has 15 % more measured damage than one of them. */
function pick(candidates: Member[], count: number, had: string[]) {
    const sorted = [...candidates].sort(harder);
    const chosen = sorted.slice(0, count);
    for (const id of had) {
        const keep = candidates.find((m) => m.id === id);
        if (!keep || chosen.includes(keep)) continue;
        const weakest = chosen[chosen.length - 1];
        if (!weakest) continue;
        const clearlyBetter = weakest.damage !== null && (keep.damage === null || weakest.damage > keep.damage * 1.15);
        if (!clearlyBetter) chosen[chosen.length - 1] = keep;
        chosen.sort(harder);
    }
    return chosen;
}

/** Hands kaitan to carriers up to `room` each: the carrier they had first, then the one with the fewest. */
function spread(
    carriers: string[],
    kaitan: Member[],
    before: Map<string, string>,
    next: Map<string, string>,
    load = new Map(carriers.map((id) => [id, 0])),
) {
    const left: Member[] = [];

    for (const kid of kaitan) {
        const carrier = before.get(kid.id);
        if (carrier && load.has(carrier) && load.get(carrier)! < MAX_CHILDREN) {
            next.set(kid.id, carrier);
            load.set(carrier, load.get(carrier)! + 1);
        }
    }
    for (const kid of kaitan) {
        if (next.has(kid.id)) continue;
        let best: string | null = null;
        for (const carrier of carriers) {
            const count = load.get(carrier)!;
            if (count < MAX_CHILDREN && (best === null || count < load.get(best)!)) best = carrier;
        }
        if (!best) {
            left.push(kid);
            continue;
        }
        next.set(kid.id, best);
        load.set(best, load.get(best)! + 1);
    }

    return left;
}

/** Current groups, carriers with nobody to carry left out. Keeps earlier assignments where it can. */
export function carryGroups(owner: string, game: string): CarryGroup[] {
    const key = keyOf(owner, game);
    if (!getCarry(owner, game).enabled) {
        memory.delete(key);
        return [];
    }

    const list = members(owner, game);
    const before: Memory = memory.get(key) ?? { kids: new Map(), leaders: new Map(), borrowed: new Map() };
    const next: Memory = { kids: new Map(), leaders: new Map(), borrowed: new Map() };
    const used = new Set<string>();
    const formed: { carrier: Member; stage: CarryWant }[] = [];

    const bucketsOf = (items: Member[]) => {
        const map = new Map<string, Member[]>();
        for (const m of items) map.set(m.want.group, [...(map.get(m.want.group) ?? []), m]);
        return [...map.entries()].sort((a, b) => b[1].length - a[1].length || a[0].localeCompare(b[0]));
    };

    // 1. kaitan: the free accounts with the most damage that can take their stage carry them
    for (const [group, kaitan] of bucketsOf(list.filter((m) => !m.can))) {
        const stage = kaitan[0].want;
        const top = Math.max(...kaitan.map((m) => m.power));
        const candidates = list.filter(
            (m) =>
                m.can &&
                !used.has(m.id) &&
                (m.want.group === group || (stage.mode === "Raid" ? m.raid : m.power > top)),
        );
        const carriers = pick(candidates, Math.ceil(kaitan.length / MAX_CHILDREN), before.leaders.get(group) ?? []);
        if (carriers.length === 0) continue; // nobody can take them: they farm on their own

        next.leaders.set(group, carriers.map((m) => m.id));
        for (const carrier of carriers) used.add(carrier.id);
        spread(carriers.map((m) => m.id), kaitan, before.kids, next.kids);
        for (const kid of kaitan) if (next.kids.has(kid.id)) used.add(kid.id);
        for (const carrier of carriers) formed.push({ carrier, stage });
    }

    // 2. everyone left that wants the same stage: fill a group of that stage, else new rooms
    for (const [group, rest] of bucketsOf(list.filter((m) => !used.has(m.id)))) {
        const load = new Map(
            formed
                .filter((f) => f.stage.group === group)
                .map((f) => [f.carrier.id, list.filter((m) => next.kids.get(m.id) === f.carrier.id).length]),
        );
        let left = spread([...load.keys()], rest, before.kids, next.kids, load);
        if (left.length >= 2) {
            const leaders = pick(left, Math.ceil(left.length / ROOM_SIZE), before.leaders.get(group) ?? []);
            next.leaders.set(group, [...(next.leaders.get(group) ?? []), ...leaders.map((m) => m.id)]);
            left = spread(leaders.map((m) => m.id), left.filter((m) => !leaders.includes(m)), before.kids, next.kids);
            for (const leader of leaders) formed.push({ carrier: leader, stage: leader.want });
        }
    }

    memory.set(key, next);
    return formed
        .map(({ carrier, stage }) => {
            const kaitan = list.filter((m) => next.kids.get(m.id) === carrier.id);
            return {
                carrier: carrier.id,
                kaitan: kaitan.map((m) => m.id),
                stage,
                hide: kaitan.filter((m) => !m.can).map((m) => m.id),
                borrowed: carrier.want.group !== stage.group,
            };
        })
        .filter((group) => group.kaitan.length > 0);
}

function side(owner: string, robloxId: string) {
    const run = getRun(owner, robloxId);
    const report = reportOf(run);
    return {
        id: robloxId,
        name: run?.displayName ?? run?.robloxName ?? robloxId,
        online: !!run && isOnline(run.lastSeenAt),
        jobId: run?.jobId ?? null,
        placeId: run?.placeId ?? null,
        room: report?.room ?? null,
        done: report?.done === true,
        farming: (run?.state as any)?.Farming !== false,
    };
}

/**
 * The carry part of a report reply: the stage the group plays; for a
 * carrier, where each of its kaitan is (and whether it hides); for a kaitan,
 * where its carrier is and whether it hides. `role: null` when the account is
 * in no group (it farms its own plan). `wait` (role null only) = a group may
 * form any moment: another account of the owner is online but has not pressed
 * Start yet - the script holds off a little instead of running off alone;
 * `as` = the side it would most likely take.
 */
export function carryReply(owner: string, game: string, robloxId: string) {
    const settings = getCarry(owner, game);
    const groups = carryGroups(owner, game);

    for (const group of groups) {
        if (group.carrier === robloxId) {
            return {
                role: "mother" as const,
                at: settings.at,
                stage: group.stage,
                children: group.kaitan.map((id) => ({ ...side(owner, id), hide: group.hide.includes(id) })),
            };
        }
        if (group.kaitan.includes(robloxId)) {
            return {
                role: "child" as const,
                at: settings.at,
                stage: group.stage,
                hide: group.hide.includes(robloxId),
                mother: side(owner, group.carrier),
            };
        }
    }

    let wait = false;
    const self = reportOf(getRun(owner, robloxId));
    if (settings.enabled && self?.want) {
        wait = reporting(owner, game).some((run) => run.robloxId !== robloxId && (run.state as any)?.Farming !== true);
    }

    return {
        role: null,
        at: settings.at,
        ...(wait ? { wait: true, as: self?.can === false ? "child" : "mother" } : {}),
    };
}
