import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { getProductReviews } from "@/lib/shop";

export async function GET(req: Request, { params }: { params: Promise<{ slug: string }> }) {
    const { slug } = await params;

    try {
        const product = await prisma.product.findUnique({
            where: { slug },
            select: { name: true },
        });

        if (!product) {
            return NextResponse.json({ error: "Product not found" }, { status: 404 });
        }

        return NextResponse.json(await getProductReviews(product.name), {
            headers: { "Cache-Control": "public, s-maxage=60, stale-while-revalidate=300" },
        });
    } catch (error) {
        console.error("Error fetching product reviews:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
