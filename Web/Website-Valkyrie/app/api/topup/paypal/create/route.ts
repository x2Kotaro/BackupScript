import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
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
        throw new Error(data?.error_description || "Failed to get PayPal access token");
    }

    return data.access_token as string;
}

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

        // PayPal uses USD, so we convert THB to USD using a provided rate or a default
        const exchangeRate = Number(process.env.THB_TO_USD_RATE) || 0.028;
        const amountUSD = Math.max(1, Math.round(amount * exchangeRate * 100) / 100);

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

        const origin =
            req.headers.get("origin") ||
            req.headers.get("referer")?.replace(/\/[^/]*$/, "") ||
            process.env.NEXTAUTH_URL ||
            "http://localhost:3000";

        const accessToken = await getPaypalAccessToken();

        const orderRes = await fetch(`${PAYPAL_API_BASE}/v2/checkout/orders`, {
            method: "POST",
            headers: {
                Authorization: `Bearer ${accessToken}`,
                "Content-Type": "application/json",
            },
            body: JSON.stringify({
                intent: "CAPTURE",
                purchase_units: [
                    {
                        amount: {
                            currency_code: "USD",
                            value: amountUSD.toFixed(2),
                        },
                        description: `Top up ${amount} THB`,
                        custom_id: user.id,
                    },
                ],
                application_context: {
                    brand_name: "PhoenixZone",
                    landing_page: "NO_PREFERENCE",
                    user_action: "PAY_NOW",
                    return_url: `${origin}/api/topup/paypal/capture?userId=${user.id}&amountTHB=${amount}`,
                    cancel_url: `${origin}/topup?status=cancel`,
                },
            }),
        });

        const order = await orderRes.json().catch(() => ({}));
        if (!orderRes.ok || !order.id) {
            throw new Error(order?.message || "Failed to create PayPal order");
        }

        const approveUrl = order.links?.find((l: any) => l.rel === "approve")?.href;
        if (!approveUrl) {
            throw new Error("PayPal did not return approval URL");
        }

        // Create pending transaction
        await prisma.transaction.create({
            data: {
                userId: user.id,
                type: "topup",
                amount,
                detail: `[PayPal] ${order.id}`,
                status: "pending",
            },
        });

        return NextResponse.json({
            success: true,
            approveUrl,
            orderId: order.id,
            amountUSD: amountUSD.toFixed(2),
        });
    } catch (error: any) {
        console.error("PayPal create error:", error);
        return NextResponse.json({ error: error?.message || "Internal Server Error" }, { status: 500 });
    }
}
