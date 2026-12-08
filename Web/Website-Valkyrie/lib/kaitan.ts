import crypto from "crypto";
import { prisma } from "@/lib/prisma";

/**
 * Shared pieces of the Kaitan telemetry feature.
 *
 * Nothing here is written to the database. GFCKT.lua posts a snapshot every
 * fifteen seconds, the server keeps it in memory (see lib/kaitan-store.ts) and
 * the dashboard reads that. A run that stops reporting falls out on its own,
 * and a restart costs nothing because every live run re-reports within fifteen
 * seconds. The one database access is a read: turning a licence key back into
 * the Discord account that owns it, on the whitelist table that already exists.
 *
 * Discord notifications are sent by the script itself, straight to the
 * webhook, so a milestone still arrives when the site is down or was never
 * pointed at in the first place.
 */

/** One progress section as the Lua computes it. */
export interface KaitanPart {
    key: string;
    label: string;
    weight: number;
    current: number;
    target: number;
    percent: number;
    done: boolean;
    text?: string;
}

/**
 * The account snapshot the script sends under `state`.
 *
 * The headline fields are the three an account is judged on when it is handed
 * over: the rebirth count, the unhatched eggs it is sitting on, and the chicken
 * doing the laying. Tower, Feeders and Recycler are still sent and are still
 * worth having -- a run that is stuck is usually stuck on the tower and the
 * dashboard should be able to see that -- but they are diagnostics now, not
 * something the account is scored on. A rebirth deletes the coop and resets the
 * level, so a finished coop was never worth showing as an achievement.
 */
export interface KaitanState {
    Rebirth?: number;
    Points?: number;
    MoneyMult?: number;
    Eggs?: number;
    Money?: number;
    Roster?: number;
    Rarity?: string;
    Type?: string;
    Level?: number;
    Gene?: number;
    Done?: boolean;

    // diagnostics: how the run is getting there, not what it is worth
    Tower?: number;
    Feeders?: number;
    Recycler?: number;

    // Any other game. The fields above are GFC's; a script for another game
    // names itself and sends its own labelled numbers instead, already
    // formatted, so the dashboard can show them without knowing the game.
    Game?: string;
    Stats?: KaitanStat[];
    Sections?: KaitanSection[];
    // the webhook-style report (balances, session gains, last matches, team)
    // drawn by components/account/game-report.tsx
    Report?: Record<string, unknown>;
    // Anime Adventures' own page (components/account/adventures-report.tsx)
    Adventures?: Record<string, unknown>;
    // King Legacy's own page (components/account/legacy-report.tsx)
    Legacy?: Record<string, unknown>;
    // Anime Adventures' map editor: maps, spots per slot, locks (components/account/hologram-editor.tsx)
    Hologram?: Record<string, unknown>;
    // Anime Adventures' Dungeon Config window: same item shape as Controls (components/account/dungeon-config.tsx)
    DungeonConfig?: Record<string, unknown>;
    // the hub's other separate windows, for components/account/hub-popups.tsx
    Popups?: Record<string, unknown>;
    // the script's toggles, page > section > toggle, for the Control Script window
    Controls?: unknown[];
}

/** One cell on the account list: "Coins" / "1.2M" / "340 rolls". */
export interface KaitanStat {
    label: string;
    value: string;
    hint?: string;
    icon?: string;
}

/** One block on the account page, a title over label/value rows. */
export interface KaitanSection {
    title: string;
    rows: { label: string; value: string }[];
}

function text(value: unknown, max: number): string | null {
    if (value === undefined || value === null) return null;

    const out = String(value).trim();
    return out.length === 0 ? null : out.slice(0, max);
}

function num(value: unknown): number {
    const n = Number(value);
    return Number.isFinite(n) ? n : 0;
}

/** An icon is a file name under /public/games/<game>/ — nothing that could climb out of it. */
function icon(value: unknown): string {
    const out = text(value, 40) ?? "";
    return /^[a-zA-Z0-9-]+$/.test(out) ? out : "";
}

function list(value: unknown, max: number): any[] {
    return Array.isArray(value) ? value.slice(0, max) : [];
}

const WORLD_ID = /^[A-Za-z0-9_]{1,40}$/;
const MAX_SPOTS = 40;

function cleanHologram(report: any): Record<string, unknown> {
    const spots: Record<string, Record<string, [number, number][]>> = {};
    const reported = report?.spots && typeof report.spots === "object" && !Array.isArray(report.spots) ? report.spots : {};

    for (const world of Object.keys(reported).slice(0, 80)) {
        if (!WORLD_ID.test(world)) continue;
        const slots: Record<string, [number, number][]> = {};
        for (const slot of ["1", "2", "3", "4", "5", "6"]) {
            const points = list(reported[world]?.[slot], MAX_SPOTS).map((point: any): [number, number] => [num(point?.[0]), num(point?.[1])]);
            if (points.length > 0) slots[slot] = points;
        }
        if (Object.keys(slots).length > 0) spots[world] = slots;
    }

    return {
        mode: report?.mode === "Manual" ? "Manual" : "Auto",
        here: text(report?.here, 40) ?? undefined,
        edit: text(report?.edit, 40) ?? undefined,
        area: report?.area !== false,
        team: list(report?.team, 6).map((unit: any) => ({
            slot: num(unit?.slot),
            name: text(unit?.name, 40) ?? "-",
            range: num(unit?.range),
        })),
        maps: list(report?.maps, 80)
            .filter((map: any) => WORLD_ID.test(String(map?.id ?? "")))
            .map((map: any) => ({
                id: String(map.id),
                name: text(map?.name, 60) ?? String(map.id),
                x: num(map?.x),
                z: num(map?.z),
                size: num(map?.size) || 1,
                cam: Array.isArray(map?.cam) && map.cam.length === 12 ? map.cam.map(num) : undefined,
                fov: num(map?.fov),
                crop: num(map?.crop),
                y: num(map?.y),
            })),
        spots,
        locks: list(report?.locks, 200).map((lock: unknown) => text(lock, 50) ?? "").filter((lock: string) => lock !== ""),
    };
}

