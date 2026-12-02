/**
 * A Roblox game's own pictures, looked up from a Place ID or a roblox.com game
 * link: the square icon (what the Kaitan picker shows) or the landscape cover.
 * The bytes are fetched here so the product keeps its own copy, instead of
 * pointing at a Roblox CDN URL that changes whenever the game swaps its icon.
 */

export type RobloxImageKind = "icon" | "cover";

/** "https://www.roblox.com/games/123/Name", "roblox.com/games/start?placeId=123" or "123" -> "123". */
export function parsePlaceId(input: string): string | null {
    const text = input.trim();
    const fromLink = text.match(/roblox\.com\/(?:[a-z]{2}\/)?games\/(\d{1,20})/i) ?? text.match(/[?&]placeId=(\d{1,20})/i);
    if (fromLink) return fromLink[1];
    return /^\d{1,20}$/.test(text) ? text : null;
}

async function getJson(url: string) {
    const res = await fetch(url, { signal: AbortSignal.timeout(8000), cache: "no-store" });
    if (!res.ok) throw new Error(`${res.status} ${url}`);
    return res.json();
}

/** Only Roblox's image CDN is ever downloaded from. */
function isRobloxCdn(url: string): boolean {
    try {
        const { protocol, hostname } = new URL(url);
        return protocol === "https:" && (hostname === "rbxcdn.com" || hostname.endsWith(".rbxcdn.com"));
    } catch {
        return false;
    }
}

export interface RobloxGameImage {
    placeId: string;
    universeId: string;
    name: string;
    imageUrl: string;
}

export async function findRobloxGameImage(placeId: string, kind: RobloxImageKind): Promise<RobloxGameImage | null> {
    const universe = await getJson(`https://apis.roblox.com/universes/v1/places/${placeId}/universe`);
    const universeId = universe?.universeId ? String(universe.universeId) : "";
    if (!universeId) return null;

    const [games, thumbs] = await Promise.all([
        getJson(`https://games.roblox.com/v1/games?universeIds=${universeId}`),
        kind === "icon"
            ? getJson(`https://thumbnails.roblox.com/v1/games/icons?universeIds=${universeId}&returnPolicy=PlaceHolder&size=512x512&format=Png&isCircular=false`)
            : getJson(`https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds=${universeId}&countPerUniverse=1&size=768x432&format=Png&defaults=true`),
    ]);

    const imageUrl: unknown = kind === "icon" ? thumbs?.data?.[0]?.imageUrl : thumbs?.data?.[0]?.thumbnails?.[0]?.imageUrl;
    if (typeof imageUrl !== "string" || !isRobloxCdn(imageUrl)) return null;

    return { placeId, universeId, name: String(games?.data?.[0]?.name ?? ""), imageUrl };
}

/** The picture's bytes and type, or null if Roblox sent something that is not a PNG/JPEG/WEBP image. */
export async function downloadRobloxImage(url: string): Promise<{ body: Buffer; type: string } | null> {
    if (!isRobloxCdn(url)) return null;
    const res = await fetch(url, { signal: AbortSignal.timeout(10000), cache: "no-store", redirect: "error" });
    if (!res.ok) return null;
    const type = (res.headers.get("content-type") ?? "").split(";")[0].trim().toLowerCase();
    if (!["image/png", "image/jpeg", "image/webp"].includes(type)) return null;
    return { body: Buffer.from(await res.arrayBuffer()), type };
}
