import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";

export async function PUT(req: Request, { params }: { params: Promise<{ id: string }> }) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "categories");
    if (denied) return denied;

    try {
        const { id } = await params;
        const body = await req.json();
        const { name, description, image, status } = body;

        const category = await prisma.productCategory.update({
            where: { id },
            data: {
                ...(name && { name }),
                ...(name && {
                    slug: name
                        .toLowerCase()
                        .replace(/[^a-z0-9\u0E00-\u0E7Fก-๙]+/g, "-")
                        .replace(/(^-|-$)/g, "") || `cat-${Date.now()}`
                }),
                ...(description !== undefined && { description }),
                ...(image !== undefined && { image }),
                ...(status && { status }),
            },
        });

        return NextResponse.json(category);
    } catch (error) {
        console.error("Error updating category:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function DELETE(req: Request, { params }: { params: Promise<{ id: string }> }) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "categories");
    if (denied) return denied;

    try {
        const { id } = await params;

        const productCount = await prisma.product.count({ where: { categoryId: id } });
        if (productCount > 0) {
            return NextResponse.json({ error: "Cannot delete category with products. Remove products first." }, { status: 400 });
        }

        await prisma.productCategory.delete({ where: { id } });
        return NextResponse.json({ success: true });
    } catch (error) {
        console.error("Error deleting category:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
