import { NextResponse } from "next/server";
import { getCategoryBySlug } from "@/lib/shop";

export async function GET(req: Request, { params }: { params: Promise<{ slug: string }> }) {
    try {
        const { slug } = await params;
        const category = await getCategoryBySlug(slug);

        if (!category) {
            return NextResponse.json({ error: "Category not found" }, { status: 404 });
        }

        return NextResponse.json(category, {
            headers: { "Cache-Control": "public, s-maxage=60, stale-while-revalidate=300" },
        });
    } catch (error) {
        console.error("Error fetching category:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
