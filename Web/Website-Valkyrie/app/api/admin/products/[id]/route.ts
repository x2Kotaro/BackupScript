import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { normalizeDurationDays, normalizeLicenseType, parsePlans, type PlanInput } from "@/lib/license";
import { PlanError, syncProductPlans } from "@/lib/product-plans";
import { NextResponse } from "next/server";

export async function PUT(req: Request, { params }: { params: Promise<{ id: string }> }) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "products");
    if (denied) return denied;

    try {
        const { id } = await params;
        const body = await req.json();
        const {
            name,
            description,
            image,
            price,
            originalPrice,
            stock,
            status,
            duration,
            features,
            terms,
            categoryId,
            isVisible,
            mapName,
            variant,
            licenseType,
            durationDays,
            plans,
        } = body;

        const updateData: any = {};
        if (name !== undefined) {
            updateData.name = name;
            updateData.slug = name
                .toLowerCase()
                .replace(/[^a-z0-9\u0E00-\u0E7Fก-๙]+/g, "-")
                .replace(/(^-|-$)/g, "") || `prod-${Date.now()}`;
        }
        if (description !== undefined) updateData.description = description;
        if (image !== undefined) updateData.image = image;
        if (price !== undefined) updateData.price = parseFloat(price);
        if (originalPrice !== undefined) updateData.originalPrice = originalPrice ? parseFloat(originalPrice) : null;
        // stock update removed per user request - managed by restock system only
        if (status !== undefined) updateData.status = status;
        if (duration !== undefined) updateData.duration = duration || null;
        if (features !== undefined) updateData.features = features ? JSON.stringify(features) : null;
        if (terms !== undefined) updateData.terms = terms || null;
        if (categoryId !== undefined) updateData.categoryId = categoryId;
        if (isVisible !== undefined) updateData.isVisible = isVisible;
        if (mapName !== undefined) updateData.mapName = mapName || null;
        if (variant !== undefined) updateData.variant = variant || null;
        if (licenseType !== undefined) updateData.licenseType = normalizeLicenseType(licenseType);
        if (durationDays !== undefined) updateData.durationDays = normalizeDurationDays(durationDays);

        let planRows: PlanInput[] | undefined;
        if (plans !== undefined) {
            const current = duration ?? (await prisma.product.findUnique({ where: { id }, select: { duration: true } }))?.duration;
            const parsed = parsePlans(plans, current);
            if (typeof parsed === "string") return NextResponse.json({ error: parsed }, { status: 400 });
            planRows = parsed;
        }

        const product = await prisma.$transaction(async (tx) => {
            const updated = await tx.product.update({
                where: { id },
                data: updateData,
                include: { category: { select: { id: true, name: true } } },
            });
            if (planRows) await syncProductPlans(tx, updated, planRows);
            return updated;
        }, { timeout: 20_000 });

        return NextResponse.json({
            ...product,
            placeId: product.placeId != null ? product.placeId.toString() : null,
            features: product.features ? JSON.parse(product.features) : [],
        });
    } catch (error) {
        if (error instanceof PlanError) {
            return NextResponse.json({ error: error.message }, { status: 400 });
        }
        console.error("Error updating product:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function DELETE(req: Request, { params }: { params: Promise<{ id: string }> }) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "products");
    if (denied) return denied;

    try {
        const { id } = await params;
        await prisma.product.delete({ where: { id } });
        return NextResponse.json({ success: true });
    } catch (error) {
        console.error("Error deleting product:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
