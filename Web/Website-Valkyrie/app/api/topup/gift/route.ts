import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import https from "node:https";

// node:https + pinned TLS are unavailable on the edge runtime.
export const runtime = "nodejs";

const REDEEM_HOST = "gift.truemoney.com";

// Phone set by the Owner in the dashboard takes priority; env is a fallback.
async function getTrueMoneyPhone(): Promise<string | null> {
  try {
    const setting = await prisma.setting.findUnique({ where: { key: "truemoney_phone" } });
    if (setting?.value) return setting.value;
  } catch (e) {
    console.error("Failed to read truemoney_phone setting:", e);
  }
  return process.env.TRUE_MONEY_PHONE || null;
}

function extractVoucherCode(url: string): string | null {
  const fromQuery = /[?&]v=([A-Za-z0-9_-]+)/.exec(url)?.[1];
  if (fromQuery) return fromQuery;
  const fromTail = /([A-Za-z0-9_-]+)$/.exec(url)?.[1];
  return fromTail ?? null;
}

function buildErrorMessage(code?: string, message?: string) {
  if (code === "VOUCHER_NOT_FOUND") return "ลิงก์ซองไม่ถูกต้อง";
  if (code === "VOUCHER_EXPIRED" || code === "VOUCHER_REDEEMED") return "ลิงก์นี้ถูกใช้ไปแล้วหรือหมดอายุ";
  // TrueMoney reports an already-claimed voucher as "out of stock"; the raw wording confuses users.
  if (code === "VOUCHER_OUT_OF_STOCK" || /out of stock/i.test(message || "")) return "ลิ้งนี้ถูกใช้ไปแล้ว";
  return message || "ไม่สามารถเติมเงินจากลิงก์ซองได้";
}

type RedeemResponse = { status: number; contentType: string; body: string };

// TrueMoney's WAF fingerprints the TLS handshake and rejects non-browser clients,
// so the connection is pinned to TLS 1.3 and sends a browser User-Agent — the same
// combination the Discord bot uses. Node's global fetch cannot pin TLS versions.
function redeemVoucher(voucherCode: string, mobile: string): Promise<RedeemResponse> {
  const payload = JSON.stringify({ mobile });

  return new Promise((resolve, reject) => {
    const req = https.request(
      {
        host: REDEEM_HOST,
        path: `/campaign/vouchers/${voucherCode}/redeem`,
        method: "POST",
        minVersion: "TLSv1.3",
        maxVersion: "TLSv1.3",
        timeout: 30000,
        headers: {
          "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64)",
          "Content-Type": "application/json",
          "Content-Length": Buffer.byteLength(payload),
          Accept: "application/json, text/plain, */*",
          Origin: `https://${REDEEM_HOST}`,
          Referer: `https://${REDEEM_HOST}/campaign/?v=${voucherCode}`,
        },
      },
      (res) => {
        const chunks: Buffer[] = [];
        res.on("data", (chunk) => chunks.push(chunk));
        res.on("end", () =>
          resolve({
            status: res.statusCode ?? 0,
            contentType: String(res.headers["content-type"] || ""),
            body: Buffer.concat(chunks).toString("utf8"),
          })
        );
      }
    );

    req.on("timeout", () => req.destroy(Object.assign(new Error("timeout"), { name: "AbortError" })));
    req.on("error", reject);
    req.write(payload);
    req.end();
  });
}

export async function POST(req: Request) {
  const session = await getServerSession(authOptions);
  if (!session || !session.user) {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }

  const truemoneyPhone = await getTrueMoneyPhone();
  if (!truemoneyPhone) {
    return NextResponse.json(
      { error: "ระบบยังไม่ได้ตั้งค่าเบอร์รับเงินทรูมันนี่ กรุณาติดต่อผู้ดูแล" },
      { status: 500 }
    );
  }

  try {
    const body = await req.json();
    const giftLink = String(body?.giftLink || "").trim();
    if (!giftLink) {
      return NextResponse.json({ error: "กรุณาใส่ลิงก์ซองของขวัญ" }, { status: 400 });
    }

    const voucherCode = extractVoucherCode(giftLink);
    if (!voucherCode) {
      return NextResponse.json({ error: "ลิงก์ซองไม่ถูกต้อง" }, { status: 400 });
    }

    // TrueMoney rate-limits bursts of identical requests; the bot jitters the same way.
    await new Promise((r) => setTimeout(r, 1500 + Math.random() * 1500));

    const redeemRes = await redeemVoucher(voucherCode, truemoneyPhone);

    if (!redeemRes.contentType.includes("application/json")) {
      console.error(
        `TrueMoney non-JSON response (${redeemRes.status}, ${redeemRes.contentType}):`,
        redeemRes.body.slice(0, 300)
      );
      return NextResponse.json(
        { error: "TrueMoney ตอบกลับไม่ถูกต้อง (อาจถูกบล็อก) กรุณาลองใหม่อีกครั้ง" },
        { status: 502 }
      );
    }

    let redeemJson: any = null;
    try {
      redeemJson = JSON.parse(redeemRes.body);
    } catch {
      console.error("TrueMoney JSON parse failed:", redeemRes.body.slice(0, 300));
      return NextResponse.json({ error: "TrueMoney ตอบกลับไม่ถูกต้อง" }, { status: 502 });
    }

    const statusCode = redeemJson?.status?.code as string | undefined;
    const statusMessage = redeemJson?.status?.message as string | undefined;

    if (statusCode !== "SUCCESS") {
      console.error(`TrueMoney redeem failed [${statusCode}]:`, statusMessage);
      return NextResponse.json(
        { error: buildErrorMessage(statusCode, statusMessage), code: statusCode },
        { status: 400 }
      );
    }

    const amountRaw = redeemJson?.data?.voucher?.amount_baht;
    const amount = Number(amountRaw);
    if (!Number.isFinite(amount) || amount <= 0) {
      return NextResponse.json({ error: "ไม่สามารถอ่านจำนวนเงินจากซองได้" }, { status: 400 });
    }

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
    const topupResult = await prisma.$transaction(async (tx) => {
      const updatedUser = await tx.user.update({
        where: { id: user.id },
        data: { balance: { increment: amount } },
      });

      await tx.transaction.create({
        data: {
          userId: user.id,
          type: "topup",
          amount,
          detail: `[TrueMoney Gift] voucher:${voucherCode}`,
          status: "success",
          createdAt: now,
        },
      });

      await tx.activity.create({
        data: {
          userId: user.id,
          action: "Topup",
          details: `TrueMoney Gift +${amount} THB`,
        },
      });

      return updatedUser.balance;
    });

    return NextResponse.json({
      success: true,
      message: "เติมเงินสำเร็จ",
      amount,
      balance: topupResult,
    });
  } catch (error) {
    if ((error as Error).name === "AbortError") {
      return NextResponse.json({ error: "เชื่อมต่อ TrueMoney หมดเวลา" }, { status: 504 });
    }
    console.error("Gift topup error:", error);
    return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
  }
}
