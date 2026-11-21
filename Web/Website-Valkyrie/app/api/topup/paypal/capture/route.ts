import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";

export const runtime = "nodejs";

const PAYPAL_API_BASE =
    process.env.PAYPAL_MODE === "live"
        ? "https://api-m.paypal.com"
        : "https://api-m.sandbox.paypal.com";

async function getPaypalAccessToken() {
    const clientId = process.env.PAYPAL_CLIENT_ID;
    const clientSecret = process.env.PAYPAL_CLIENT_SECRET;

    if (!clientId || !clientSecret) {
        throw new Error("PAYPAL_CLIENT_ID or PAYPAL_CLIENT_SECRET is missing");
    }

    const auth = Buffer.from(`${clientId}:${clientSecret}`).toString("base64");

    const res = await fetch(`${PAYPAL_API_BASE}/v1/oauth2/token`, {
        method: "POST",
        headers: {
            Authorization: `Basic ${auth}`,
            "Content-Type": "application/x-www-form-urlencoded",
        },
        body: "grant_type=client_credentials",
    });

    const data = await res.json().catch(() => ({}));
    if (!res.ok || !data.access_token) {
        throw new Error("Failed to get PayPal access token");
    }

    return data.access_token as string;
}

export async function GET(req: Request) {
    const url = new URL(req.url);
    const token = url.searchParams.get("token"); // PayPal passes this as 'token'
    const userId = url.searchParams.get("userId");
    const amountTHB = Number(url.searchParams.get("amountTHB") || 0);

    if (!token || !userId) {
        return NextResponse.redirect(new URL("/topup?status=error&msg=missing_params", req.url));
    }

    try {
        const accessToken = await getPaypalAccessToken();

        // Capture the payment
        const captureRes = await fetch(`${PAYPAL_API_BASE}/v2/checkout/orders/${token}/capture`, {
            method: "POST",
            headers: {
                Authorization: `Bearer ${accessToken}`,
                "Content-Type": "application/json",
            },
        });

        const captureData = await captureRes.json().catch(() => ({}));
        const captureStatus = captureData?.status;

        if (captureStatus !== "COMPLETED") {
            // Mark as failed
            await prisma.transaction.updateMany({
                where: { detail: `[PayPal] ${token}`, type: "topup", status: "pending" },
                data: { status: "failed" },
            });

            const origin = process.env.NEXTAUTH_URL || "http://localhost:3000";
            return NextResponse.redirect(new URL("/topup?status=error&msg=payment_not_completed", origin));
        }

        // Payment succeeded: update balance and transaction
        const txDetail = `[PayPal] ${token}`;
        const amountToCredit = amountTHB > 0 ? amountTHB : 0;

        await prisma.$transaction(async (tx) => {
            const pending = await tx.transaction.findFirst({
                where: { detail: txDetail, type: "topup", status: "pending" },
                orderBy: { createdAt: "desc" },
            });

            if (!pending) {
                return;
            }

            const creditAmount = amountToCredit || pending.amount;

            await tx.user.update({
                where: { id: pending.userId },
                data: { balance: { increment: creditAmount } },
            });

            await tx.transaction.update({
                where: { id: pending.id },
                data: { status: "success", amount: creditAmount },
            });

            await tx.activity.create({
                data: {
                    userId: pending.userId,
                    action: "Topup",
                    details: `PayPal +${creditAmount} THB`,
                },
            });
        });

        const origin = process.env.NEXTAUTH_URL || "http://localhost:3000";
        return NextResponse.redirect(new URL(`/topup?status=success&amount=${amountToCredit}`, origin));
    } catch (error: any) {
        console.error("PayPal capture error:", error);
        const origin = process.env.NEXTAUTH_URL || "http://localhost:3000";
        return NextResponse.redirect(new URL("/topup?status=error&msg=capture_failed", origin));
    }
}
