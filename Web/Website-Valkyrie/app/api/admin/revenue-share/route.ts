import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";

// Profit sharing: each staff member holds a percent of the monthly payout base.
// Owner sees every slice; an admin only ever sees their own.

const BASE_SETTING_KEY = "revenue_share_base"; // "net" (income - expense) | "gross" (income)

function isOwner(session: any) {
    return !!session?.user && (session.user as any).isOwner === true;
}

function isAdmin(session: any) {
    return !!session?.user && (session.user as any).isAdmin === true;
}

/** "2026-07" -> [1 Jul 00:00, 1 Aug 00:00). Falls back to the current month. */
function monthRange(month?: string | null) {
    const now = new Date();
    let year = now.getFullYear();
    let monthIndex = now.getMonth();

    if (month && /^\d{4}-\d{2}$/.test(month)) {
        const [y, m] = month.split("-").map(Number);
        if (m >= 1 && m <= 12) {
            year = y;
            monthIndex = m - 1;
        }
    }

    const start = new Date(year, monthIndex, 1, 0, 0, 0, 0);
    const end = new Date(year, monthIndex + 1, 1, 0, 0, 0, 0);
    const key = `${year}-${String(monthIndex + 1).padStart(2, "0")}`;
    return { start, end, key };
}

/** Income = successful top-ups. Expenses come from the Expense ledger. */
async function periodTotals(start: Date, end: Date) {
    const [incomeRes, expenseRes] = await Promise.all([
        prisma.transaction.aggregate({
            where: { status: "success", type: "topup", createdAt: { gte: start, lt: end } },
            _sum: { amount: true },
        }),
        prisma.expense.aggregate({
            where: { date: { gte: start, lt: end } },
            _sum: { amount: true },
        }),
    ]);

    const income = incomeRes._sum.amount || 0;
    const expense = expenseRes._sum.amount || 0;
    return { income, expense, profit: income - expense };
}

async function getBaseMode(): Promise<"net" | "gross"> {
    const setting = await prisma.setting.findUnique({ where: { key: BASE_SETTING_KEY } });
    return setting?.value === "gross" ? "gross" : "net";
}

function payoutBase(totals: { income: number; profit: number }, mode: "net" | "gross") {
    // A negative month pays nobody rather than billing staff for the loss.
    return Math.max(0, mode === "gross" ? totals.income : totals.profit);
}

function round2(n: number) {
    return Math.round(n * 100) / 100;
}