function cleanReport(report: any): Record<string, unknown> {
    const level = report?.level;
    const location = report?.location;
    const session = report?.session;
    const totals = report?.totals;

    return {
        level:
            level && typeof level === "object"
                ? { level: num(level.level), xp: num(level.xp), need: num(level.need), max: level.max === true }
                : null,
        location: {
            inMatch: location?.inMatch === true,
            map: text(location?.map, 60) ?? undefined,
            detail: text(location?.detail, 80) ?? undefined,
        },
        currencies: list(report?.currencies, 8).map((c: any) => ({
            icon: icon(c?.icon),
            label: text(c?.label, 24) ?? "-",
            value: num(c?.value),
            delta: num(c?.delta),
        })),
        gains: list(report?.gains, 24).map((g: any) => ({
            icon: icon(g?.icon),
            label: text(g?.label, 40) ?? "-",
            delta: num(g?.delta),
            total: num(g?.total),
        })),
        recent: list(report?.recent, 8).map((m: any) => ({
            won: m?.won === true,
            mode: text(m?.mode, 24) ?? "-",
            map: text(m?.map, 40) ?? "-",
            difficulty: text(m?.difficulty, 24) ?? "-",
            wave: num(m?.wave),
            kills: num(m?.kills),
            at: num(m?.at),
            character: text(m?.character, 40) ?? "-",
        })),
        team: list(report?.team, 15).map((t: any, index: number) => ({
            slot: num(t?.slot) || index + 1,
            locked: t?.locked === true,
            name: text(t?.name, 40) ?? undefined,
            rarity: text(t?.rarity, 20) ?? undefined,
            evolved: t?.evolved === true,
        })),
        session: { runtime: num(session?.runtime), matches: num(session?.matches), wins: num(session?.wins) },
        totals: {
            played: num(totals?.played),
            wins: num(totals?.wins),
            kills: num(totals?.kills),
            deaths: num(totals?.deaths),
        },
    };
}

function cleanAdventures(report: any): Record<string, unknown> {
    const location = report?.location;
    const session = report?.session;

    return {
        location: {
            inMatch: location?.inMatch === true,
            map: text(location?.map, 60) ?? undefined,
            mode: text(location?.mode, 24) ?? undefined,
            difficulty: text(location?.difficulty, 24) ?? undefined,
            event: location?.event === true,
            wave: num(location?.wave),
            waves: num(location?.waves),
            money: num(location?.money),
            dps: num(location?.dps),
            count: num(location?.count),
        },
        field: list(report?.field, 20).map((u: any) => ({
            name: text(u?.name, 40) ?? "-",
            level: num(u?.level),
            max: num(u?.max),
            dps: num(u?.dps),
        })),
        currencies: list(report?.currencies, 6).map((c: any) => ({
            icon: icon(c?.icon),
            label: text(c?.label, 24) ?? "-",
            value: num(c?.value),
            delta: num(c?.delta),
        })),
        xp: num(report?.xp),
        session: {
            runtime: num(session?.runtime),
            matches: num(session?.matches),
            wins: num(session?.wins),
            damage: num(session?.damage),
            kills: num(session?.kills),
            bestWave: num(session?.bestWave),
        },
        recent: list(report?.recent, 8).map((m: any) => ({
            won: m?.won === true,
            left: m?.left === true,
            map: text(m?.map, 60) ?? "-",
            title: text(m?.title, 30) ?? undefined,
            mode: text(m?.mode, 24) ?? "-",
            difficulty: text(m?.difficulty, 24) ?? undefined,
            first: m?.first === true,
            wave: num(m?.wave),
            waves: num(m?.waves),
            time: num(m?.time),
            damage: num(m?.damage),
            kills: num(m?.kills),
            at: num(m?.at),
            gems: num(m?.gems),
            gold: num(m?.gold),
            coins: num(m?.coins),
        })),
        drops: list(report?.drops, 16).map((d: any) => ({ label: text(d?.label, 40) ?? "-", count: num(d?.count) })),
        units: list(report?.units, 8).map((u: any) => ({
            id: text(u?.id, 80) ?? undefined,
            name: text(u?.name, 40) ?? "-",
            rarity: text(u?.rarity, 20) ?? undefined,
            shiny: u?.shiny === true,
        })),
        inventory: list(report?.inventory, 500).map((u: any) => ({
            id: text(u?.id, 80) ?? undefined,
            name: text(u?.name, 40) ?? "-",
            rarity: text(u?.rarity, 20) ?? undefined,
            shiny: u?.shiny === true,
            count: Math.max(1, num(u?.count)),
            limited: u?.limited === true,
            traits: list(u?.traits, 8).map((trait: unknown) => text(trait, 32)).filter(Boolean),
            level: num(u?.level),
            equipped: u?.equipped === true,
        })),
        inventoryCount: num(report?.inventoryCount),
        items: list(report?.items, 600).map((item: any) => ({
            id: text(item?.id, 100) ?? undefined,
            name: text(item?.name, 80) ?? "-",
            count: Math.max(0, num(item?.count)),
            category: text(item?.category, 40) ?? undefined,
            rarity: text(item?.rarity, 20) ?? undefined,
            image: typeof item?.image === "string" && /^https:\/\//i.test(item.image) ? item.image.slice(0, 500) : undefined,
        })),
        team: list(report?.team, 6).map((t: any, index: number) => ({
            id: text(t?.id, 80) ?? undefined,
            slot: num(t?.slot) || index + 1,
            name: text(t?.name, 40) ?? "-",
            rarity: text(t?.rarity, 20) ?? undefined,
            shiny: t?.shiny === true,
            trait: text(t?.trait, 40) ?? undefined,
            level: num(t?.level),
            image: typeof t?.image === "string" && /^https:\/\//i.test(t.image) ? t.image.slice(0, 500) : undefined,
        })),
        active: list(report?.active, 16).map((a: unknown) => text(a, 30) ?? "").filter((a: string) => a !== ""),
    };
}

