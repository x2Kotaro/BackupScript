import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";

/**
 * Community reward log (bot table community_rewards).
 *   GET   ?status=pending  -> latest 200 (pending credit first)
 *   POST  { id, action: "approve" | "reject" }  credit rewards: approve adds the amount
 *         to the member's website balance (Transaction type "adjustment").
 * Approving money needs the "customers" permission as well.
 */

interface Row {
    id: number;
    discord_id: string;
    kind: string;
    level: number;
    week: string;
    reward_type: string;
    detail: string;
    key_value: string | null;
    amount: string | number | null;
    status: string;
    error: string | null;
    created_at: Date;
}

export async function GET(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    const status = new URL(req.url).searchParams.get("status");
    try {
        const rows = status === "pending"
            ? await prisma.$queryRaw<Row[]>`
                SELECT id, CAST(discord_id AS CHAR) AS discord_id, kind, level, week, reward_type, detail, key_value, amount, status, error, created_at
                FROM community_rewards WHERE status = 'pending' ORDER BY created_at LIMIT 200`
            : await prisma.$queryRaw<Row[]>`
                SELECT id, CAST(discord_id AS CHAR) AS discord_id, kind, level, week, reward_type, detail, key_value, amount, status, error, created_at
                FROM community_rewards ORDER BY (status = 'pending') DESC, created_at DESC LIMIT 200`;
        const ids = [...new Set(rows.map((r) => String(r.discord_id)))];
        const users = ids.length
            ? await prisma.user.findMany({ where: { discordId: { in: ids } }, select: { discordId: true, name: true } })
            : [];
        const names = new Map(users.map((u) => [u.discordId, u.name]));
        return NextResponse.json({
            rewards: rows.map((r) => ({
                id: Number(r.id),
                discordId: String(r.discord_id),
                websiteName: names.get(String(r.discord_id)) ?? null,
                kind: r.kind,
                level: Number(r.level),
                week: r.week,
                type: r.reward_type,
                detail: r.detail,
                key: r.key_value,
                amount: r.amount === null ? null : Number(r.amount),
                status: r.status,
                error: r.error,
                createdAt: r.created_at,
            })),
        });
    } catch (error) {
        console.error("Community rewards GET error:", error);
        return NextResponse.json({ error: "Community tables not found - restart the bot once", rewards: [] }, { status: 503 });
    }
}

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts") || guardAdmin(session, "customers");
    if (denied) return denied;

    const body = await req.json().catch(() => null);
    const id = Math.round(Number(body?.id));
    const action = body?.action === "approve" ? "approve" : body?.action === "reject" ? "reject" : null;
    if (!Number.isFinite(id) || !action) return NextResponse.json({ error: "Invalid request" }, { status: 400 });
    const admin = (session as any)?.user?.name || "admin";

    try {
        const result = await prisma.$transaction(async (tx) => {
            const rows = await tx.$queryRaw<Row[]>`
                SELECT id, CAST(discord_id AS CHAR) AS discord_id, kind, level, week, reward_type, detail, key_value, amount, status, error, created_at
                FROM community_rewards WHERE id = ${id} FOR UPDATE`;
            const reward = rows[0];
            if (!reward) return { error: "Reward not found", status: 404 };
            if (reward.status !== "pending" || reward.reward_type !== "credit") return { error: "Not a pending credit reward", status: 400 };

            if (action === "reject") {
                await tx.$executeRaw`UPDATE community_rewards SET status = 'rejected', error = ${`rejected by ${admin}`} WHERE id = ${id}`;
                return { ok: true };
            }

            const user = await tx.user.findUnique({ where: { discordId: String(reward.discord_id) }, select: { id: true } });
            if (!user) return { error: "This member has no website account yet - ask them to log in once", status: 400 };
            const amount = Number(reward.amount) || 0;
            const what = reward.kind === "weekly" ? `weekly #${reward.level} (${reward.week})` : `level ${reward.level}`;
            await tx.user.update({ where: { id: user.id }, data: { balance: { increment: amount } } });
            await tx.transaction.create({
                data: { userId: user.id, type: "adjustment", amount, detail: `[Community] ${what} reward +${amount} THB, approved by ${admin}`, status: "success" },
            });
            await tx.activity.create({
                data: { userId: user.id, action: "Community Reward", details: `+${amount} THB (${what}) approved by ${admin}` },
            });
            await tx.$executeRaw`UPDATE community_rewards SET status = 'approved', error = NULL WHERE id = ${id}`;
            return { ok: true };
        });
        if ("error" in result) return NextResponse.json({ error: result.error }, { status: result.status });
        return NextResponse.json(result);
    } catch (error) {
        console.error("Community rewards POST error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