// GET ?month=YYYY-MM&history=6
export async function GET(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "finance");
    if (denied) return denied;

    try {
        const { searchParams } = new URL(req.url);
        const { start, end, key } = monthRange(searchParams.get("month"));
        const historyMonths = Math.min(12, Math.max(0, Number(searchParams.get("history") || 6)));

        const [totals, baseMode] = await Promise.all([periodTotals(start, end), getBaseMode()]);
        const base = payoutBase(totals, baseMode);

        const owner = isOwner(session);
        const discordId = (session!.user as any).discordId as string | undefined;

        const shares = await prisma.revenueShare.findMany({
            orderBy: { percent: "desc" },
            include: {
                user: { select: { id: true, discordId: true, name: true, image: true, role: true } },
            },
        });

        // Payout history for whoever is asking — the owner gets company totals too.
        const myPercent = shares.find((s) => s.user?.discordId === discordId)?.percent || 0;
        const ranges = Array.from({ length: historyMonths }, (_, i) => {
            const d = new Date(start.getFullYear(), start.getMonth() - (historyMonths - 1 - i), 1);
            return monthRange(`${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}`);
        });
        const history = (await Promise.all(ranges.map((r) => periodTotals(r.start, r.end)))).map((t, i) => {
            const b = payoutBase(t, baseMode);
            return {
                month: ranges[i].key,
                base: round2(b),
                income: owner ? round2(t.income) : undefined,
                expense: owner ? round2(t.expense) : undefined,
                myPayout: round2((b * myPercent) / 100),
            };
        });

        let monthPayouts: any[] = [];
        try {
            monthPayouts = await prisma.revenuePayout.findMany({
                where: { month: key },
                orderBy: { createdAt: "desc" },
            });
        } catch (e: any) {
            // Don't fail the whole page over payouts, but leave a trace — a silent
            // [] here is what made a missing RevenuePayout table so hard to spot.
            console.error("RevenueShare GET: revenuePayout lookup failed:", e?.code, e?.message);
            monthPayouts = [];
        }

        const rows = shares.map((s) => {
            const grossPayout = round2((base * s.percent) / 100);
            const userPayouts = monthPayouts.filter((p) => p.userId === s.userId);
            const totalWithdrawn = round2(userPayouts.reduce((sum, p) => sum + p.amount, 0));
            const remainingPayout = Math.max(0, round2(grossPayout - totalWithdrawn));

            return {
                id: s.id,
                userId: s.userId,
                discordId: s.user?.discordId || "",
                name: s.user?.name || s.user?.discordId || "Unknown",
                image: s.user?.image || null,
                role: s.user?.role || "user",
                percent: s.percent,
                note: s.note,
                grossPayout,
                payout: remainingPayout,
                totalWithdrawn,
                remainingPayout,
                payouts: userPayouts,
            };
        });

        const allocated = rows.reduce((sum, r) => sum + r.percent, 0);

        if (!owner) {
            // An admin only gets their own slice back — no roster, no totals of others.
            const mine = rows.find((r) => r.discordId === discordId) || null;
            return NextResponse.json({
                scope: "self",
                month: key,
                baseMode,
                base: round2(base),
                share: mine,
                history,
            });
        }

        return NextResponse.json({
            scope: "all",
            month: key,
            baseMode,
            base: round2(base),
            income: round2(totals.income),
            expense: round2(totals.expense),
            profit: round2(totals.profit),
            allocatedPercent: round2(allocated),
            unallocatedPercent: round2(100 - allocated),
            unallocatedAmount: round2((base * Math.max(0, 100 - allocated)) / 100),
            shares: rows,
            history,
        });
    } catch (error: any) {
        console.error("RevenueShare GET Error:", error);
        if (error?.code === "P2021" || /doesn't exist|does not exist/i.test(error?.message || "")) {
            return NextResponse.json(
                { error: "ยังไม่ได้สร้างตาราง RevenueShare — รัน `npx prisma db push` ก่อน" },
                { status: 503 }
            );
        }
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

// PUT: owner sets a member's percent  { discordId, percent, note? }
export async function PUT(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwner(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const body = await req.json();
        const discordId = String(body?.discordId || "").trim();
        const percent = Number(body?.percent);
        const note = body?.note ? String(body.note).slice(0, 200) : null;

        if (!discordId) {
            return NextResponse.json({ error: "กรุณาระบุ Discord ID" }, { status: 400 });
        }
        if (!Number.isFinite(percent) || percent < 0 || percent > 100) {
            return NextResponse.json({ error: "เปอร์เซ็นต์ต้องอยู่ระหว่าง 0 - 100" }, { status: 400 });
        }

        const user = await prisma.user.findUnique({ where: { discordId } });
        if (!user) {
            return NextResponse.json(
                { error: "ไม่พบผู้ใช้นี้ (ต้องเคย login เข้าเว็บอย่างน้อย 1 ครั้ง)" },
                { status: 404 }
            );
        }

        // Everyone else's slices plus this one may not exceed the whole pie.
        const others = await prisma.revenueShare.findMany({ where: { NOT: { userId: user.id } } });
        const othersTotal = others.reduce((sum, s) => sum + s.percent, 0);
        if (othersTotal + percent > 100.0001) {
            return NextResponse.json(
                { error: `รวมกันเกิน 100% (คนอื่นถือรวม ${round2(othersTotal)}% เหลือได้อีก ${round2(100 - othersTotal)}%)` },
                { status: 400 }
            );
        }

        const saved = await prisma.revenueShare.upsert({
            where: { userId: user.id },
            update: { percent, note },
            create: { userId: user.id, percent, note },
        });

        return NextResponse.json({ success: true, share: { ...saved, discordId } });
    } catch (error: any) {
        console.error("RevenueShare PUT Error:", error);
        if (error?.code === "P2021" || /doesn't exist|does not exist/i.test(error?.message || "")) {
            return NextResponse.json(
                { error: "ยังไม่ได้สร้างตาราง RevenueShare — รัน `npx prisma db push` ก่อน" },
                { status: 503 }
            );
        }
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

// PATCH: owner switches what the percentages are taken from  { baseMode: "net" | "gross" }
export async function PATCH(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwner(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const body = await req.json();
        const baseMode = body?.baseMode === "gross" ? "gross" : "net";

        await prisma.setting.upsert({
            where: { key: BASE_SETTING_KEY },
            update: { value: baseMode },
            create: { key: BASE_SETTING_KEY, value: baseMode },
        });

        return NextResponse.json({ success: true, baseMode });
    } catch (error) {
        console.error("RevenueShare PATCH Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

// DELETE ?discordId=... : owner removes a member's slice
export async function DELETE(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwner(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const { searchParams } = new URL(req.url);
        const discordId = (searchParams.get("discordId") || "").trim();
        if (!discordId) {
            return NextResponse.json({ error: "กรุณาระบุ Discord ID" }, { status: 400 });
        }

        const user = await prisma.user.findUnique({ where: { discordId } });
        if (!user) {
            return NextResponse.json({ error: "ไม่พบผู้ใช้นี้" }, { status: 404 });
        }

        await prisma.revenueShare.deleteMany({ where: { userId: user.id } });
        return NextResponse.json({ success: true });
    } catch (error) {
        console.error("RevenueShare DELETE Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