const KL_CATEGORIES = new Set(["Sword", "Fruit", "Accessory", "Material", "Fish", "Collectible"]);

function klCategory(value: unknown): string {
    const out = String(value ?? "");
    return KL_CATEGORIES.has(out) ? out : "Material";
}

/** Auto Get Items: the item being hunted, its parts (have/need), quest step and the items it needs first. */
function cleanLegacyItem(item: any): Record<string, unknown> | undefined {
    if (!item || typeof item !== "object") return undefined;
    const name = text(item?.name, 60);
    if (!name) return undefined;
    const art = item?.art;
    const artCat = art?.cat === "Sword" || art?.cat === "Accessory" ? art.cat : undefined;
    return {
        name,
        group: text(item?.group, 30) ?? undefined,
        status: text(item?.status, 200) ?? undefined,
        step: text(item?.step, 20) ?? undefined,
        idle: item?.idle === true || undefined,
        needs: list(item?.needs, 12).map((r: any) => ({
            name: text(r?.name, 60) ?? "-",
            have: Math.max(0, num(r?.have)),
            need: Math.max(0, num(r?.need)),
        })),
        missing: list(item?.missing, 8).map((m: any) => ({ name: text(m?.name, 60) ?? "-", auto: m?.auto === true })),
        next: list(item?.next, 8).map((n: unknown) => text(n, 60) ?? "").filter((n: string) => n !== ""),
        art: artCat && text(art?.id, 80) ? { cat: artCat, id: text(art.id, 80) } : undefined,
    };
}

function cleanLegacy(report: any): Record<string, unknown> {
    const now = report?.now;
    const player = report?.player;
    const stats = player?.stats;

    return {
        now: {
            key: text(now?.key, 40) ?? undefined,
            running: now?.running === true,
            name: text(now?.name, 60) ?? "-",
            info: text(now?.info, 160) ?? undefined,
            page: text(now?.page, 40) ?? undefined,
            target: text(now?.target, 60) ?? undefined,
            hp: now?.hp === undefined ? undefined : Math.max(0, Math.min(100, num(now?.hp))),
            quest: text(now?.quest, 60) ?? undefined,
            questDone: num(now?.questDone),
            questNeed: num(now?.questNeed),
            questMob: text(now?.questMob, 60) ?? undefined,
            queue: list(now?.queue, 40).map((q: any) => ({ name: text(q?.name, 60) ?? "-", on: q?.on === true, now: q?.now === true })),
            item: cleanLegacyItem(now?.item),
        },
        player: {
            level: num(player?.level),
            exp: num(player?.exp),
            need: num(player?.need),
            sea: num(player?.sea),
            seaName: text(player?.seaName, 30) ?? undefined,
            race: text(player?.race, 30) ?? undefined,
            fruit: text(player?.fruit, 40) ?? undefined,
            fruitId: text(player?.fruitId, 40) ?? undefined,
            style: text(player?.style, 40) ?? undefined,
            sword: text(player?.sword, 60) ?? undefined,
            accessory: text(player?.accessory, 60) ?? undefined,
            title: text(player?.title, 60) ?? undefined,
            crew: text(player?.crew, 40) ?? undefined,
            stats: {
                melee: num(stats?.melee),
                defense: num(stats?.defense),
                sword: num(stats?.sword),
                fruit: num(stats?.fruit),
                points: num(stats?.points),
            },
            pvp: player?.pvp === true,
            armament: player?.armament === true,
            conqueror: player?.conqueror === true,
        },
        currencies: list(report?.currencies, 6).map((c: any) => ({
            icon: icon(c?.icon),
            label: text(c?.label, 24) ?? "-",
            value: num(c?.value),
            delta: num(c?.delta),
        })),
        days: list(report?.days, 7).map((d: any) => ({
            date: /^\d{4}-\d{2}-\d{2}$/.test(String(d?.date ?? "")) ? String(d.date) : "-",
            beli: num(d?.beli),
            gems: num(d?.gems),
            levels: num(d?.levels),
            bounty: num(d?.bounty),
            chests: num(d?.chests),
            items: list(d?.items, 80).map((i: any) => ({
                cat: klCategory(i?.cat),
                id: text(i?.id, 80) ?? "-",
                name: text(i?.name, 80) ?? "-",
                tier: text(i?.tier, 20) ?? undefined,
                count: Math.max(0, num(i?.count)),
            })),
        })),
        bag: list(report?.bag, 600).map((i: any) => ({
            cat: klCategory(i?.cat),
            id: text(i?.id, 80) ?? "-",
            name: text(i?.name, 80) ?? "-",
            tier: text(i?.tier, 20) ?? undefined,
            count: Math.max(0, num(i?.count)),
            equipped: i?.equipped === true,
            stored: i?.stored === true,
            upgrade: num(i?.upgrade) || undefined,
            enchant: text(i?.enchant, 40) ?? undefined,
        })),
        session: { runtime: num(report?.session?.runtime) },
    };
}

/** What a run reports about its part in a carry (state.Carry). */
/** the stage an account would farm if carried (Anime-Zero-KT Carry.Want) */
export interface CarryWant {
    /** what accounts are bucketed by: mode:map:act:difficulty(:next) */
    group: string;
    /** the script's plan key (loss blocks, act unlock runs) */
    key: string;
    mode: string;
    map: string;
    chapter: number;
    difficulty: number;
    next: boolean;
    label: string;
}

