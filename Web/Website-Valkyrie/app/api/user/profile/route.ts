import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";

export async function GET() {
    const session = await getServerSession(authOptions);

    if (!session || !session.user || !(session.user as any).discordId) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const discordId = (session.user as any).discordId;

    try {
        const user = await prisma.user.findUnique({
            where: { discordId },
            // Explicit field list — twoFactorSecret and trustedIps must never reach the client.
            select: {
                id: true,
                discordId: true,
                name: true,
                email: true,
                image: true,
                role: true,
                balance: true,
                twoFactorEnabled: true,
                createdAt: true,
                updatedAt: true,
                _count: {
                    select: { transactions: { where: { type: "purchase" } } }
                }
            }
        });

        if (!user) {
            return NextResponse.json({ error: "User not found" }, { status: 404 });
        }

        return NextResponse.json({
            ...user,
            purchaseCount: (user as any)._count?.transactions || 0
        });
    } catch (error) {
        console.error("Error fetching profile:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
