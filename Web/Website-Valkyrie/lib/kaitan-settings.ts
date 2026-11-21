/**
 * Global Settings for Kaitan runs: one set of values per owner per game, set on
 * the Kaitan page and applied by every account of that owner running that game.
 *
 * Process memory only, like the runs and the Control Script queue (no database:
 * see lib/kaitan-store.ts). Two things make that enough:
 *
 *   - the script saves what it was given to its own file, so a site restart (or
 *     a report landing on an instance that never saw the settings) changes
 *     nothing for a run that already has them
 *   - the page keeps its own copy and sends it again when it opens and finds the
 *     server holding an older one (or none)
 *
 * Every write carries `at` (when the page saved it); the newest always wins, on
 * the server and in the script, so a stale copy can never overwrite a fresh one.
 */

export interface GlobalSettings {
    values: Record<string, unknown>;
    /** when the page saved these (ms) */
    at: number;
}

/** report state.Game -> settings key */
export function gameKey(game: unknown): string | null {
    const name = typeof game === "string" ? game.trim().toLowerCase() : "";
    if (name === "anime zero") return "anime-zero";
    return null;
}

export const SETTINGS_GAMES = ["anime-zero"] as const;

const globalRef = globalThis as unknown as { __kaitanSettings?: Map<string, GlobalSettings> };
const store: Map<string, GlobalSettings> = globalRef.__kaitanSettings ?? new Map();

if (!globalRef.__kaitanSettings) {
    globalRef.__kaitanSettings = store;
}

function keyOf(owner: string, game: string) {
    return `${owner}:${game}`;
}

export function getSettings(owner: string, game: string): GlobalSettings | null {
    return store.get(keyOf(owner, game)) ?? null;
}

/** Store unless something newer is already here. Answers what is stored afterwards. */
export function putSettings(owner: string, game: string, values: Record<string, unknown>, at: number): GlobalSettings {
    const current = store.get(keyOf(owner, game));

    if (!current || at > current.at) {
        const next = { values, at };
        store.set(keyOf(owner, game), next);
        return next;
    }

    return current;
}

// ── Anime Zero ──────────────────────────────────────────────────────────

const TRAITS = ["Supernova", "Deadeye", "Ferocity", "Sniper", "Hunter"] as const;
const ULTIMATE = ["Boss", "Always", "Never"] as const;

function str(value: unknown, max: number): string {
    return typeof value === "string" ? value.trim().slice(0, max) : "";
}

function clamp(value: unknown, min: number, max: number, fallback: number): number {
    const n = Number(value);
    if (!Number.isFinite(n)) return fallback;
    return Math.min(max, Math.max(min, Math.round(n * 10) / 10));
}

function bool(value: unknown, fallback: boolean): boolean {
    return typeof value === "boolean" ? value : fallback;
}

/**
 * Defaults = what Anime-Zero-KT.lua ships with, so "not set" and "set to the
 * default" look the same on the page.
 */
/** Anime Zero character slots (economyConfig.characterSlotCount, update 3) */
export const MAX_SLOTS = 15;

export const ANIME_ZERO_DEFAULTS = {
    Slots: ["Cursed King", "Sung Jinwoo", "Hu Tao", "LYTH", "Frieren", "Ye Shunguang"],
    Farm: { Height: 5, Radius: 8, Speed: 10, Ultimate: "Boss", CollectCash: false },
    Raid: { MinLevel: 40, MaxWait: 60 },
    Trait: { Keep: ["Supernova", "Deadeye", "Ferocity"] },
    Summon: { SpinBatch: 10 },
    Craft: { Enabled: true, Farm: true, Head: true, Face: true, Neck: true, Back: true },
    Performance: { Boost: true, WhiteScreen: true, FpsCap: 30 },
    HideName: true,
};

export type AnimeZeroSettings = typeof ANIME_ZERO_DEFAULTS;

/** Values from a browser, cut to what the script accepts. Anything malformed falls back to the default. */
export function cleanAnimeZero(raw: any): AnimeZeroSettings {
    const d = ANIME_ZERO_DEFAULTS;
    // the game has 15 character slots (update 3); a list that came in is kept at its own length
    const slots = Array.isArray(raw?.Slots) ? raw.Slots.slice(0, MAX_SLOTS) : [];
    const keep = Array.isArray(raw?.Trait?.Keep) ? raw.Trait.Keep : d.Trait.Keep;
    const ultimate = ULTIMATE.includes(raw?.Farm?.Ultimate) ? raw.Farm.Ultimate : d.Farm.Ultimate;

    return {
        Slots: slots.length > 0 ? slots.map((slot: unknown) => str(slot, 60)) : [...d.Slots],
        Farm: {
            Height: clamp(raw?.Farm?.Height, 0, 25, d.Farm.Height),
            Radius: clamp(raw?.Farm?.Radius, 0, 25, d.Farm.Radius),
            Speed: clamp(raw?.Farm?.Speed, 0, 50, d.Farm.Speed),
            Ultimate: ultimate,
            CollectCash: raw?.Farm?.CollectCash === true,
        },
        Raid: {
            MinLevel: clamp(raw?.Raid?.MinLevel, 0, 110, d.Raid.MinLevel),
            MaxWait: clamp(raw?.Raid?.MaxWait, 0, 110, d.Raid.MaxWait),
        },
        Trait: {
            Keep: keep.filter((name: unknown) => TRAITS.includes(name as any)).slice(0, TRAITS.length),
        },
        Summon: { SpinBatch: clamp(raw?.Summon?.SpinBatch, 1, 100, d.Summon.SpinBatch) },
        Craft: {
            Enabled: bool(raw?.Craft?.Enabled, d.Craft.Enabled),
            Farm: bool(raw?.Craft?.Farm, d.Craft.Farm),
            Head: bool(raw?.Craft?.Head, d.Craft.Head),
            Face: bool(raw?.Craft?.Face, d.Craft.Face),
            Neck: bool(raw?.Craft?.Neck, d.Craft.Neck),
            Back: bool(raw?.Craft?.Back, d.Craft.Back),
        },
        Performance: {
            Boost: bool(raw?.Performance?.Boost, d.Performance.Boost),
            WhiteScreen: bool(raw?.Performance?.WhiteScreen, d.Performance.WhiteScreen),
            FpsCap: Math.round(clamp(raw?.Performance?.FpsCap, 0, 240, d.Performance.FpsCap)),
        },
        HideName: bool(raw?.HideName, d.HideName),
    };
}

export function cleanSettings(game: string, raw: unknown): Record<string, unknown> | null {
    if (game === "anime-zero") return cleanAnimeZero(raw) as unknown as Record<string, unknown>;
    return null;
}
