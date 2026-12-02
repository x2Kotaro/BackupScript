/**
 * Which `/api/raw/<slug>` scripts anyone may fetch, and which licence the rest need.
 *
 * A paid script is tied to the bot map name the whitelist grants (`maps.map_name`
 * / `whitelist_permissions.map_name`), never to a shop product slug: one script
 * is sold as several products ("anime-zero-ถาวร", "anime-zero-7วัน"), and the
 * script slug is often neither of them. The map name is what
 * /api/whitelist/check actually authorises, so it is what a ticket names.
 *
 * Mirrors the `Products` table in ProjectValkyrieHub/whitelist_check.lua: the
 * map name here is that table's `map` .. " " .. `variant` (no variant = `map`).
 * Adding a map means a line in both.
 *
 * A slug in neither list is refused once tickets are enforced. That is on
 * purpose: a new script nobody listed fails loudly the first time it is run,
 * instead of being served to anyone for as long as nobody notices.
 */

/** Run before any key is checked (the loader) or carry nothing worth selling (UI libraries). */
export const OPEN_SCRIPTS = new Set([
    "loading",
    "ui-lib",
    "mobile-toggle",
    "milenium-lib",
    "hirimi-lib",
    // Anime Adventures beta (unguessable link): open to testers until AA gets a licence map
    "5ce349b92cd2bdef19f1e3594eccca3b6824bf5faa945c4619595f97b7690124",
])

/** script slug -> the map name whose licence unlocks it */
export const SCRIPT_MAPS: Record<string, string> = {
    "haze-seas": "Haze Seas",
    "grow-a-chicken-fighter": "Grow a Chicken Fighter",
    "grow-a-chicken-fighter-kaitan": "Grow a Chicken Fighter Kaitan",
    "steal-an-egg": "Steal An Egg",
    "slayer2": "Slayer2",
    "ltf-lua": "Loot To Forge",
    "anime-zero": "Anime Zero",
    "anime-zero-test": "Anime Zero", // TEMP test slug (same licence) -- remove after dump testing
    "anime-zero-kaitan": "Anime Zero Kaitan",
    "aa": "Anime Adventures",
    "cameraman-tower-defense": "Cameraman Tower Defense",
    "kinglegacy": "King Legacy",
    "anime-champions-x": "Anime Champions X",
}

export type ScriptAccess =
    | { kind: "open" }
    | { kind: "licensed"; map: string }
    | { kind: "unlisted" }

export function scriptAccess(slug: string): ScriptAccess {
    if (OPEN_SCRIPTS.has(slug)) return { kind: "open" }
    const map = SCRIPT_MAPS[slug]
    return map ? { kind: "licensed", map } : { kind: "unlisted" }
}