export interface CarryReport {
    role?: "mother" | "child";
    /** mother: the lobby room it opened for the group */
    room?: number;
    /** child: wants another stage than its group plays now */
    done?: boolean;
    /** has Sung Jinwoo */
    jinwoo?: boolean;
    /** how strong the account is - the strongest of a bucket carries it */
    power?: number;
    /** strong enough for raids on its own */
    raid?: boolean;
    /** the stage it would farm if carried, and whether it clears that stage on its own */
    want?: CarryWant;
    can?: boolean;
    /** real damage per second (matchStats.damage over fight time, last 5 samples) - the most carries first */
    damage?: number;
    /** the game's Damage % stat */
    damagePct?: number;
    /** every goal done: farms gems, carries whenever kaitan need it */
    finished?: boolean;
}

const CARRY_WORD = /^[A-Za-z0-9_:. -]{1,64}$/;

function cleanCarryWant(raw: unknown): CarryWant | undefined {
    if (!raw || typeof raw !== "object") return undefined;
    const v = raw as Record<string, unknown>;
    const word = (x: unknown) => (typeof x === "string" && CARRY_WORD.test(x) ? x : null);
    const group = word(v.group), key = word(v.key), mode = word(v.mode), map = word(v.map);
    const chapter = Number(v.chapter), difficulty = Number(v.difficulty);
    if (!group || !key || !mode || !map) return undefined;
    if (!Number.isInteger(chapter) || chapter < 0 || chapter > 20) return undefined;
    if (!Number.isInteger(difficulty) || difficulty < 1 || difficulty > 4) return undefined;
    return {
        group, key, mode, map, chapter, difficulty,
        next: v.next === true,
        label: typeof v.label === "string" ? v.label.slice(0, 64) : map,
    };
}

export function cleanCarryReport(raw: unknown): CarryReport | undefined {
    if (!raw || typeof raw !== "object") return undefined;
    const value = raw as Record<string, unknown>;
    const out: CarryReport = {};
    if (value.role === "mother" || value.role === "child") out.role = value.role;
    const room = Number(value.room);
    if (Number.isInteger(room) && room >= 1 && room <= 50) out.room = room;
    if (typeof value.done === "boolean") out.done = value.done;
    if (typeof value.jinwoo === "boolean") out.jinwoo = value.jinwoo;
    const power = Number(value.power);
    if (Number.isFinite(power) && power >= 0 && power < 1e6) out.power = Math.round(power);
    if (typeof value.raid === "boolean") out.raid = value.raid;
    const want = cleanCarryWant(value.want);
    if (want) out.want = want;
    if (typeof value.can === "boolean") out.can = value.can;
    const damage = Number(value.damage);
    if (value.damage != null && Number.isFinite(damage) && damage >= 0 && damage < 1e9) out.damage = Math.round(damage);
    const damagePct = Number(value.damagePct);
    if (value.damagePct != null && Number.isFinite(damagePct) && damagePct >= 0 && damagePct < 1e6) out.damagePct = Math.round(damagePct);
    if (typeof value.finished === "boolean") out.finished = value.finished;
    return out;
}


/**
 * The script's Game / Stats / Sections, cut to size. They arrive from a client
 * and go straight back out to a page, so every string is capped and every list
 * is bounded; anything malformed is dropped rather than rejected, the GFC
 * fields beside them are untouched.
 */
export function cleanGenericState(state: KaitanState): KaitanState {
    const out: KaitanState = { ...state };

    const game = text(state?.Game, 40);
    if (game) out.Game = game;
    else delete out.Game;

    if (Array.isArray(state?.Stats)) {
        out.Stats = state.Stats.slice(0, 4)
            .map((stat: any) => ({
                label: text(stat?.label, 24) ?? "",
                value: text(stat?.value, 40) ?? "-",
                hint: text(stat?.hint, 40) ?? undefined,
                icon: icon(stat?.icon) || undefined,
            }))
            .filter((stat) => stat.label !== "");
    } else {
        delete out.Stats;
    }

    if (Array.isArray(state?.Sections)) {
        out.Sections = state.Sections.slice(0, 8)
            .map((section: any) => ({
                title: text(section?.title, 40) ?? "",
                rows: (Array.isArray(section?.rows) ? section.rows : [])
                    .slice(0, 12)
                    .map((row: any) => ({ label: text(row?.label, 40) ?? "", value: text(row?.value, 80) ?? "-" }))
                    .filter((row: { label: string }) => row.label !== ""),
            }))
            .filter((section) => section.title !== "");
    } else {
        delete out.Sections;
    }

    if (state?.Report && typeof state.Report === "object") out.Report = cleanReport(state.Report);
    else delete out.Report;

    if (state?.Adventures && typeof state.Adventures === "object") out.Adventures = cleanAdventures(state.Adventures);
    else delete out.Adventures;

    if (state?.Legacy && typeof state.Legacy === "object") out.Legacy = cleanLegacy(state.Legacy);
    else delete out.Legacy;

    if (state?.Hologram && typeof state.Hologram === "object") out.Hologram = cleanHologram(state.Hologram);
    else delete out.Hologram;

    if (state?.DungeonConfig && typeof state.DungeonConfig === "object") out.DungeonConfig = cleanDungeonConfig(state.DungeonConfig);
    else delete out.DungeonConfig;

    if (state?.Popups && typeof state.Popups === "object") out.Popups = cleanPopups(state.Popups);
    else delete out.Popups;

    if (Array.isArray(state?.Controls)) out.Controls = cleanControls(state.Controls);
    else delete out.Controls;

    // Kaitan "Start farm" switch: true = farming, false = waiting for the button
    if (typeof (state as any)?.Farming !== "boolean") delete (out as any).Farming;

    // carry: role / room / done / jinwoo (lib/kaitan-carry.ts)
    const carry = cleanCarryReport((state as any)?.Carry);
    if (carry) (out as any).Carry = carry;
    else delete (out as any).Carry;

    return out;
}

/**
 * What the run is aiming at. One target -- the rebirth count -- plus an
 * optional egg stash to sit on. Rarity has no target: there is nothing above
 * secret to stop at and no reason to stop below it, so the run climbs for as
 * long as it lasts and the rarity reached is reported rather than checked off.
 */
