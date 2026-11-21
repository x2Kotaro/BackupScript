import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { NextResponse } from "next/server";
import { lookupRobloxGame } from "@/lib/discord-update";

/** GET ?placeId=123 -> { placeId, universeId, name, imageUrl } from Roblox. */
export async function GET(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    const placeId = new URL(req.url).searchParams.get("placeId") ?? "";
    if (!/^\d{1,20}$/.test(placeId)) {
        return NextResponse.json({ error: "Invalid Place ID" }, { status: 400 });
    }
    try {
        const game = await lookupRobloxGame(placeId);
        if (!game) return NextResponse.json({ error: "Game not found" }, { status: 404 });
        return NextResponse.json(game);
    } catch (error) {
        console.error("Roblox lookup error:", error);
        return NextResponse.json({ error: "Roblox did not answer" }, { status: 502 });
    }
}
