import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";

// Only the Owner may read/change site settings.
function isOwner(session: any) {
    return !!session?.user && (session.user as any).isOwner === true;
}

// Keys the Owner can manage from the dashboard, mapped to the JSON field name.
const KEYS = {
    truemoney_phone: "truemoneyPhone",
    promptpay_id: "promptpayId",
    bank_account_name: "bankAccountName",
} as const;

type SettingKey = keyof typeof KEYS;

// GET: return all managed settings
export async function GET() {
    const session = await getServerSession(authOptions);
    if (!isOwner(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const rows = await prisma.setting.findMany({
            where: { key: { in: Object.keys(KEYS) } },
        });
        const byKey = new Map(rows.map((r) => [r.key, r.value]));

        const out: Record<string, string> = {};
        for (const [key, field] of Object.entries(KEYS)) {
            out[field] = byKey.get(key) || "";
        }
        return NextResponse.json(out);
    } catch (error) {
        console.error("Settings GET Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

function validate(key: SettingKey, value: string): string | null {
    if (key === "truemoney_phone" && !/^0\d{9}$/.test(value.replace(/[\s-]/g, ""))) {
        return "เบอร์ไม่ถูกต้อง กรุณาใส่เบอร์มือถือ 10 หลัก (เช่น 0812345678)";
    }
    if (key === "promptpay_id") {
        const d = value.replace(/[\s-]/g, "");
        // phone (10 digits) OR national/tax id (13) OR e-wallet id (15)
        if (!/^(0\d{9}|\d{13}|\d{15})$/.test(d)) {
            return "PromptPay ID ไม่ถูกต้อง (เบอร์ 10 หลัก หรือเลขบัตรประชาชน 13 หลัก)";
        }
    }
    return null;
}

// PUT: update one or more managed settings
export async function PUT(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwner(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const body = await req.json();

        // Build the list of updates from whichever fields were sent.
        const updates: { key: SettingKey; value: string }[] = [];
        for (const [key, field] of Object.entries(KEYS) as [SettingKey, string][]) {
            if (body[field] === undefined) continue;
            let value = String(body[field] ?? "").trim();
            if (key === "truemoney_phone" || key === "promptpay_id") {
                value = value.replace(/[\s-]/g, "");
            }
            const err = validate(key, value);
            if (err) return NextResponse.json({ error: err }, { status: 400 });
            updates.push({ key, value });
        }

        if (updates.length === 0) {
            return NextResponse.json({ error: "ไม่มีข้อมูลให้บันทึก" }, { status: 400 });
        }

        await prisma.$transaction(
            updates.map((u) =>
                prisma.setting.upsert({
                    where: { key: u.key },
                    update: { value: u.value },
                    create: { key: u.key, value: u.value },
                })
            )
        );

        const out: Record<string, string> = {};
        for (const u of updates) out[KEYS[u.key]] = u.value;
        return NextResponse.json({ success: true, ...out });
    } catch (error) {
        console.error("Settings PUT Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