export interface KaitanGoal {
    Rebirth?: number;
    Eggs?: number;
}

/**
 * How the script is being run. "kaitan" is the automated grind towards a goal
 * (progress, parts, a finish line); "manual" (แบบธรรมดา) is the same script
 * played by hand, which reports the account's state but has no goal to measure
 * progress against. The script says which in the report's `mode` field.
 */
export type ScriptMode = "manual" | "kaitan";

export const SCRIPT_MODES: readonly ScriptMode[] = ["manual", "kaitan"];

/** Anything but an explicit "manual" is a Kaitan run: scripts from before the
    field existed never sent it, and they are all Kaitan runs. */
export function parseMode(value: unknown): ScriptMode {
    return value === "manual" ? "manual" : "kaitan";
}

/** A run that has not reported for this long is shown as offline. */
export const OFFLINE_AFTER_MS = 90_000;

/** ...and this long after that it is dropped from memory entirely. */
export const FORGET_AFTER_MS = 30 * 60_000;

/** Least time between two history points for one account. */
export const SAMPLE_EVERY_MS = 120_000;

/** How many history points one account keeps. 120 x 2min = four hours. */
export const SAMPLE_LIMIT = 120;

/** A leaked key must not be able to fill memory with invented accounts. */
export const MAX_ACCOUNTS_PER_OWNER = 200;

// ── API key ──────────────────────────────────────────────────────────────
//
// There is no table to keep keys in, so the key carries its own owner and is
// signed: `vk_<discordId>_<signature>`. The signature is an HMAC of the
// Discord id under the app secret, which makes the key unforgeable without
// storing anything, and lets /api/kaitan/report tell whose dashboard a
// snapshot belongs to by reading the key alone.
//
// The trade is that a key cannot be revoked one at a time — rotating means
// changing KAITAN_SECRET, which invalidates every key at once. For a value
// that only ever authorises "write my own status", that is the right trade.

function keySecret(): string {
    const secret = process.env.KAITAN_SECRET || process.env.NEXTAUTH_SECRET;

    if (!secret) {
        throw new Error("KAITAN_SECRET or NEXTAUTH_SECRET must be set");
    }

    return secret;
}

function sign(discordId: string): string {
    return crypto.createHmac("sha256", keySecret()).update(`kaitan:${discordId}`).digest("hex").slice(0, 32);
}

export function apiKeyFor(discordId: string): string {
    return `vk_${discordId}_${sign(discordId)}`;
}

/** The Discord id inside a key, or null when the signature does not check out. */
export function ownerOfKey(key: string): string | null {
    const match = /^vk_(\d{5,25})_([0-9a-f]{32})$/.exec(key.trim());

    if (!match) return null;

    const [, discordId, signature] = match;
    const expected = sign(discordId);

    // constant time: the signature is the only thing standing between a
    // guesser and someone else's dashboard
    const a = Buffer.from(signature);
    const b = Buffer.from(expected);

    if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) return null;

    return discordId;
}

/**
 * The Discord id behind a Valkyrie licence key.
 *
 * The loader already verified this key against `whitelist_tokens` before the
 * script was allowed to run, which makes it the one secret every legitimate
 * run is holding without anyone pasting anything. Reading it back here is a
 * lookup on a table that already exists — no new storage, and the row is only
 * read, never written.
 *
 * Note what this is not: `identifyexecutor()` and the Roblox user id are both
 * public facts about a session. Neither can stand in for this, because neither
 * is a secret and neither says which customer the session belongs to.
 */
//
// Every run reports every few seconds with the same key, so the answer is kept
// per process: a hit for five minutes, a miss for one (a mistyped or revoked key
// is retried soon, but cannot turn each report into a database read). A key
// deactivated in the whitelist stops working within TOKEN_HIT_MS.
const TOKEN_HIT_MS = 5 * 60_000;
const TOKEN_MISS_MS = 60_000;
const globalForTokens = globalThis as unknown as { __kaitanTokenOwners?: Map<string, { owner: string | null; at: number }> };
const tokenOwners = (globalForTokens.__kaitanTokenOwners ??= new Map());

export async function ownerOfToken(token: string): Promise<string | null> {
    const clean = token.trim();

    if (clean === "" || clean.length > 255) return null;

    const now = Date.now();
    const hit = tokenOwners.get(clean);
    if (hit && now - hit.at < (hit.owner ? TOKEN_HIT_MS : TOKEN_MISS_MS)) return hit.owner;

    try {
        const row = await prisma.whitelist_tokens.findUnique({
            where: { token: clean },
            select: { discord_id: true, is_active: true },
        });

        let owner = !row || row.is_active === false ? null : row.discord_id.toString();
        // A customer's extra machines (เครื่อง 2, 3, ... from the Discord bot) are
        // licence rows of their own under a negative internal id; the person
        // who owns them is in license_machines.
        if (owner && row && row.discord_id < BigInt(0)) {
            const link = await prisma.$queryRaw<{ owner_id: bigint }[]>`
                SELECT owner_id FROM license_machines WHERE license_id = ${row.discord_id} LIMIT 1`;
            owner = link[0] ? link[0].owner_id.toString() : null;
        }
        tokenOwners.set(clean, { owner, at: now });
        if (tokenOwners.size > 10_000) tokenOwners.clear(); // bounded: a flood of junk keys cannot grow it
        return owner;
    } catch {
        // database trouble: keep serving a key we already know rather than
        // dropping every run's report until it recovers
        return hit?.owner ?? null;
    }
}

// ── Roblox ───────────────────────────────────────────────────────────────
//
// These run inside /api/kaitan/report. Without a timeout a slow Roblox API held
// every report open, and without a backoff an account whose headshot was still
// rendering (or failing) asked again on every single report.

