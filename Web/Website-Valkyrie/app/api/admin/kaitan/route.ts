import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { listAllRuns } from "@/lib/kaitan-store";
import { blockedIds } from "@/lib/kaitan-blocks";
import { runSummary } from "@/lib/kaitan-admin";

export const dynamic = "force-dynamic";

/**
 * GET /api/admin/kaitan — every connected script, grouped by the Discord
 * account it reports under, plus the accounts currently disconnected.
 * Any admin may read it.
 *
 * Runs live in process memory (lib/kaitan-store.ts), so with several server
 * instances this lists the runs that reported to the one answering.
 */
export async function GET() {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session);
    if (denied) return denied;

    const blocked = await blockedIds();
    const runs = listAllRuns().filter(({ run }) => !blocked.has(run.robloxId));

    const ownerIds = [...new Set(runs.map((r) => r.owner))];
    const users = ownerIds.length
        ? await prisma.user.findMany({
            where: { discordId: { in: ownerIds } },
            select: { discordId: true, name: true, image: true },
        })
        : [];
    const userBy = new Map(users.map((u) => [u.discordId, u]));

    const owners = ownerIds
        .map((discordId) => {
            const accounts = runs
                .filter((r) => r.owner === discordId)
                .map((r) => runSummary(r.run))
                .sort((a, b) => Number(b.online) - Number(a.online) || b.lastSeenAt.localeCompare(a.lastSeenAt));
            return {
                discordId,
                name: userBy.get(discordId)?.name ?? null,
                image: userBy.get(discordId)?.image ?? null,
                total: accounts.length,
                online: accounts.filter((a) => a.online).length,
                accounts,
            };
        })
        .sort((a, b) => b.online - a.online || b.total - a.total);

    const now = new Date();
    const blocks = await prisma.kaitanBlock.findMany({
        where: { OR: [{ expiresAt: null }, { expiresAt: { gt: now } }] },
        orderBy: { createdAt: "desc" },
        take: 200,
    });

    return NextResponse.json({
        owners,
        blocks,
        summary: {
            owners: owners.length,
            accounts: runs.length,
            online: owners.reduce((sum, o) => sum + o.online, 0),
            disconnected: blocks.length,
        },
    });
}
