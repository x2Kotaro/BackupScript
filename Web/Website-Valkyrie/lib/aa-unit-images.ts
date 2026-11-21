const FILES = "/games/anime-adventures"
const ID_IMAGES = new Set(["hoshino", "hoshino_2", "hoshino_evolved", "hoshino_2_evolved", "starlia", "starlia_evolved", "todoroki", "todoroki_2"])

/** IDs distinguish units with the same display name; older Hub reports keep the name fallback. */
export function aaUnitImage(name: string, id?: string): string {
    if (id && ID_IMAGES.has(id)) return `${FILES}/unit-id-${id}.webp`
    const slug = name === "???" ? "unknown" : name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "")
    return slug ? `${FILES}/unit-${slug}.webp` : ""
}
