import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { normalizeDurationDays, normalizeLicenseType, parsePlans, type PlanInput } from "@/lib/license";
import { PlanError, syncProductPlans } from "@/lib/product-plans";
import { NextResponse } from "next/server";

export async function GET() {
    try {
        const products = await prisma.product.findMany({
            orderBy: { sortOrder: "asc" },
            include: { category: { select: { id: true, name: true } } },
        });
        const mapped = products.map((p) => ({
            ...p,
            placeId: p.placeId != null ? p.placeId.toString() : null, // BigInt is not JSON-serializable
            features: p.features ? JSON.parse(p.features) : [],
        }));
        return NextResponse.json(mapped);
    } catch (error) {
        console.error("Error fetching products:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "products");
    if (denied) return denied;

    try {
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

        if (!name || price === undefined || !categoryId) {
            return NextResponse.json({ error: "Name, price, and categoryId are required" }, { status: 400 });
        }

        let planRows: PlanInput[] = [];
        if (plans !== undefined) {
            const parsed = parsePlans(plans, duration);
            if (typeof parsed === "string") return NextResponse.json({ error: parsed }, { status: 400 });
            planRows = parsed;
        }

        const slug = name
            .toLowerCase()
            .replace(/[^a-z0-9\u0E00-\u0E7Fก-๙]+/g, "-")
            .replace(/(^-|-$)/g, "");

        const product = await prisma.$transaction(async (tx) => {
            const created = await tx.product.create({
                data: {
                    name,
                    slug: slug || `prod-${Date.now()}`,
                    description: description || null,
                    image: image || null,
                    price: parseFloat(price),
                    originalPrice: originalPrice ? parseFloat(originalPrice) : null,
                    stock: 0, // Stock managed by restock system only
                    status: status || "active",
                    duration: duration || null,
                    features: features ? JSON.stringify(features) : null,
                    terms: terms || null,
                    categoryId,
                    isVisible: isVisible !== false,
                    mapName: mapName || null,
                    variant: variant || null,
                    licenseType: normalizeLicenseType(licenseType),
                    durationDays: normalizeDurationDays(durationDays),
                },
                include: { category: { select: { id: true, name: true } } },
            });
            await syncProductPlans(tx, created, planRows);
            return created;
        }, { timeout: 20_000 });

        return NextResponse.json(
            {
                ...product,
                placeId: product.placeId != null ? product.placeId.toString() : null,
                features: product.features ? JSON.parse(product.features) : [],
            },
            { status: 201 }
        );
    } catch (error: any) {
        if (error instanceof PlanError) {
            return NextResponse.json({ error: error.message }, { status: 400 });
        }
        if (error?.code === "P2002") {
            return NextResponse.json({ error: "Product slug already exists" }, { status: 409 });
        }
        console.error("Error creating product:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
