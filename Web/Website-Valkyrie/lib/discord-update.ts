/**
 * Script update announcements (admin dashboard > Discord Control > Script Updates).
 *
 * Same hand-off as the status board (lib/discord-status.ts): the website saves the
 * draft in the `Setting` table and leaves a request; the bot (ProjectV/update_post.py)
 * posts it as one Components V2 card within ~3 seconds.
 *   discord_update          website -> bot   UpdateConfig
 *   discord_update_request  website -> bot   { id, at }
 *   discord_update_result   bot -> website   { id, ok, error?, url?, at }
 * The channel list comes from the status board's `discord_status_guild` row.
 */

export const UPDATE_KEYS = {
    config: "discord_update",
    request: "discord_update_request",
    result: "discord_update_result",
} as const;

export interface UpdateSection {
    title: string;
    items: string[];
}

export interface UpdateConfig {
    guildId: string;
    channelId: string;
    mention: string;
    placeId: string;
    gameName: string;
    imageUrl: string;
    title: string;
    subtitle: string;
    changelogTitle: string;
    version: string;
    reportChannelId: string;
    reportText: string;
    sections: UpdateSection[];
}

export const DEFAULT_UPDATE_CONFIG: UpdateConfig = {
    guildId: "",
    channelId: "",
    mention: "",
    placeId: "",
    gameName: "",
    imageUrl: "",
    title: "",
    subtitle: "Execute the script again to get the latest update",
    changelogTitle: "Changelog",
    version: "",
    reportChannelId: "",
    reportText: "If you encounter any issues, please report them in {channel}",
    sections: [
        { title: "Added Features", items: [] },
        { title: "Bug Fixes", items: [] },
    ],
};

const INVISIBLE = /[​-‏⁠-⁤﻿­]/g;
const str = (value: unknown, max: number) =>
    (typeof value === "string" ? value.replace(INVISIBLE, "") : "").slice(0, max);
const digits = (value: unknown, max = 32) => str(value, max).replace(/\D/g, "");

export function cleanSections(input: unknown): UpdateSection[] {
    return (Array.isArray(input) ? input : []).slice(0, 10).map((section: any) => ({
        title: str(section?.title, 100),
        items: (Array.isArray(section?.items) ? section.items : [])
            .slice(0, 40)
            .map((item: unknown) => str(item, 200))
            .filter((item: string) => item.trim() !== ""),
    }));
}

/** Untrusted JSON -> a draft the bot can post (it clips the text at Discord's 4000). */
export function cleanUpdateConfig(input: any): UpdateConfig {
    const base = DEFAULT_UPDATE_CONFIG;
    if (!input || typeof input !== "object") return structuredClone(base);
    const image = str(input.imageUrl, 500);
    return {
        guildId: digits(input.guildId),
        channelId: digits(input.channelId),
        mention: str(input.mention, 500),
        placeId: digits(input.placeId, 20),
        gameName: str(input.gameName, 100),
        imageUrl: image.startsWith("https://") ? image : "",
        title: str(input.title, 200),
        subtitle: str(input.subtitle, 300),
        changelogTitle: str(input.changelogTitle, 100),
        version: str(input.version, 40),
        reportChannelId: digits(input.reportChannelId),
        reportText: str(input.reportText, 300),
        sections: cleanSections(input.sections),
    };
}

export interface RobloxGame {
    placeId: string;
    universeId: string;
    /** Display name without emoji and [update tags] */
    name: string;
    rawName: string;
    imageUrl: string | null;
}

/** "Anime Zero [Void Arbiter]  🌌💫" -> "Anime Zero" (empty result keeps the original). */
export function cleanGameName(name: string) {
    const cleaned = name
        .replace(/\[[^\]]*\]|【[^】]*】/g, " ")
        .replace(/[\p{Extended_Pictographic}\u{1F1E6}-\u{1F1FF}\u200d\ufe0f]/gu, " ")
        .replace(/\s+/g, " ")
        .replace(/^[\s|:\-–—]+|[\s|:\-–—]+$/g, "")
        .trim();
    return cleaned || name.trim();
}

