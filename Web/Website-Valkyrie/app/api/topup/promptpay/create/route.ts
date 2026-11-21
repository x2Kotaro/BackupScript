import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { stripeRequest } from "@/lib/stripe";

export const runtime = "nodejs";

export async function POST(req: Request) {
  const session = await getServerSession(authOptions);
  if (!session || !session.user) {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }

  try {
    const body = await req.json();
    const amount = Number(body?.amount);

    if (!Number.isFinite(amount) || amount <= 0) {
      return NextResponse.json({ error: "Invalid amount" }, { status: 400 });
    }

    const amountSatang = Math.round(amount * 100);
    if (amountSatang < 100) {
      return NextResponse.json({ error: "Minimum amount is 1 THB" }, { status: 400 });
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

    const discordId = String(sessionUser.discordId || user.discordId || user.id);

    const params = new URLSearchParams();
    params.set("amount", String(amountSatang));
    params.set("currency", "thb");
    params.append("payment_method_types[]", "promptpay");
    params.set("payment_method_data[type]", "promptpay");

    // Stripe requires an email for PromptPay billing details
    const fallbackEmail = user.email || `${user.id}@no-email.com`;
    params.set("payment_method_data[billing_details][email]", fallbackEmail);

    params.set("confirm", "true");
    params.set("description", `Top up via Stripe PromptPay (${discordId})`);
    params.set("metadata[userId]", user.id);
    params.set("metadata[discordId]", discordId);
    params.set("metadata[amountThb]", String(amount));

    const paymentIntent = await stripeRequest("/payment_intents", params);
    const paymentIntentId = String(paymentIntent.id || "");
    if (!paymentIntentId) {
      return NextResponse.json({ error: "Stripe did not return payment intent id" }, { status: 500 });
    }

    const qr = paymentIntent?.next_action?.promptpay_display_qr_code || {};
    const qrImageUrl =
      qr?.image_url_png ||
      qr?.image_url ||
      qr?.image_url_svg ||
      null;

    // No DB save here — webhook will create the transaction only on success

    return NextResponse.json({
      success: true,
      paymentIntentId,
      qrImageUrl,
      expiresAt: qr?.expires_at || null,
      hostedInstructionsUrl: qr?.hosted_instructions_url || null,
    });
  } catch (error: any) {
    console.error("Stripe PromptPay create error:", error);
    return NextResponse.json({ error: error?.message || "Internal Server Error" }, { status: 500 });
  }
}
