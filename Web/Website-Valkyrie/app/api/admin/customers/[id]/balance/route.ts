import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { isOwnerSession } from "@/lib/permissions";
import { clientIp } from "@/lib/client-ip";
import { sendFounderAlert } from "@/lib/email";
import { applyBalanceChange, BALANCE_MODES, describeMode, MAX_BALANCE_AMOUNT } from "@/lib/balance";
import { id as readId, inputErrorMessage, isRecord, num, oneOf, optionalStr, readJson } from "@/lib/security/input";

/**
 * POST { mode: "add" | "subtract" | "set", amount, note? } — admin balance adjustment.
 *
 * - Founder (Owner): applied at once, and the Founder is emailed anyway, so a
 *   change made from a stolen Founder session is noticed straight away.
 * - Any other admin: nothing changes. A BalanceRequest is stored, the Founder
 *   is emailed who asked for what, and the response says it awaits approval
 *   (approved or rejected under /api/admin/balance-requests).
 */
export async function POST(req: Request, { params }: { params: Promise<{ id: string }> }) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "customers");
    if (denied) return denied;

    const body = await readJson(req, { maxBytes: 4_000 });
    if (!isRecord(body)) return NextResponse.json({ error: "Invalid body" }, { status: 400 });

    let userId: string;
    let mode: (typeof BALANCE_MODES)[number];
    let amount: number;
    let note: string | null;
    try {
        userId = readId((await params).id, "id");
        mode = body.mode === undefined ? "add" : oneOf(body.mode, "mode", BALANCE_MODES);
        amount = Math.round(num(body.amount, "amount", { min: 0, max: MAX_BALANCE_AMOUNT }) * 100) / 100;
        note = optionalStr(body.note, "note", { max: 200 });
    } catch (error) {
        const message = inputErrorMessage(error);
        if (message) return NextResponse.json({ error: message }, { status: 400 });
        throw error;
    }
    if (mode !== "set" && amount === 0) return NextResponse.json({ error: "Invalid amount" }, { status: 400 });

    const admin = (session as any).user;
    const adminName: string = admin?.name || admin?.email || "admin";
    const adminDiscordId: string = admin?.discordId || "-";
    const isFounder = isOwnerSession(session);

    const customer = await prisma.user.findUnique({
        where: { id: userId },
        select: { name: true, discordId: true, balance: true },
    });
    if (!customer) return NextResponse.json({ error: "User not found" }, { status: 404 });

    const ip = clientIp(req.headers, "unknown");
    const device = (req.headers.get("user-agent") || "unknown").slice(0, 160);
    const dashboardUrl = `${(process.env.NEXTAUTH_URL || "").replace(/\/$/, "")}/dashboard`;
    const who: [string, unknown][] = [
        ["ลูกค้า (Customer)", `${customer.name || "-"} (Discord ${customer.discordId})`],
        ["รายการ (Change)", describeMode(mode, amount)],
        ["หมายเหตุ (Note)", note || "-"],
        ["ผู้ทำรายการ (By)", `${adminName} (Discord ${adminDiscordId})`],
        ["IP", ip],
        ["อุปกรณ์ (Device)", device],
        ["เวลา (Time)", new Date().toLocaleString("th-TH", { timeZone: "Asia/Bangkok" })],
    ];

    if (!isFounder) {
        // Not the Founder: record the request only. The balance is untouched
        // until the Founder approves it.
        const request = await prisma.balanceRequest.create({
            data: { userId, mode, amount, note, requestedBy: adminDiscordId, requestedByName: adminName },
        });
        await sendFounderAlert(
            `[รออนุมัติ] ${adminName} ขอแก้ยอดเงิน ${describeMode(mode, amount)}`,
            "มีแอดมินขอแก้ยอดเงินลูกค้า — รอ Founder อนุมัติ",
            [...who, ["ยอดปัจจุบัน (Current)", `${customer.balance} THB`], ["รหัสคำขอ (Request)", request.id]],
            `ถ้าคุณไม่รู้จักรายการนี้ อาจมีคนเข้าบัญชีแอดมินได้ — ปฏิเสธคำขอและเตะ session ของแอดมินคนนี้ที่ ${dashboardUrl}`,
        );
        return NextResponse.json(
            { ok: true, pending: true, requestId: request.id, message: "รออนุมัติจาก Founder (Awaiting Founder approval)" },
            { status: 202 },
        );
    }

    try {
        const result = await prisma.$transaction((tx) =>
            applyBalanceChange(tx, { userId, mode, amount, note, actorName: adminName }));
        if (!result.ok) {
            return NextResponse.json({ error: result.error }, { status: result.error === "User not found" ? 404 : 400 });
        }

        await sendFounderAlert(
            `[แจ้งเตือน] แก้ยอดเงินโดยบัญชี Founder ${describeMode(mode, amount)}`,
            "บัญชี Founder แก้ยอดเงินลูกค้า (มีผลแล้ว)",
            [...who, ["ยอดเดิม → ยอดใหม่", `${result.before} → ${result.balance} THB`]],
            "ถ้าไม่ใช่คุณทำ ให้เปลี่ยนรหัส Discord, เตะทุก session ในหน้า Settings และตรวจสอบรายการนี้ทันที",
        );

        return NextResponse.json({ ok: true, before: result.before, balance: result.balance, change: result.change });
    } catch (error) {
        console.error("Balance adjust error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