/** Place ID -> game name + its first 768x432 thumbnail (Roblox public APIs, no key). */
export async function lookupRobloxGame(placeId: string): Promise<RobloxGame | null> {
    const id = placeId.replace(/\D/g, "");
    if (!id) return null;
    const get = async (url: string) => {
        const res = await fetch(url, { signal: AbortSignal.timeout(8000), cache: "no-store" });
        if (!res.ok) throw new Error(`${res.status} ${url}`);
        return res.json();
    };
    const universe = await get(`https://apis.roblox.com/universes/v1/places/${id}/universe`);
    const universeId = universe?.universeId ? String(universe.universeId) : "";
    if (!universeId) return null;
    const [games, thumbs] = await Promise.all([
        get(`https://games.roblox.com/v1/games?universeIds=${universeId}`),
        get(`https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds=${universeId}&countPerUniverse=1&size=768x432&format=Png&defaults=true`),
    ]);
    const rawName: string = games?.data?.[0]?.name ?? "";
    const imageUrl = thumbs?.data?.[0]?.thumbnails?.[0]?.imageUrl ?? null;
    return { placeId: id, universeId, name: cleanGameName(rawName), rawName, imageUrl };
}

/** The JSON file format of an update (upload on the page, or have any AI write it). */
export const UPDATE_JSON_EXAMPLE = {
    game: "Project Slayers 2",
    placeId: "5956785391",
    title: "Project Slayers 2 - Updated",
    subtitle: "Execute the script again to get the latest update",
    version: "v0.0.1.3",
    sections: [
        {
            title: "Added Features",
            items: [
                "Auto Fish (Skip Minigame)",
                "Auto Ginzo's Quest",
                "Auto Sell Items",
                "Teleport Nightfall Locations",
            ],
        },
        {
            title: "Bug Fixes",
            items: ["Fixed Auto Final Selection", "Fixed Auto Water Breathing"],
        },
    ],
};

/** Instructions to paste into any AI together with the notes, so it answers in the file format. */
export const UPDATE_JSON_PROMPT = `Write a Roblox script update changelog from my notes below.
Reply with JSON only, in exactly this format (keep the keys, replace the values):

${JSON.stringify(UPDATE_JSON_EXAMPLE, null, 2)}

Rules: short Title Case items, no emoji, no trailing periods, only include sections that have items,
do not invent features. "placeId" is the Roblox place ID (leave "" if unknown).

My notes:
`;

/**
 * Uploaded / pasted JSON -> the draft fields it sets. Lenient: "sections" may be a list
 * or a {"Added Features": [...]} map, "game" or "gameName", numbers for placeId.
 * Throws with a readable message when nothing usable is in it.
 */
export function updateFromJson(input: unknown): Partial<UpdateConfig> {
    if (!input || typeof input !== "object" || Array.isArray(input)) {
        throw new Error("The file must be a JSON object { ... }");
    }
    const json = input as Record<string, any>;
    const patch: Partial<UpdateConfig> = {};
    const text = (key: string, max: number) => (typeof json[key] === "string" ? str(json[key], max) : undefined);

    const game = text("game", 100) ?? text("gameName", 100);
    if (game !== undefined) patch.gameName = game;
    if (json.placeId !== undefined && json.placeId !== null) {
        const placeId = digits(String(json.placeId), 20);
        if (placeId) patch.placeId = placeId;
    }
    const fields: [keyof UpdateConfig, string, number][] = [
        ["title", "title", 200],
        ["subtitle", "subtitle", 300],
        ["version", "version", 40],
        ["changelogTitle", "changelogTitle", 100],
        ["reportText", "reportText", 300],
    ];
    for (const [field, key, max] of fields) {
        const value = text(key, max);
        if (value !== undefined) (patch as any)[field] = value;
    }
    const image = text("imageUrl", 500);
    if (image && image.startsWith("https://")) patch.imageUrl = image;

    let sections = json.sections ?? json.changelog;
    if (sections && typeof sections === "object" && !Array.isArray(sections)) {
        sections = Object.entries(sections).map(([title, items]) => ({ title, items }));
    }
    if (sections !== undefined) patch.sections = cleanSections(sections);

    if (Object.keys(patch).length === 0) {
        throw new Error("No update fields found (title, version, sections ...)");
    }
    return patch;
}

/** The draft's content as the same JSON file format (for saving or reusing). */
export function updateToJson(config: UpdateConfig) {
    return {
        game: config.gameName,
        placeId: config.placeId,
        title: config.title,
        subtitle: config.subtitle,
        version: config.version,
        sections: config.sections
            .map((s) => ({ title: s.title, items: s.items.filter((i) => i.trim()) }))
            .filter((s) => s.items.length > 0),
    };
}
