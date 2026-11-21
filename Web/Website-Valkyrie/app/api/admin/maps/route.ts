import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";

// The bot's `maps` table — the single source of truth for valid Map Names.
// The product editor reads this so Map Name is a dropdown, not free text: a typo
// there is silent and expensive (keys generate fine, then unlock nothing).
export async function GET() {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "products");
    if (denied) return denied;

    try {
        const maps = await prisma.maps.findMany({
            orderBy: { map_name: "asc" },
            select: { id: true, map_name: true, place_id: true, premier_included: true },
        });
        return NextResponse.json(
            maps.map((m) => ({
                id: m.id,
                mapName: m.map_name,
                placeId: m.place_id != null ? m.place_id.toString() : null,
                premierIncluded: m.premier_included ?? true,
            }))
        );
    } catch (error: any) {
        if (/doesn't exist|does not exist|Unknown table/i.test(error?.message || "")) {
            return NextResponse.json({ error: "ยังไม่มีตาราง maps — เปิดบอท Discord ให้สร้างตารางก่อน" }, { status: 503 });
        }
        console.error("Error fetching maps:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
