import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { isOnline } from "@/lib/kaitan";
import { listRuns } from "@/lib/kaitan-store";
import { KAITAN_GAMES, gameIcons, gameOfRun } from "@/lib/kaitan-games";
import { SETTINGS_GAMES } from "@/lib/kaitan-settings";

export const dynamic = "force-dynamic";

/**
 * GET /api/kaitan/games — the games a Kaitan script exists for, with their
 * Roblox icon and how many of this user's Kaitan runs are on each.
 */
export async function GET() {
    const session = await getServerSession(authOptions);
    const owner = (session?.user as any)?.discordId as string | undefined;

    if (!owner) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const runs = listRuns(owner).filter((run) => run.mode === "kaitan");
    const { icons, covers, titles } = await gameIcons();

    const games = KAITAN_GAMES.map((game) => {
        const mine = runs.filter((run) => gameOfRun(run) === game.key);

        return {
            key: game.key,
            name: game.name,
            title: titles[game.universeId] ?? null,
            icon: icons[game.universeId] ?? null,
            cover: covers[game.universeId] ?? icons[game.universeId] ?? null,
            placeId: String(game.placeId),
            settings: SETTINGS_GAMES.includes(game.key as any),
            total: mine.length,
            online: mine.filter((run) => isOnline(run.lastSeenAt)).length,
            done: mine.filter((run) => run.done).length,
        };
    });

    return NextResponse.json({ games });
}
