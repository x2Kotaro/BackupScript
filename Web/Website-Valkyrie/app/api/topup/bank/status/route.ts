import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { GRACE_HOURS, graceCutoff } from "@/lib/bank-topup";

export const runtime = "nodejs";

export async function GET(req: Request) {
  const session = await getServerSession(authOptions);
  if (!session || !session.user) {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }

  try {
    const { searchParams } = new URL(req.url);
    const id = (searchParams.get("id") || "").trim();
    if (!id) {
      return NextResponse.json({ error: "Missing id" }, { status: 400 });
    }

    const sessionUser = session.user as any;
    const user =
      (sessionUser.discordId
        ? await prisma.user.findUnique({ where: { discordId: String(sessionUser.discordId) } })
        : null) ||
      (sessionUser.id
        ? await prisma.user.findUnique({ where: { id: String(sessionUser.id) } })
        : null) ||
      (sessionUser.email
        ? await prisma.user.findFirst({ where: { email: String(sessionUser.email) } })
        : null);

    if (!user) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const record = await prisma.bankTopup.findUnique({ where: { id } });

    // Same answer whether the row is missing or belongs to someone else, so the
    // endpoint can't be used to probe other people's top-ups.
    if (!record || record.userId !== user.id) {
      return NextResponse.json({ status: "not_found" }, { status: 404 });
    }

    const now = new Date();
    const amount = Math.floor(record.amount);

    if (record.status === "success") {
      return NextResponse.json({ status: "success", amount });
    }

    // Unpaid rows are never deleted here — a transfer made after the QR window
    // closed still gets credited, so the row has to survive to be matched.
    const stillClaimable =
      record.status !== "stale" && record.createdAt > graceCutoff(now);

    if (!stillClaimable) {
      return NextResponse.json({ status: "expired", amount });
    }

    if (record.expiresAt.getTime() < now.getTime()) {
      // QR window closed, grace period running: keep waiting for the bank.
      return NextResponse.json({ status: "awaiting", amount, graceHours: GRACE_HOURS });
    }

    return NextResponse.json({ status: "pending", amount, graceHours: GRACE_HOURS });
  } catch (error) {
    console.error("Bank topup status error:", error);
    return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
  }
}
