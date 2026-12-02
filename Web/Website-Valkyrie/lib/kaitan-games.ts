/**
 * The games a Kaitan script exists for. The Kaitan page starts by picking one
 * of these, then only shows that game's accounts.
 *
 * Icons and names come straight from Roblox (the game's own icon, as shown on
 * roblox.com), fetched by universe id and kept in memory for an hour so the page
 * never waits on Roblox more than once in a while. If Roblox is down the picker
 * still works, just without pictures.
 */

export interface KaitanGame {
    key: string;
    /** short name shown on the page */
    name: string;
    universeId: number;
    /** root place, linked from the picker */
    placeId: number;
    /** every place the script reports from (lobby, matches, ...) */
    placeIds: number[];
    /** what the script sends as state.Game (none for GFC, which predates it) */
    stateGame: string | null;
}

export const KAITAN_GAMES: KaitanGame[] = [
    {
        key: "anime-zero",
        name: "Anime Zero",
        universeId: 10512942223,
        placeId: 114574503491412,
        placeIds: [114574503491412, 109151342576374],
        stateGame: "Anime Zero",
    },
    {
        key: "anime-adventures",
        name: "Anime Adventures",
        universeId: 3183403065,
        placeId: 8304191830,
        // lobby + the match places seen so far; state.Game is what actually identifies a run
        placeIds: [8304191830, 8349889591, 14229839966, 14918509670],
        stateGame: "Anime Adventures",
    },
    {
        key: "king-legacy",
        name: "King Legacy",
        universeId: 1451439645,
        placeId: 4520749081,
        // First / Second / Third Sea
        placeIds: [4520749081, 6381829480, 15759515082],
        stateGame: "King Legacy",
    },
    {
        key: "gfc",
        name: "Grow a Chicken Fighter",
        universeId: 10338952197,
        placeId: 94640181989498,
        placeIds: [94640181989498],
        stateGame: null,
    },
];

/** Which game a run belongs to: its state.Game first, then its place, else GFC (the one script that sends neither). */
export function gameOfRun(run: { state?: { Game?: unknown } | null; placeId?: string | null }): string {
    const sent = typeof run.state?.Game === "string" ? run.state.Game.trim().toLowerCase() : "";

    if (sent !== "") {
        const byName = KAITAN_GAMES.find((g) => g.stateGame?.toLowerCase() === sent);
        if (byName) return byName.key;
    }

    const place = Number(run.placeId);
    const byPlace = KAITAN_GAMES.find((g) => g.placeIds.includes(place));
    if (byPlace) return byPlace.key;

    return sent !== "" ? sent.replace(/[^a-z0-9]+/g, "-") : "gfc";
}

// ── Roblox icons ────────────────────────────────────────────────────────

interface IconCache {
    at: number;
    icons: Record<number, string>;
    covers: Record<number, string>;
    titles: Record<number, string>;
}

const ICON_TTL_MS = 60 * 60 * 1000;
const RETRY_MS = 60 * 1000;

const cacheRef = globalThis as unknown as { __kaitanGameIcons?: IconCache };

/** Roblox game icons, landscape thumbnails and titles, cached for an hour. */
export async function gameIcons(): Promise<{ icons: Record<number, string>; covers: Record<number, string>; titles: Record<number, string> }> {
    const cached = cacheRef.__kaitanGameIcons;
    const age = cached ? Date.now() - cached.at : Infinity;
    const complete = cached && KAITAN_GAMES.every((g) => cached.icons[g.universeId] && cached.covers?.[g.universeId]);

    if (cached && age < (complete ? ICON_TTL_MS : RETRY_MS)) {
        return cached;
    }

    const ids = KAITAN_GAMES.map((g) => g.universeId).join(",");
    const icons: Record<number, string> = { ...(cached?.icons ?? {}) };
    const covers: Record<number, string> = { ...(cached?.covers ?? {}) };
    const titles: Record<number, string> = { ...(cached?.titles ?? {}) };

    const [iconRes, gameRes, coverRes] = await Promise.allSettled([
        fetch(
            `https://thumbnails.roblox.com/v1/games/icons?universeIds=${ids}&returnPolicy=PlaceHolder&size=256x256&format=Png&isCircular=false`,
            { cache: "no-store", signal: AbortSignal.timeout(5000) },
        ).then((res) => (res.ok ? res.json() : null)),
        fetch(`https://games.roblox.com/v1/games?universeIds=${ids}`, {
            cache: "no-store",
            signal: AbortSignal.timeout(5000),
        }).then((res) => (res.ok ? res.json() : null)),
        fetch(
            `https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds=${ids}&countPerUniverse=1&size=768x432&format=Png&defaults=true`,
            { cache: "no-store", signal: AbortSignal.timeout(5000) },
        ).then((res) => (res.ok ? res.json() : null)),
    ]);

    if (iconRes.status === "fulfilled") {
        for (const entry of iconRes.value?.data ?? []) {
            if (entry?.state === "Completed" && typeof entry.imageUrl === "string") {
                icons[Number(entry.targetId)] = entry.imageUrl;
            }
        }
    }

    if (gameRes.status === "fulfilled") {
        for (const entry of gameRes.value?.data ?? []) {
            if (typeof entry?.name === "string") titles[Number(entry.id)] = entry.name;
        }
    }

    if (coverRes.status === "fulfilled") {
        for (const entry of coverRes.value?.data ?? []) {
            const imageUrl = entry?.thumbnails?.[0]?.imageUrl;
            if (typeof imageUrl === "string") covers[Number(entry.universeId)] = imageUrl;
        }
    }

    const next = { at: Date.now(), icons, covers, titles };
    cacheRef.__kaitanGameIcons = next;
    return next;
}
