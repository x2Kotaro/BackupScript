import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";

export const runtime = "nodejs";

export async function GET(req: Request) {
    const session = await getServerSession(authOptions);
    if (!session || !session.user) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const { searchParams } = new URL(req.url);
    const paymentIntentId = searchParams.get("paymentIntentId");

    if (!paymentIntentId) {
        return NextResponse.json({ error: "Missing paymentIntentId" }, { status: 400 });
    }

    try {
        const txDetail = `[Stripe PromptPay] ${paymentIntentId}`;
        const transaction = await prisma.transaction.findFirst({
            where: {
                detail: txDetail,
                status: "success",
                type: "topup",
            },
        });

        if (transaction) {
            return NextResponse.json({ success: true, status: "success", amount: transaction.amount });
        }

        return NextResponse.json({ success: true, status: "pending" });
    } catch (error: any) {
        console.error("Status check error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
