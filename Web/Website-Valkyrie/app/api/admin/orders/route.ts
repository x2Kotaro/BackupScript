import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";

export async function GET() {
    const session = await getServerSession(authOptions);

    const denied = guardAdmin(session, "orders");
    if (denied) return denied;

    try {
        const db = prisma as any;
        let orders;

        try {
            // Try standard Prisma first
            if (db.transaction) {
                orders = await db.transaction.findMany({
                    where: { type: "purchase" },
                    orderBy: { createdAt: "desc" },
                    include: { user: { select: { name: true, discordId: true, image: true } } },
                });

                // Check if purchasedKey field exists in the results, if not we might be out of sync
                if (orders.length > 0 && orders[0].purchasedKey === undefined && orders[0].purchasedkey === undefined) {
                    console.log("Admin Orders API: purchasedKey field missing from Prisma results, trying fallback");
                    throw new Error("Fields missing");
                }
            } else {
                throw new Error("Transaction model missing");
            }
        } catch (err) {
            console.log("Orders API: Falling back to Raw SQL");
            orders = await prisma.$queryRaw`
                SELECT t.*, u.name as userName, u.discordId as userDiscordId, u.image as userImage
                FROM Transaction t
                LEFT JOIN User u ON t.userId = u.id
                WHERE t.type = 'purchase'
                ORDER BY t.createdAt DESC
            `;
            // Map raw results
            orders = (orders as any[]).map(o => ({
                ...o,
                purchasedKey: o.purchasedKey || o.purchasedkey || o.PURCHASEDKEY || o.key || o.Key,
                purchasedNote: o.purchasedNote || o.purchasednote || o.PURCHASEDNOTE || o.note || o.Note,
                user: { name: o.userName, discordId: o.userDiscordId, image: o.userImage }
            }));
        }

        // Final normalization to be absolutely sure
        const normalizedOrders = (orders as any[]).map(o => ({
            ...o,
            purchasedKey: o.purchasedKey || o.purchasedkey || o.PURCHASEDKEY || o.key || o.Key || null,
            purchasedNote: o.purchasedNote || o.purchasednote || o.PURCHASEDNOTE || o.note || o.Note || null,
        }));

        return NextResponse.json(normalizedOrders);
    } catch (error) {
        console.error("Orders GET Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
