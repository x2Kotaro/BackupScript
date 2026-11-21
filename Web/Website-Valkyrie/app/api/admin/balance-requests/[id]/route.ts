import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardOwner } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { applyBalanceChange, BALANCE_MODES, type BalanceMode } from "@/lib/balance";
import { id as readId, inputErrorMessage, isRecord, oneOf, readJson } from "@/lib/security/input";

class ApplyFailed extends Error {}

/**
 * POST { action: "approve" | "reject" } — Founder only.
 *
 * The request is claimed with a conditional update (status must still be
 * "pending") inside the same transaction that moves the money, so a double
 * click or two open tabs can never apply one request twice. If the change
 * can't be applied (customer gone, balance would go negative) the whole
 * transaction rolls back and the request stays pending.
 */
export async function POST(req: Request, { params }: { params: Promise<{ id: string }> }) {
    const session = await getServerSession(authOptions);
    const denied = guardOwner(session);
    if (denied) return denied;

    const body = await readJson(req, { maxBytes: 1_000 });
    let requestId: string;
    let action: "approve" | "reject";
    try {
        requestId = readId((await params).id, "id");
        action = oneOf(isRecord(body) ? body.action : undefined, "action", ["approve", "reject"] as const);
    } catch (error) {
        const message = inputErrorMessage(error);
        if (message) return NextResponse.json({ error: message }, { status: 400 });
        throw error;
    }

    const founder = (session as any).user;
    const founderId: string = founder?.discordId || "owner";
    const founderName: string = founder?.name || "Founder";

    try {
        const result = await prisma.$transaction(async (tx) => {
            const claimed = await tx.balanceRequest.updateMany({
                where: { id: requestId, status: "pending" },
                data: { status: action === "approve" ? "approved" : "rejected", decidedBy: founderId, decidedAt: new Date() },
            });
            if (claimed.count === 0) return { notPending: true as const };
            if (action === "reject") return { rejected: true as const };

            const request = await tx.balanceRequest.findUniqueOrThrow({ where: { id: requestId } });
            if (!(BALANCE_MODES as readonly string[]).includes(request.mode)) throw new ApplyFailed("Unknown mode");

            const applied = await applyBalanceChange(tx, {
                userId: request.userId,
                mode: request.mode as BalanceMode,
                amount: request.amount,
                note: request.note,
                actorName: request.requestedByName || request.requestedBy,
                approvedBy: founderName,
            });
            if (!applied.ok) throw new ApplyFailed(applied.error);

            await tx.balanceRequest.update({
                where: { id: requestId },
                data: { balanceBefore: applied.before, balanceAfter: applied.balance },
            });
            return { approved: true as const, before: applied.before, balance: applied.balance };
        });

        if ("notPending" in result) {
            return NextResponse.json({ error: "คำขอนี้ถูกจัดการไปแล้ว (Already decided)" }, { status: 409 });
        }
        return NextResponse.json({ ok: true, ...result });
    } catch (error) {
        if (error instanceof ApplyFailed) {
            return NextResponse.json({ error: error.message }, { status: 400 });
        }
        console.error("Balance request decision error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
