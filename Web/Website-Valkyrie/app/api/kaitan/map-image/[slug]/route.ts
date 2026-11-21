import { NextResponse } from "next/server";
import { AA_MAP_ASSETS } from "@/lib/aa-map-images";

export const dynamic = "force-dynamic";

// Largest first; the thumbnails API answers 400 for a size it doesn't offer.
const SIZES = ["700x700", "512x512", "420x420"];
const HIT_MS = 12 * 60 * 60_000;
const MISS_MS = 60_000;

type Entry = { url: string | null; at: number };
const cache: Map<string, Entry> =
    ((globalThis as any).__aaMapImages ??= new Map<string, Entry>());

async function thumbnailUrl(assetId: string): Promise<string | null> {
    for (const size of SIZES) {
        try {
            const res = await fetch(
                `https://thumbnails.roblox.com/v1/assets?assetIds=${assetId}&returnPolicy=PlaceHolder&size=${size}&format=Png&isCircular=false`,
                { cache: "no-store", signal: AbortSignal.timeout(5000) },
            );
            if (!res.ok) continue;
            const entry = (await res.json())?.data?.[0];
            if (entry?.state === "Completed" && typeof entry.imageUrl === "string" && entry.imageUrl.startsWith("https://")) {
                return entry.imageUrl;
            }
        } catch {
            // try the next size; a timeout is cached as a miss below
        }
    }
    return null;
}

/**
 * GET /api/kaitan/map-image/[slug] — a map picture the site has no local file
 * for, redirected to Roblox's CDN render of the hub's own map image. Only the
 * maps in lib/aa-map-images.ts resolve, so this never fetches an arbitrary asset.
 */
export async function GET(_req: Request, { params }: { params: Promise<{ slug: string }> }) {
    const { slug } = await params;
    const assetId = Object.hasOwn(AA_MAP_ASSETS, slug) ? AA_MAP_ASSETS[slug] : null;
    if (!assetId) return new NextResponse(null, { status: 404 });

    let entry = cache.get(slug);
    if (!entry || Date.now() - entry.at > (entry.url ? HIT_MS : MISS_MS)) {
        entry = { url: await thumbnailUrl(assetId), at: Date.now() };
        cache.set(slug, entry);
    }

    if (!entry.url) return new NextResponse(null, { status: 404, headers: { "Cache-Control": "no-store" } });

    return NextResponse.redirect(entry.url, {
        status: 302,
        headers: { "Cache-Control": "public, max-age=3600" },
    });
}
