import { NextResponse } from "next/server";
import { timingSafeEqual } from "crypto";
import { prisma } from "@/lib/prisma";
import { claimableWhere } from "@/lib/bank-topup";
import { extractAmount, parseBody, sameNotification } from "@/lib/bank-notify";

export const runtime = "nodejs";

// Shared secret so only the Owner's MacroDroid can post bank notifications.
const MACRODROID_SECRET = process.env.MACRODROID_SECRET;

function secretMatches(given: string, expected: string): boolean {
  const a = Buffer.from(given);
  const b = Buffer.from(expected);
  if (a.length !== b.length) return false;
  return timingSafeEqual(a, b);
}

// Health markers in the Setting table, read by the admin side to tell "nobody
// paid" apart from "MacroDroid stopped forwarding". Best-effort, never blocking.
async function mark(key: "macrodroid_last_seen" | "macrodroid_last_reject", value: string) {
  try {
    await prisma.setting.upsert({ where: { key }, update: { value }, create: { key, value } });
  } catch (e) {
    console.error(`Setting ${key} write failed:`, e);
  }
}

// Unauthenticated requests are anyone's to send, so recording them is throttled
// to one write a minute per process instead of one per request.
let lastUnauthorizedMark = 0;

async function reject(status: number, error: string, sample?: string) {
  if (status === 401) {
    if (Date.now() - lastUnauthorizedMark < 60_000) {
      return NextResponse.json({ error }, { status });
    }
    lastUnauthorizedMark = Date.now();
  }
  await mark(
    "macrodroid_last_reject",
    JSON.stringify({
      at: new Date().toISOString(),
      status,
      error,
      // the secret may ride in the body; never store it
      sample: sample?.replace(/("secret"\s*:\s*)"[^"]*"/g, '$1"***"').slice(0, 300) ?? null,
    }),
  );
  return NextResponse.json({ error }, { status });
}

// Audit log is best-effort — a logging failure must never block a credit.
async function logNotification(data: {
  amount: number;
  amountSatang: number;
  text: string | null;
  matched: boolean;
  topupId?: string | null;
  userId?: string | null;
}) {
  try {
    await prisma.bankNotification.create({
      data: {
        amount: data.amount,
        amountSatang: data.amountSatang,
        text: data.text,
        matched: data.matched,
        topupId: data.topupId ?? null,
        userId: data.userId ?? null,
      },
    });
  } catch (e) {
    console.error("BankNotification log failed:", e);
  }
}

export async function POST(req: Request) {
  if (!MACRODROID_SECRET) {
    return NextResponse.json(
      { error: "Server not configured: MACRODROID_SECRET missing" },
      { status: 500 }
    );
  }

  // Read the raw text first: MacroDroid pastes the notification into a JSON
  // template, and a quote or line break in it makes the JSON invalid. The raw
  // text still carries the amount.
  const raw = await req.text().catch(() => "");
  const { body, rawText, json } = parseBody(raw);

  // Accept the secret from a header or the JSON body (MacroDroid supports both).
  const headerSecret = req.headers.get("x-macro-secret") || "";
  const secret = headerSecret || String(body?.secret || "");
  if (!secretMatches(secret, MACRODROID_SECRET)) {
    // no sample: the body of an unauthenticated request is not worth keeping
    return reject(401, "Unauthorized");
  }

  await mark("macrodroid_last_seen", new Date().toISOString());

  // Heartbeat macro: proves the phone can still reach the site.
  if (body?.heartbeat) {
    return NextResponse.json({ ok: true });
  }

  const amount = extractAmount(body, json ? "" : rawText);
  if (amount === null) {
    return reject(400, "อ่านจำนวนเงินไม่ได้", rawText);
  }

  const amountSatang = Math.round(amount * 100);
  const ref = (String(body?.text ?? body?.ref ?? "") || (json ? "" : rawText)).slice(0, 500) || null;

  try {
    const now = new Date();

    // Match any row still inside its grace period — not just the ones whose QR
    // window is still open. A user who closed the dialog and transferred late
    // is still the rightful owner of this code.
    const pending = await prisma.bankTopup.findFirst({
      where: { amountSatang, ...claimableWhere(now) },
      orderBy: { createdAt: "desc" },
    });

    if (!pending) {
      // MacroDroid retrying after a timeout (site slow or down) resends the
      // exact notification it already delivered. Answer as matched so the
      // retry loop stops, and do not log it as unclaimed money. A genuine
      // second transfer has a different text (time) and still gets logged.
      const settled = await prisma.bankTopup.findFirst({
        where: { amountSatang, status: "success" },
        select: { id: true, ref: true, amount: true },
      });
      if (settled && sameNotification(settled.ref, ref)) {
        return NextResponse.json({ matched: true, duplicate: true, amount: Math.floor(settled.amount) });
      }

      // Money arrived with no live row: already paid, way past grace, or a
      // manual transfer. Log it so the owner can settle it by hand.
      await logNotification({ amount, amountSatang, text: ref, matched: false });
      return NextResponse.json({ matched: false, amount });
    }

    // Credit whole baht only — the satang is just the matching code.
    const creditAmount = Math.floor(pending.amount);

    const result = await prisma.$transaction(async (tx) => {
      // Conditional update: only the caller that flips the row out of a
      // claimable state credits it, so a retried or duplicated notification
      // cannot double-credit.
      const claimed = await tx.bankTopup.updateMany({
        where: { id: pending.id, status: { in: ["pending", "expired"] } },
        data: { status: "success", matchedAt: now, ref },
      });
      if (claimed.count !== 1) return null;

      const updatedUser = await tx.user.update({
        where: { id: pending.userId },
        data: { balance: { increment: creditAmount } },
      });

      await tx.transaction.create({
        data: {
          userId: pending.userId,
          type: "topup",
          amount: creditAmount,
          detail: `[Bank Transfer] auto-matched (โอน ${pending.amount.toFixed(2)} THB)`,
          status: "success",
          createdAt: now,
        },
      });

      await tx.activity.create({
        data: {
          userId: pending.userId,
          action: "Topup",
          details: `Bank Transfer +${creditAmount} THB`,
        },
      });

      return updatedUser.balance;
    });

    if (result === null) {
      // Lost the race to a concurrent copy of this same notification, which
      // credited it: a duplicate, not unclaimed money.
      const winner = await prisma.bankTopup.findUnique({ where: { id: pending.id }, select: { status: true, ref: true } });
      if (winner?.status === "success" && sameNotification(winner.ref, ref)) {
        return NextResponse.json({ matched: true, duplicate: true, amount: creditAmount });
      }
      await logNotification({ amount, amountSatang, text: ref, matched: false });
      return NextResponse.json({ matched: false, amount });
    }

    await logNotification({
      amount,
      amountSatang,
      text: ref,
      matched: true,
      topupId: pending.id,
      userId: pending.userId,
    });

    return NextResponse.json({ matched: true, amount: creditAmount, balance: result });
  } catch (error) {
    console.error("MacroDroid topup error:", error);
    // 5xx tells MacroDroid's retry loop to try again; nothing was credited
    return reject(500, "Internal Server Error", ref ?? undefined);
  }
}
