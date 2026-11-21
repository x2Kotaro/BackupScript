import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";

function isOwner(session: any) {
    return !!session?.user && (session.user as any).isOwner === true;
}

/** A missing RevenuePayout table used to surface as a bare 500 — say what to run instead. */
function missingTable(error: any) {
    return error?.code === "P2021" || /doesn't exist|does not exist/i.test(error?.message || "");
}

// POST: Owner records a withdrawal/payout for a staff member for a given month
export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwner(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const body = await req.json();
        const userId = String(body?.userId || "").trim();
        const discordId = String(body?.discordId || "").trim();
        const month = String(body?.month || "").trim(); // "YYYY-MM"
        const amount = Number(body?.amount);
        const note = body?.note ? String(body.note).slice(0, 300) : null;

        if (!month || !/^\d{4}-\d{2}$/.test(month)) {
            return NextResponse.json({ error: "กรุณาระบุเดือนรูปแบบ YYYY-MM" }, { status: 400 });
        }
        if (!Number.isFinite(amount) || amount <= 0) {
            return NextResponse.json({ error: "กรุณาระบุจำนวนเงินที่เบิกให้ถูกต้อง (> 0)" }, { status: 400 });
        }

        let targetUserId = userId;
        if (!targetUserId && discordId) {
            const user = await prisma.user.findUnique({ where: { discordId } });
            if (user) targetUserId = user.id;
        }

        if (!targetUserId) {
            return NextResponse.json({ error: "ไม่พบข้อมูลผู้ใช้" }, { status: 404 });
        }

        const payout = await prisma.revenuePayout.create({
            data: {
                userId: targetUserId,
                month,
                amount: Math.round(amount * 100) / 100,
                note: note || "เบิกเงินส่วนแบ่ง",
            },
        });

        return NextResponse.json({ success: true, payout });
    } catch (error: any) {
        console.error("RevenuePayout POST Error:", error);
        if (missingTable(error)) {
            return NextResponse.json(
                { error: "ยังไม่ได้สร้างตาราง RevenuePayout — รัน `node scripts/create-revenue-payout-table.mjs` ก่อน" },
                { status: 503 }
            );
        }
        if (error?.code === "P2003") {
            return NextResponse.json({ error: "ไม่พบข้อมูลผู้ใช้" }, { status: 404 });
        }
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

// DELETE: Owner deletes/cancels a withdrawal record
export async function DELETE(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwner(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const { searchParams } = new URL(req.url);
        const id = (searchParams.get("id") || "").trim();
        if (!id) {
            return NextResponse.json({ error: "กรุณาระบุ ID รายการเบิกเงิน" }, { status: 400 });
        }

        await prisma.revenuePayout.delete({ where: { id } });
        return NextResponse.json({ success: true });
    } catch (error: any) {
        console.error("RevenuePayout DELETE Error:", error);
        if (missingTable(error)) {
            return NextResponse.json(
                { error: "ยังไม่ได้สร้างตาราง RevenuePayout — รัน `node scripts/create-revenue-payout-table.mjs` ก่อน" },
                { status: 503 }
            );
        }
        if (error?.code === "P2025") {
            return NextResponse.json({ error: "ไม่พบรายการเบิกเงินนี้" }, { status: 404 });
        }
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