const ROBLOX_TIMEOUT_MS = 3_000;
const ROBLOX_RETRY_MS = 5 * 60_000;
const globalForRoblox = globalThis as unknown as { __robloxTried?: Map<string, number> };
const robloxTried = (globalForRoblox.__robloxTried ??= new Map());

/** False while a lookup for this key failed less than ROBLOX_RETRY_MS ago. */
function mayAskRoblox(key: string): boolean {
    const last = robloxTried.get(key);
    if (last && Date.now() - last < ROBLOX_RETRY_MS) return false;
    robloxTried.set(key, Date.now());
    if (robloxTried.size > 20_000) robloxTried.clear();
    return true;
}

/** Headshot for a Roblox user id, or null while it is still rendering. */
export async function fetchRobloxAvatar(robloxId: string): Promise<string | null> {
    if (!mayAskRoblox(`avatar:${robloxId}`)) return null;
    try {
        const res = await fetch(
            `https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=${robloxId}&size=150x150&format=Png&isCircular=false`,
            { cache: "no-store", signal: AbortSignal.timeout(ROBLOX_TIMEOUT_MS) },
        );
        if (!res.ok) return null;

        const body = await res.json();
        const entry = body?.data?.[0];

        return entry?.state === "Completed" && entry?.imageUrl ? String(entry.imageUrl) : null;
    } catch {
        return null;
    }
}

/** Roblox username/display name, used when the script did not send them. */
export async function fetchRobloxUser(robloxId: string): Promise<{ name?: string; displayName?: string } | null> {
    if (!mayAskRoblox(`user:${robloxId}`)) return null;
    try {
        const res = await fetch(`https://users.roblox.com/v1/users/${robloxId}`, {
            cache: "no-store",
            signal: AbortSignal.timeout(ROBLOX_TIMEOUT_MS),
        });
        if (!res.ok) return null;

        const body = await res.json();
        return { name: body?.name, displayName: body?.displayName };
    } catch {
        return null;
    }
}

// ── Discord ──────────────────────────────────────────────────────────────

/** Discord only accepts its own webhook hosts; anything else is a typo or worse. */
export function isDiscordWebhook(url: string): boolean {
    try {
        const parsed = new URL(url);
        return (
            parsed.protocol === "https:" &&
            (parsed.hostname === "discord.com" ||
                parsed.hostname === "discordapp.com" ||
                parsed.hostname === "canary.discord.com" ||
                parsed.hostname === "ptb.discord.com") &&
            parsed.pathname.startsWith("/api/webhooks/")
        );
    } catch {
        return false;
    }
}

export interface WebhookField {
    name: string;
    value: string;
    inline?: boolean;
}

/**
 * Post one embed to a Discord webhook. Never throws — the only caller is the
 * settings page's test button, and a webhook the user pasted wrong should read
 * as "ส่งไม่สำเร็จ", not as a 500.
 */
export async function sendDiscordWebhook(
    url: string,
    embed: { title: string; description?: string; color?: number; fields?: WebhookField[]; thumbnail?: string; footer?: string },
): Promise<boolean> {
    if (!isDiscordWebhook(url)) return false;

    try {
        const res = await fetch(url, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                username: "Valkyrie Hub // Kaitan",
                embeds: [
                    {
                        title: embed.title,
                        description: embed.description,
                        color: embed.color ?? 0xffffff,
                        fields: embed.fields ?? [],
                        thumbnail: embed.thumbnail ? { url: embed.thumbnail } : undefined,
                        footer: { text: embed.footer ?? "Valkyrie Hub" },
                        timestamp: new Date().toISOString(),
                    },
                ],
            }),
        });

        return res.ok;
    } catch {
        return false;
    }
}

// ── formatting ───────────────────────────────────────────────────────────

/** Compact money for a Discord field or a table cell: 1.2M, 950K, 400. */
export function formatMoney(value: number): string {
    const units = ["", "K", "M", "B", "T"];
    let n = value;
    let i = 0;

    while (Math.abs(n) >= 1000 && i < units.length - 1) {
        n /= 1000;
        i += 1;
    }

    return (i === 0 ? Math.round(n).toString() : n.toFixed(2)) + units[i];
}

export function isOnline(lastSeenAt: number): boolean {
    return Date.now() - lastSeenAt < OFFLINE_AFTER_MS;
}

/**
 * The Discord account behind a script's `x-valkyrie-key`: the signed settings
 * key (vk_...) or the licence key the loader already checked. "secret" means
 * the server cannot check signed keys at all — a misconfiguration, not a bad key.
 */
export async function ownerOfScriptKey(key: string | null | undefined): Promise<string | null | "secret"> {
    const clean = key?.trim();

    if (!clean) return null;

    if (clean.startsWith("vk_")) {
        try {
            return ownerOfKey(clean);
        } catch {
            return "secret";
        }
    }

    return ownerOfToken(clean);
}

// ── Control Script ───────────────────────────────────────────────────────

/** What a control can be set to: a switch, a number, a choice (or several), some text, or nothing for a button. */
export type ControlValue = boolean | number | string | string[] | null;

export type ControlKind = "toggle" | "slider" | "dropdown" | "textbox" | "button";

const CONTROL_KINDS: ControlKind[] = ["toggle", "slider", "dropdown", "textbox", "button"];
const MAX_TEXT = 500;
/** Pasted codes (macro, placement, settings): the script says which boxes take this much. */
const MAX_LONG_TEXT = 100_000;
const MAX_OPTIONS = 250;

function cleanOption(value: unknown): string | null {
    if (typeof value !== "string" && typeof value !== "number") return null;
    const out = String(value);
    return out.length === 0 || out.length > 100 ? null : out;
}

