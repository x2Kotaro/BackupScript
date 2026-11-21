import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { getStripeSecretKey } from "@/lib/stripe";

export const runtime = "nodejs";

async function stripePostJSON(path: string, body: Record<string, any>) {
    const secretKey = getStripeSecretKey();
    const params = new URLSearchParams();

    function flatten(obj: any, prefix = "") {
        for (const key of Object.keys(obj)) {
            const fullKey = prefix ? `${prefix}[${key}]` : key;
            if (Array.isArray(obj[key])) {
                obj[key].forEach((v: any, i: number) => {
                    if (typeof v === "object" && v !== null) {
                        flatten(v, `${fullKey}[${i}]`);
                    } else {
                        params.append(`${fullKey}[${i}]`, String(v));
                    }
                });
            } else if (typeof obj[key] === "object" && obj[key] !== null) {
                flatten(obj[key], fullKey);
            } else {
                params.set(fullKey, String(obj[key]));
            }
        }
    }

    flatten(body);

    const res = await fetch(`https://api.stripe.com/v1${path}`, {
        method: "POST",
        headers: {
            Authorization: `Bearer ${secretKey}`,
            "Content-Type": "application/x-www-form-urlencoded",
        },
        body: params.toString(),
    });

    const data = await res.json().catch(() => ({}));
    if (!res.ok) {
        throw new Error(data?.error?.message || "Stripe API request failed");
    }
    return data as Record<string, any>;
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

        // Determine the base URL for success/cancel redirects
        const origin =
            req.headers.get("origin") ||
            req.headers.get("referer")?.replace(/\/[^/]*$/, "") ||
            process.env.NEXTAUTH_URL ||
            "http://localhost:3000";

        const checkoutSession = await stripePostJSON("/checkout/sessions", {
            mode: "payment",
            payment_method_types: ["card"],
            line_items: [
                {
                    price_data: {
                        currency: "thb",
                        product_data: {
                            name: `เติมเงิน ${amount} บาท`,
                            description: `Top up via Card (${discordId})`,
                        },
                        unit_amount: amountSatang,
                    },
                    quantity: 1,
                },
            ],
            metadata: {
                userId: user.id,
                discordId,
                type: "card_topup",
            },
            success_url: `${origin}/topup?status=success&amount=${amount}`,
            cancel_url: `${origin}/topup?status=cancel`,
        });

        const checkoutUrl = checkoutSession?.url;
        const checkoutSessionId = checkoutSession?.id;

        if (!checkoutUrl || !checkoutSessionId) {
            return NextResponse.json({ error: "Failed to create checkout session" }, { status: 500 });
        }

        // Create pending transaction in DB
        await prisma.transaction.create({
            data: {
                userId: user.id,
                type: "topup",
                amount,
                detail: `[Stripe Card] ${checkoutSessionId}`,
                status: "pending",
            },
        });

        return NextResponse.json({
            success: true,
            checkoutUrl,
            sessionId: checkoutSessionId,
        });
    } catch (error: any) {
        console.error("Stripe Card create error:", error);
        return NextResponse.json({ error: error?.message || "Internal Server Error" }, { status: 500 });
    }
}
