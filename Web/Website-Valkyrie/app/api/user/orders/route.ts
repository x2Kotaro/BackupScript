import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { id, inputErrorMessage, isRecord, readJson, str } from "@/lib/security/input";

export async function GET(req: Request) {
    const session = await getServerSession(authOptions);

    if (!session || !session.user || !(session.user as any).discordId) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const discordId = (session.user as any).discordId;

    // ?type=topup -> the top-up history tab on /orders. Only the light columns:
    // a top-up row has no key, note or review images.
    if (new URL(req.url).searchParams.get("type") === "topup") {
        const user = await prisma.user.findUnique({ where: { discordId }, select: { id: true } });
        if (!user) return NextResponse.json([]);
        const topups = await prisma.transaction.findMany({
            where: { userId: user.id, type: "topup" },
            orderBy: { createdAt: "desc" },
            take: 50,
            select: { id: true, amount: true, detail: true, status: true, createdAt: true },
        });
        return NextResponse.json(topups);
    }

    try {
        const db = prisma as any;
        let orders;

        try {
            if (!db.transaction) throw new Error("Model missing");
            const user = await db.user.findUnique({
                where: { discordId },
                include: {
                    transactions: {
                        where: { type: "purchase" },
                        orderBy: { createdAt: "desc" },
                        take: 50,
                    },
                },
            });
            orders = user?.transactions || [];

            // Check if fields are missing (Prisma Client out of sync)
            if (orders.length > 0 && orders[0].purchasedKey === undefined && orders[0].purchasedkey === undefined) {
                console.log("User Orders API: purchasedKey field missing from Prisma results, trying fallback");
                throw new Error("Fields missing");
            }
        } catch (err) {
            console.log("User Orders API: Falling back to Raw SQL");
            const user = await prisma.user.findUnique({ where: { discordId } });
            if (!user) return NextResponse.json([], { status: 404 });

            // Tagged template: user.id is sent as a bound parameter, never spliced into the SQL.
            orders = await prisma.$queryRaw`
                SELECT * FROM Transaction WHERE userId = ${user.id} AND type = 'purchase' ORDER BY createdAt DESC LIMIT 50
            `;

            // Normalize fields in fallback
            orders = (orders as any[]).map(o => ({
                ...o,
                purchasedKey: o.purchasedKey || o.purchasedkey || o.PURCHASEDKEY || o.key || o.Key,
                purchasedNote: o.purchasedNote || o.purchasednote || o.PURCHASEDNOTE || o.note || o.Note,
            }));
        }

        // Final normalization for consistency
        const normalizedOrders = (orders as any[]).map(o => ({
            ...o,
            purchasedKey: o.purchasedKey || o.purchasedkey || o.PURCHASEDKEY || o.key || o.Key || null,
            purchasedNote: o.purchasedNote || o.purchasednote || o.PURCHASEDNOTE || o.note || o.Note || null,
            purchasedReview: o.purchasedReview || o.purchasedreview || null,
            purchasedRating: o.purchasedRating || o.purchasedrating || null,
            purchasedReviewImages: o.purchasedReviewImages || o.purchasedreviewimages || null,
        }));

        return NextResponse.json(normalizedOrders);
    } catch (error) {
        console.error("Error fetching orders:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
export async function PATCH(req: Request) {
    const session = await getServerSession(authOptions);

    if (!session || !session.user || !(session.user as any).discordId) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const body = await readJson(req, { maxBytes: 8_000 });
        if (!isRecord(body)) {
            return NextResponse.json({ error: "Invalid request body" }, { status: 400 });
        }

        // Both must be plain strings: an object here would reach Prisma as a
        // filter (e.g. {"not": ""}) instead of a value.
        let orderId: string;
        let note: string;
        try {
            orderId = id(body.orderId, "orderId");
            note = str(body.note ?? "", "note", { max: 1000 });
        } catch (error) {
            const message = inputErrorMessage(error);
            if (message) return NextResponse.json({ error: message }, { status: 400 });
            throw error;
        }

        const discordId = (session.user as any).discordId;
        const user = await prisma.user.findUnique({ where: { discordId } });

        if (!user) {
            return NextResponse.json({ error: "User not found" }, { status: 404 });
        }

        // Verify ownership and update
        const transaction = await prisma.transaction.findFirst({
            where: {
                id: orderId,
                userId: user.id
            }
        });

        if (!transaction) {
            return NextResponse.json({ error: "Order not found" }, { status: 404 });
        }

        const updatedTransaction = await (prisma as any).transaction.update({
            where: { id: orderId },
            data: { purchasedNote: note }
        });

        return NextResponse.json(updatedTransaction);
    } catch (error) {
        console.error("Error updating order note:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
