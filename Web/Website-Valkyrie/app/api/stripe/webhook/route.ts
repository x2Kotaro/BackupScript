import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { verifyStripeSignature } from "@/lib/stripe";

export const runtime = "nodejs";

function toThbFromStripeAmount(amount: unknown) {
  const n = Number(amount);
  if (!Number.isFinite(n)) return 0;
  return n / 100;
}

function detectTxDetail(paymentIntentId: string, sessionId?: string) {
  // Determine transaction detail string based on payment source
  return {
    promptPay: `[Stripe PromptPay] ${paymentIntentId}`,
    card: sessionId ? `[Stripe Card] ${sessionId}` : null,
  };
}

export async function POST(req: Request) {
  const webhookSecret = process.env.STRIPE_WEBHOOK_SECRET;
  if (!webhookSecret) {
    return NextResponse.json({ error: "STRIPE_WEBHOOK_SECRET is missing" }, { status: 500 });
  }

  const signature = req.headers.get("stripe-signature");
  if (!signature) {
    return NextResponse.json({ error: "Missing stripe-signature header" }, { status: 400 });
  }

  const payload = await req.text();
  const isValid = verifyStripeSignature(payload, signature, webhookSecret);
  if (!isValid) {
    return NextResponse.json({ error: "Invalid signature" }, { status: 400 });
  }

  const event = JSON.parse(payload);
  const eventType = String(event?.type || "");

  try {
    // ──────────────────────────────────────────────
    // Handle PaymentIntent events (PromptPay)
    // ──────────────────────────────────────────────
    if (eventType === "payment_intent.succeeded") {
      const paymentIntent = event?.data?.object;
      const paymentIntentId = String(paymentIntent?.id || "");
      if (!paymentIntentId) return NextResponse.json({ received: true });

      const userId = paymentIntent?.metadata?.userId;
      if (!userId) return NextResponse.json({ received: true });

      const amountThb = toThbFromStripeAmount(paymentIntent?.amount_received ?? paymentIntent?.amount);
      const txDetail = `[Stripe PromptPay] ${paymentIntentId}`;

      // Only save to DB on success — no pending records exist
      await prisma.$transaction(async (tx) => {
        // Prevent duplicate processing
        const existing = await tx.transaction.findFirst({
          where: { detail: txDetail, type: "topup", status: "success" },
        });
        if (existing) return;

        await tx.user.update({
          where: { id: userId },
          data: { balance: { increment: amountThb } },
        });

        await tx.transaction.create({
          data: {
            userId,
            type: "topup",
            amount: amountThb,
            detail: txDetail,
            status: "success",
          },
        });

        await tx.activity.create({
          data: {
            userId,
            action: "Topup",
            details: `Stripe PromptPay +${amountThb} THB`,
          },
        });
      });
    }

    // ──────────────────────────────────────────────
    // Handle Checkout Session events (Card payments)
    // ──────────────────────────────────────────────
    if (
      eventType === "checkout.session.completed" ||
      eventType === "checkout.session.expired"
    ) {
      const checkoutSession = event?.data?.object;
      const sessionId = String(checkoutSession?.id || "");
      if (!sessionId) return NextResponse.json({ received: true });

      const txDetail = `[Stripe Card] ${sessionId}`;

      if (eventType === "checkout.session.completed") {
        const amountThb = toThbFromStripeAmount(checkoutSession?.amount_total);

        await prisma.$transaction(async (tx) => {
          const pending = await tx.transaction.findFirst({
            where: { detail: txDetail, type: "topup", status: "pending" },
            orderBy: { createdAt: "desc" },
          });

          if (!pending) return;

          await tx.user.update({
            where: { id: pending.userId },
            data: { balance: { increment: amountThb } },
          });

          await tx.transaction.update({
            where: { id: pending.id },
            data: { status: "success", amount: amountThb },
          });

          await tx.activity.create({
            data: {
              userId: pending.userId,
              action: "Topup",
              details: `Stripe Card +${amountThb} THB`,
            },
          });
        });
      } else if (eventType === "checkout.session.expired") {
        await prisma.transaction.updateMany({
          where: { detail: txDetail, type: "topup", status: "pending" },
          data: { status: "failed" },
        });
      }
    }

    return NextResponse.json({ received: true });
  } catch (error) {
    console.error("Stripe webhook error:", error);
    return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
  }
}
