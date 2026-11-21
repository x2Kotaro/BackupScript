import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { buildPromptPayPayload } from "@/lib/promptpay";
import {
  EXPIRE_MINUTES,
  GRACE_HOURS,
  MAX_ACTIVE_PER_USER,
  graceCutoff,
} from "@/lib/bank-topup";
import QRCode from "qrcode";

export const runtime = "nodejs";

async function getSetting(key: string): Promise<string> {
  const s = await prisma.setting.findUnique({ where: { key } });
  return s?.value || "";
}

export async function POST(req: Request) {
  const session = await getServerSession(authOptions);
  if (!session || !session.user) {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }

  try {
    const body = await req.json();
    const baseAmount = Number(body?.amount);

    if (!Number.isFinite(baseAmount) || baseAmount <= 0) {
      return NextResponse.json({ error: "กรุณาระบุจำนวนเงินที่ถูกต้อง" }, { status: 400 });
    }

    const baseSatang = Math.floor(baseAmount) * 100; // strip any cents the user typed
    if (baseSatang < 100) {
      return NextResponse.json({ error: "ขั้นต่ำ 1 บาท" }, { status: 400 });
    }

    // Owner must configure a PromptPay ID first.
    const promptpayId = await getSetting("promptpay_id");
    if (!promptpayId) {
      return NextResponse.json(
        { error: "ระบบยังไม่ได้ตั้งค่า PromptPay กรุณาติดต่อผู้ดูแล" },
        { status: 500 }
      );
    }
    const accountName = await getSetting("bank_account_name");

    const sessionUser = session.user as any;
    let user =
      (sessionUser.discordId
        ? await prisma.user.findUnique({ where: { discordId: String(sessionUser.discordId) } })
        : null) ||
      (sessionUser.id
        ? await prisma.user.findUnique({ where: { id: String(sessionUser.id) } })
        : null) ||
      (sessionUser.email
        ? await prisma.user.findFirst({ where: { email: String(sessionUser.email) } })
        : null);

    if (!user && sessionUser.discordId) {
      user = await prisma.user.create({
        data: {
          discordId: String(sessionUser.discordId),
          name: sessionUser.name || null,
          email: sessionUser.email || null,
          image: sessionUser.image || null,
        },
      });
    }
    if (!user) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const now = new Date();
    const cutoff = graceCutoff(now);

    // Housekeeping. Unpaid rows are NEVER deleted while they are still
    // claimable — a user who closes the dialog and transfers afterwards must
    // still be credited. Only move them along the lifecycle.
    await prisma.bankTopup.updateMany({
      where: { status: "pending", expiresAt: { lt: now }, createdAt: { gt: cutoff } },
      data: { status: "expired" },
    });
    await prisma.bankTopup.updateMany({
      where: { status: { in: ["pending", "expired"] }, createdAt: { lte: cutoff } },
      data: { status: "stale" },
    });
    // Past the grace period nothing can be claimed and the satang code is free
    // again, so the row can go.
    await prisma.bankTopup.deleteMany({
      where: { status: { in: ["stale", "success"] }, createdAt: { lte: cutoff } },
    });

    // Same user asking for the same amount again (closed the dialog, came back)
    // gets the exact same row and QR instead of a second reserved code.
    const reusable = await prisma.bankTopup.findFirst({
      where: {
        userId: user.id,
        status: "pending",
        expiresAt: { gt: now },
        amountSatang: { gt: baseSatang, lt: baseSatang + 100 },
      },
      orderBy: { createdAt: "desc" },
    });

    if (reusable) {
      const reusePayload = buildPromptPayPayload(promptpayId, reusable.amount);
      if (reusePayload) {
        const reuseQr = await QRCode.toDataURL(reusePayload, { width: 512, margin: 1 });
        return NextResponse.json({
          success: true,
          id: reusable.id,
          amount: reusable.amount,
          expiresAt: reusable.expiresAt.getTime(),
          graceHours: GRACE_HOURS,
          account: { number: "", name: accountName, bank: "", qrImage: reuseQr },
        });
      }
    }

    // Cap how many codes one user can hold at once.
    const activeCount = await prisma.bankTopup.count({
      where: {
        userId: user.id,
        status: { in: ["pending", "expired"] },
        createdAt: { gt: cutoff },
      },
    });
    if (activeCount >= MAX_ACTIVE_PER_USER) {
      return NextResponse.json(
        {
          error:
            "มีรายการเติมเงินที่ยังไม่เสร็จอยู่หลายรายการ กรุณาโอนให้เสร็จ หรือรอสักครู่แล้วลองใหม่",
        },
        { status: 429 }
      );
    }

    // Pick a total amount (base + random satang 1..99) whose code is not
    // reserved by ANY row that is still claimable or was settled recently.
    // Reserving settled codes too stops a replayed bank notification from
    // being matched against a brand new row.
    const reserved = await prisma.bankTopup.findMany({
      where: { createdAt: { gt: cutoff }, status: { not: "stale" } },
      select: { amountSatang: true },
    });
    const taken = new Set(reserved.map((a) => a.amountSatang));

    let amountSatang = 0;
    const candidates = Array.from({ length: 99 }, (_, i) => baseSatang + i + 1);
    // shuffle for unpredictability
    for (let i = candidates.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [candidates[i], candidates[j]] = [candidates[j], candidates[i]];
    }
    for (const c of candidates) {
      if (!taken.has(c)) { amountSatang = c; break; }
    }
    if (!amountSatang) {
      return NextResponse.json(
        { error: "ระบบไม่ว่างชั่วคราว มีรายการโอนจำนวนใกล้เคียงกันเยอะ กรุณาลองใหม่อีกครั้ง" },
        { status: 503 }
      );
    }

    const amount = amountSatang / 100;
    const expiresAt = new Date(now.getTime() + EXPIRE_MINUTES * 60 * 1000);

    // Generate a PromptPay QR with this exact amount locked in.
    const payload = buildPromptPayPayload(promptpayId, amount);
    if (!payload) {
      return NextResponse.json(
        { error: "PromptPay ID ที่ตั้งค่าไว้ไม่ถูกต้อง กรุณาติดต่อผู้ดูแล" },
        { status: 500 }
      );
    }
    const qrImage = await QRCode.toDataURL(payload, { width: 512, margin: 1 });

    let record;
    try {
      record = await prisma.bankTopup.create({
        data: { userId: user.id, amount, amountSatang, status: "pending", expiresAt },
      });
    } catch (e: any) {
      // Unique index on the reserved code lost a race with another request.
      if (e?.code === "P2002") {
        return NextResponse.json(
          { error: "ระบบไม่ว่างชั่วคราว กรุณากดทำรายการใหม่อีกครั้ง" },
          { status: 503 }
        );
      }
      throw e;
    }

    return NextResponse.json({
      success: true,
      id: record.id,
      amount,
      expiresAt: expiresAt.getTime(),
      graceHours: GRACE_HOURS,
      account: { number: "", name: accountName, bank: "", qrImage },
    });
  } catch (error: any) {
    console.error("Bank topup create error:", error);
    return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
  }
}
