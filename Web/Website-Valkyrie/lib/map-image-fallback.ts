import type React from "react";

/**
 * <img onError> for an Anime Adventures map picture: the local
 * /games/anime-adventures/map-<slug>.webp first, then the hub's own map image
 * from Roblox (/api/kaitan/map-image/<slug>), then `last` (or hidden).
 */
export function mapImageFallback(slug: string, last?: string) {
    return (event: React.SyntheticEvent<HTMLImageElement>) => {
        const image = event.currentTarget;
        const remote = `/api/kaitan/map-image/${encodeURIComponent(slug)}`;
        const tried = image.dataset.tried ?? "";
        if (slug && !tried.includes("remote")) {
            image.dataset.tried = tried + " remote";
            image.src = remote;
        } else if (last && !tried.includes("last")) {
            image.dataset.tried = tried + " last";
            image.src = last;
        } else {
            image.style.display = "none";
        }
    };
}
