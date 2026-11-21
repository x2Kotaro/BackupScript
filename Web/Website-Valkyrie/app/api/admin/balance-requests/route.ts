import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardOwner } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";

/**
 * GET ?status=pending|all — Founder only. Balance changes other admins asked
 * for, newest first, with the customer each one would affect.
 */
export async function GET(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardOwner(session);
    if (denied) return denied;

    const status = new URL(req.url).searchParams.get("status") === "all" ? undefined : "pending";

    const requests = await prisma.balanceRequest.findMany({
        where: status ? { status } : undefined,
        orderBy: { createdAt: "desc" },
        take: 100,
    });

    const customers = await prisma.user.findMany({
        where: { id: { in: [...new Set(requests.map((r) => r.userId))] } },
        select: { id: true, name: true, discordId: true, image: true, balance: true },
    });
    const byId = new Map(customers.map((c) => [c.id, c]));

    return NextResponse.json({
        requests: requests.map((r) => ({ ...r, customer: byId.get(r.userId) || null })),
        pendingCount: status ? requests.length : requests.filter((r) => r.status === "pending").length,
    });
}
