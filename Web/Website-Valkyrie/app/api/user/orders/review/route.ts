import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { arrayOf, httpUrl, id, inputErrorMessage, int, isRecord, optionalStr, readJson } from "@/lib/security/input";

const MAX_REVIEW_IMAGES = 5;

export async function PATCH(req: Request) {
    const session = await getServerSession(authOptions);

    if (!session || !session.user || !(session.user as any).discordId) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const body = await readJson(req, { maxBytes: 32_000 });
        if (!isRecord(body)) {
            return NextResponse.json({ error: "Invalid request body" }, { status: 400 });
        }

        // Every field is checked for type and size before it reaches the
        // database: orderId must be an id string (not a Prisma filter object),
        // rating a whole star count, images absolute https URLs only.
        let orderId: string;
        let review: string | null;
        let rating: number;
        let images: string[];
        try {
            orderId = id(body.orderId, "orderId");
            review = optionalStr(body.review, "review", { max: 1000 });
            rating = int(body.rating, "rating", { min: 1, max: 5 });
            images = body.images == null
                ? []
                : arrayOf(body.images, "images", (v, f) => httpUrl(v, f), { max: MAX_REVIEW_IMAGES });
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

        // Verify ownership and successful purchase status
        const transaction = await prisma.transaction.findFirst({
            where: {
                id: orderId,
                userId: user.id,
                type: "purchase",
                status: "success"
            }
        });

        if (!transaction) {
            return NextResponse.json({ error: "Only successful purchases can be reviewed" }, { status: 403 });
        }

        const imagesJson = images.length > 0 ? JSON.stringify(images) : null;

        // Raw SQL bypasses Prisma client sync issues. The tagged template sends
        // every value as a bound parameter; $executeRawUnsafe with a string
        // must never be used for anything carrying user input.
        await prisma.$executeRaw`
            UPDATE Transaction
            SET purchasedReview = ${review}, purchasedRating = ${rating}, purchasedReviewImages = ${imagesJson}
            WHERE id = ${orderId} AND userId = ${user.id}
        `;

        return NextResponse.json({ success: true });
    } catch (error) {
        console.error("Error saving review:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