function cleanControlItem(item: any): Record<string, unknown> | null {
    const flag = String(item?.flag ?? "");
    const name = text(item?.name, 60);

    if (!/^[A-Za-z0-9_]{1,64}$/.test(flag) || !name) return null;

    const kind: ControlKind = CONTROL_KINDS.includes(item?.kind) ? item.kind : "toggle";
    const out: Record<string, unknown> = { flag, kind, name, desc: text(item?.desc, 200) ?? undefined };

    switch (kind) {
        case "toggle":
            out.value = item?.value === true;
            break;
        case "slider": {
            const min = num(item?.min);
            const max = Math.max(min, num(item?.max));
            out.min = min;
            out.max = max;
            out.step = num(item?.step) > 0 ? num(item.step) : 1;
            out.suffix = text(item?.suffix, 12) ?? undefined;
            out.value = Math.min(max, Math.max(min, num(item?.value)));
            break;
        }
        case "dropdown": {
            const options = list(item?.options, MAX_OPTIONS)
                .map(cleanOption)
                .filter((option): option is string => option !== null);
            out.options = options;
            out.multi = item?.multi === true;
            // ordered = the value's order is the order the hub works in / keep = every option stays (reorder only)
            if (out.multi && item?.ordered === true) out.ordered = true;
            if (out.multi && item?.keep === true) out.keep = true;
            if (item?.costs && typeof item.costs === "object") {
                out.costs = Object.fromEntries(options.map((option) => [option, num(item.costs[option])]));
            }
            if (item?.details && typeof item.details === "object") {
                out.details = Object.fromEntries(
                    options.map((option) => {
                        const detail = item.details[option];
                        const art = text(detail?.art, 100);
                        return [option, {
                            name: text(detail?.name, 60) ?? option,
                            rarity: text(detail?.rarity, 20) ?? undefined,
                            sub: text(detail?.sub, 40) ?? undefined,
                            // "<Category>|<game id>" for lib/kl-item-images.ts
                            art: art && /^[A-Za-z]{1,20}\|[^<>"]{1,80}$/.test(art) ? art : undefined,
                        }];
                    }),
                );
            }
            out.value = out.multi
                ? list(item?.value, MAX_OPTIONS).map(cleanOption).filter((option): option is string => option !== null)
                : cleanOption(item?.value) ?? "";
            break;
        }
        case "textbox":
            // transient = write-only: a long code or a webhook URL, never reported back
            out.transient = item?.transient === true;
            out.maxLength = Math.min(MAX_LONG_TEXT, Math.max(MAX_TEXT, num(item?.maxLength)));
            out.value = !out.transient && typeof item?.value === "string" ? item.value.slice(0, MAX_TEXT) : "";
            out.placeholder = text(item?.placeholder, 60) ?? undefined;
            break;
        case "button":
            out.value = null;
            if (/^[a-z]{1,20}$/.test(String(item?.popup ?? ""))) out.popup = item.popup;
            break;
    }

    return out;
}

function cleanControls(pages: unknown): unknown[] {
    return list(pages, 40)
        .map((page: any) => ({
            name: text(page?.name, 40) ?? "",
            icon: text(page?.icon, 30) ?? undefined,
            category: text(page?.category, 30) ?? undefined,
            sections: list(page?.sections, 16)
                .map((section: any) => ({
                    name: text(section?.name, 40) ?? "",
                    icon: text(section?.icon, 30) ?? undefined,
                    side: num(section?.side) === 2 ? 2 : 1,
                    items: list(section?.items, 60)
                        .map(cleanControlItem)
                        .filter((item): item is Record<string, unknown> => item !== null),
                }))
                .filter((section) => section.name !== "" && section.items.length > 0),
        }))
        .filter((page) => page.name !== "" && page.sections.length > 0);
}

function cleanDungeonConfig(report: any): Record<string, unknown> {
    const teams: Record<string, { name: string; rarity?: string }[]> = {};
    const reported = report?.teams && typeof report.teams === "object" && !Array.isArray(report.teams) ? report.teams : {};

    for (const name of Object.keys(reported).slice(0, 8)) {
        const key = text(name, 20);
        if (!key) continue;
        teams[key] = list(reported[name], 6).map((unit: any) => ({ name: text(unit?.name, 40) ?? "-", rarity: text(unit?.rarity, 20) ?? undefined }));
    }

    const [page] = cleanControls([{ name: "Dungeon", sections: report?.sections }]) as any[];
    return { sections: page?.sections ?? [], teams };
}

function cleanWindows(reported: any): Record<string, unknown> {
    const out: Record<string, unknown> = {};
    if (!reported || typeof reported !== "object" || Array.isArray(reported)) return out;
    for (const key of Object.keys(reported).slice(0, 12)) {
        if (!/^[a-z]{1,20}$/.test(key)) continue;
        const window = reported[key];
        const tabs = list(window?.tabs, 12)
            .map((tab: any) => {
                const [page] = cleanControls([{ name: text(tab?.name, 40) ?? "-", sections: tab?.sections }]) as any[];
                return page ? { name: page.name, sections: page.sections } : null;
            })
            .filter(Boolean);
        if (tabs.length === 0) continue;
        out[key] = { title: text(window?.title, 40) ?? key, subtitle: text(window?.subtitle, 120) ?? undefined, tabs };
    }
    return out;
}

function cleanPopups(report: any): Record<string, unknown> {
    const out: Record<string, unknown> = {};

    // King Legacy: every separate window as tabs of control sections (components/account/hub-popups.tsx HubWindow)
    const windows = cleanWindows(report?.windows);
    if (Object.keys(windows).length > 0) out.windows = windows;

    for (const key of ["lock", "feed", "fuse"]) {
        if (!report?.[key]) continue;
        const [page] = cleanControls([{ name: key, sections: report[key]?.sections }]) as any[];
        out[key] = { sections: page?.sections ?? [] };
    }

    const macro = report?.macro;
    if (macro && typeof macro === "object") {
        const picks: Record<string, string> = {};
        const reported = macro.picks && typeof macro.picks === "object" && !Array.isArray(macro.picks) ? macro.picks : {};
        for (const key of Object.keys(reported).slice(0, 2000)) {
            const name = text(reported[key], 100);
            if (name && key.length <= 140) picks[key] = name;
        }
        out.macro = {
            modes: list(macro.modes, 20).map((mode: any) => ({
                name: text(mode?.name, 40) ?? "-",
                hint: text(mode?.hint, 120) ?? undefined,
                use: mode?.use === true,
                maps: list(mode?.maps, 200).map((map: unknown) => text(map, 80) ?? "-"),
            })),
            macros: list(macro.macros, 250).map((name: unknown) => text(name, 100) ?? "").filter((name: string) => name !== ""),
            picks,
        };
    }

    const steps = report?.steps;
    if (steps && typeof steps === "object") {
        out.steps = {
            macro: text(steps.macro, 100) ?? "",
            total: num(steps.total),
            steps: list(steps.steps, 400).map((step: any) => ({
                type: text(step?.type, 20) ?? "-",
                tag: text(step?.tag, 20) ?? undefined,
                detail: text(step?.detail, 60) ?? "",
                wave: num(step?.wave),
                time: num(step?.time),
                money: num(step?.money),
            })),
        };
    }

    return out;
}

function findControl(state: KaitanState | undefined, flag: string): any | null {
    const dungeon = state?.DungeonConfig as { sections?: unknown } | undefined;
    const popups = (state?.Popups ?? {}) as Record<string, unknown>;
    const windows = Object.values((popups.windows ?? {}) as Record<string, { tabs?: unknown[] }>).flatMap((window) => window?.tabs ?? []);
    for (const page of [...((state?.Controls as any[]) ?? []), dungeon ?? {}, popups.lock ?? {}, popups.feed ?? {}, popups.fuse ?? {}, ...windows] as any[]) {
        for (const section of page?.sections ?? []) {
            for (const item of section?.items ?? []) {
                if (item?.flag === flag) return item;
            }
        }
    }

    return null;
}

/**
 * Map editor commands are not controls in the script's UI. One flag per target,
 * because the queue keeps only the newest command per flag:
 * HoloSpots_<slot>_<world> = "[[x,z],...]", HoloLock_<slot>_<world> = boolean,
 * HoloClear_<world> = true, HoloArea = boolean.
 */
function hologramValue(flag: string, value: unknown): ControlValue | undefined {
    if (/^HoloSpots_[1-6]_[A-Za-z0-9_]{1,40}$/.test(flag)) {
        if (typeof value !== "string" || value.length > 2000) return undefined;
        try {
            const points = JSON.parse(value);
            const valid =
                Array.isArray(points) &&
                points.length <= MAX_SPOTS &&
                points.every((point) => Array.isArray(point) && point.length === 2 && point.every((n) => typeof n === "number" && Number.isFinite(n)));
            return valid ? value : undefined;
        } catch {
            return undefined;
        }
    }
    if (/^HoloLock_[1-6]_[A-Za-z0-9_]{1,40}$/.test(flag) || flag === "HoloArea") return typeof value === "boolean" ? value : undefined;
    if (/^HoloClear_[A-Za-z0-9_]{1,40}$/.test(flag)) return value === true ? true : undefined;
    if (/^PopMacroUse_\d{1,3}$/.test(flag)) return typeof value === "boolean" ? value : undefined;
    if (/^PopMacroClear_\d{1,3}$/.test(flag)) return value === true ? true : undefined;
    if (/^PopMacroMap_\d{1,3}_\d{1,4}$/.test(flag)) return typeof value === "string" && value.length <= 100 ? value : undefined;
    if (/^PopStepDel_\d{1,4}$/.test(flag)) return typeof value === "string" && value.length <= 130 ? value : undefined;
    return undefined;
}

/**
 * The value to send for `flag`, checked against the control the script
 * reported: a number is clamped to the slider and snapped to its step, a
 * choice must be one of the dropdown's options. `undefined` = refuse.
 *
 * Without a report to check against (it reached another server instance),
 * only the shape is checked — the script checks again before applying, and
 * only ever touches controls its own UI has.
 */
export function controlValue(state: KaitanState | undefined, flag: string, value: unknown): ControlValue | undefined {
    if (!/^[A-Za-z0-9_]{1,64}$/.test(flag)) return undefined;

    if (flag.startsWith("Holo") || flag.startsWith("Pop")) return hologramValue(flag, value);

    const item = state ? findControl(state, flag) : null;

    if (state && !item) return undefined;

    if (!item) {
        if (value === null || typeof value === "boolean") return value;
        if (typeof value === "number") return Number.isFinite(value) ? value : undefined;
        if (typeof value === "string") return value.length <= MAX_LONG_TEXT ? value : undefined;
        if (Array.isArray(value) && value.length <= MAX_OPTIONS) {
            const options = value.map(cleanOption);
            return options.every((option) => option !== null) ? (options as string[]) : undefined;
        }
        return undefined;
    }

    switch (item.kind ?? "toggle") {
        case "toggle":
            return typeof value === "boolean" ? value : undefined;
        case "slider": {
            if (typeof value !== "number" || !Number.isFinite(value)) return undefined;
            const step = item.step > 0 ? item.step : 1;
            const snapped = Math.round((value - item.min) / step) * step + item.min;
            return Math.min(item.max, Math.max(item.min, Number(snapped.toFixed(6))));
        }
        case "dropdown": {
            const options: string[] = item.options ?? [];
            if (item.multi) {
                if (!(Array.isArray(value) && value.every((option) => typeof option === "string" && options.includes(option)))) return undefined;
                const picked = [...new Set(value as string[])];
                // a keep list is only reordered: every option must still be there
                return item.keep && picked.length !== options.length ? undefined : picked;
            }
            return typeof value === "string" && options.includes(value) ? value : undefined;
        }
        case "textbox":
            return typeof value === "string" && value.length <= (item.maxLength ?? MAX_TEXT) ? value : undefined;
        case "button":
            return null;
        default:
            return undefined;
    }
}
