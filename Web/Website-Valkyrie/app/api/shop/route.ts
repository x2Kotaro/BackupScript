import { NextResponse } from "next/server";
import { getShopCategories } from "@/lib/shop";

/**
 * Category list for the shop index.
 *
 * The pages read `lib/shop` directly now; this route stays for any external
 * caller. It no longer embeds every category's products — that dragged every
 * product's LongText image into a response that only needed category covers.
 */
export async function GET() {
    try {
        const categories = await getShopCategories();
        return NextResponse.json(categories, {
            headers: { "Cache-Control": "public, s-maxage=60, stale-while-revalidate=300" },
        });
    } catch (error) {
        console.error("Error fetching shop data:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
