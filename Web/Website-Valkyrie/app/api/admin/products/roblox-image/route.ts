import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { NextResponse } from "next/server";
import { isAllowedImageType, MAX_IMAGE_BYTES, uploadImage } from "@/lib/storage";
import { matchesImageSignature } from "@/lib/security/image-signature";
import { downloadRobloxImage, findRobloxGameImage, parsePlaceId, type RobloxImageKind } from "@/lib/roblox-game-image";

/**
 * POST { place: "<Place ID or roblox.com game link>", kind: "icon" | "cover" }
 * -> { url, name, placeId }
 *
 * Pulls the game's picture from Roblox and stores a copy the same way an
 * uploaded product image is stored, so the product page never depends on Roblox.
 */
export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "products");
    if (denied) return denied;

    let body: { place?: unknown; kind?: unknown };
    try {
        body = await req.json();
    } catch {
        return NextResponse.json({ error: "Invalid request" }, { status: 400 });
    }

    const placeId = parsePlaceId(typeof body.place === "string" ? body.place : "");
    if (!placeId) {
        return NextResponse.json({ error: "ใส่ลิงก์เกม Roblox หรือ Place ID (ตัวเลข)" }, { status: 400 });
    }
    const kind: RobloxImageKind = body.kind === "cover" ? "cover" : "icon";

    try {
        const game = await findRobloxGameImage(placeId, kind);
        if (!game) return NextResponse.json({ error: "ไม่เจอเกมนี้ใน Roblox" }, { status: 404 });

        const image = await downloadRobloxImage(game.imageUrl);
        if (!image || image.body.byteLength > MAX_IMAGE_BYTES || !isAllowedImageType(image.type) || !matchesImageSignature(image.body, image.type)) {
            return NextResponse.json({ error: "Roblox ส่งรูปมาไม่ถูกต้อง ลองใหม่อีกครั้ง" }, { status: 502 });
        }

        const url = await uploadImage(image.body, image.type, "products");
        return NextResponse.json({ url, name: game.name, placeId: game.placeId });
    } catch (error) {
        console.error("Roblox image error:", error);
        return NextResponse.json({ error: "Roblox ไม่ตอบ ลองใหม่อีกครั้ง" }, { status: 502 });
    }
}
