import type { Prisma } from "@prisma/client";

export const BALANCE_MODES = ["add", "subtract", "set"] as const;
export type BalanceMode = (typeof BALANCE_MODES)[number];
export const MAX_BALANCE_AMOUNT = 1_000_000;

const round2 = (n: number) => Math.round(n * 100) / 100;

export type BalanceChangeResult =
    | { ok: true; before: number; balance: number; change: number }
    | { ok: false; error: "User not found" | "Balance cannot go below 0"; before?: number };

/**
 * Applies one balance change inside the caller's transaction and records it as
 * a Transaction of type "adjustment" (revenue stats only count "topup", so a
 * manual change never shows up as income) plus an Activity line naming who
 * made it — and, for an approved request, who approved it.
 */
export async function applyBalanceChange(
    tx: Prisma.TransactionClient,
    { userId, mode, amount, note, actorName, approvedBy }: {
        userId: string;
        mode: BalanceMode;
        amount: number;
        note?: string | null;
        actorName: string;
        approvedBy?: string | null;
    },
): Promise<BalanceChangeResult> {
    const user = await tx.user.findUnique({ where: { id: userId }, select: { id: true, balance: true } });
    if (!user) return { ok: false, error: "User not found" };

    const before = user.balance;
    const after = mode === "add" ? before + amount : mode === "subtract" ? before - amount : amount;
    if (after < 0) return { ok: false, error: "Balance cannot go below 0", before };

    const balance = round2(after);
    const change = round2(balance - before);
    const by = approvedBy ? `${actorName}, approved by ${approvedBy}` : actorName;
    const suffix = note ? ` - ${note}` : "";

    await tx.user.update({ where: { id: userId }, data: { balance } });
    await tx.transaction.create({
        data: {
            userId,
            type: "adjustment",
            amount: change,
            detail: `[Admin adjust] ${change >= 0 ? "+" : "-"}${Math.abs(change)} THB by ${by}${suffix}`,
            status: "success",
        },
    });
    await tx.activity.create({
        data: { userId, action: "Balance Adjusted", details: `${before} -> ${balance} THB by ${by}${note ? ` (${note})` : ""}` },
    });

    return { ok: true, before, balance, change };
}

export const describeMode = (mode: BalanceMode, amount: number) =>
    mode === "add" ? `+${amount} THB` : mode === "subtract" ? `-${amount} THB` : `set to ${amount} THB`;
