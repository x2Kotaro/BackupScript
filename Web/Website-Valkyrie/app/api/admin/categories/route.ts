import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";

export async function GET() {
    try {
        const categories = await prisma.productCategory.findMany({
            orderBy: { sortOrder: "asc" },
            // plans are not products of their own here
            include: { _count: { select: { products: { where: { parentId: null } } } } },
        });
        return NextResponse.json(categories);
    } catch (error) {
        console.error("Error fetching categories:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "categories");
    if (denied) return denied;

    try {
        const body = await req.json();
        const { name, description, image, status } = body;

        if (!name) {
            return NextResponse.json({ error: "Name is required" }, { status: 400 });
        }

        const slug = name
            .toLowerCase()
            .replace(/[^a-z0-9\u0E00-\u0E7Fก-๙]+/g, "-")
            .replace(/(^-|-$)/g, "");

        const category = await prisma.productCategory.create({
            data: {
                name,
                slug: slug || `cat-${Date.now()}`,
                description: description || null,
                image: image || null,
                status: status || "visible",
            },
        });

        return NextResponse.json(category, { status: 201 });
    } catch (error: any) {
        if (error?.code === "P2002") {
            return NextResponse.json({ error: "Category name already exists" }, { status: 409 });
        }
        console.error("Error creating category:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
