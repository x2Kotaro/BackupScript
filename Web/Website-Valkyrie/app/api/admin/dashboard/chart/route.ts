import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { startOfDay, startOfMonth, subMonths, eachDayOfInterval, format } from "date-fns";

export async function GET() {
    const session = await getServerSession(authOptions);

    const denied = guardAdmin(session, "dashboard");
    if (denied) return denied;

    try {
        const now = new Date();
        const startOfCurrentMonth = startOfMonth(now);
        const startOfThreeMonthsAgo = startOfMonth(subMonths(now, 2));

        const db = prisma as any;
        let incomes, expenses;

        try {
            if (!db.transaction || !db.expense) throw new Error("Models missing");

            incomes = await db.transaction.findMany({
                where: { status: "success", type: "topup", createdAt: { gte: startOfThreeMonthsAgo } },
                select: { amount: true, createdAt: true }
            });

            expenses = await db.expense.findMany({
                where: { date: { gte: startOfThreeMonthsAgo } },
                select: { amount: true, date: true }
            });
        } catch (err) {
            console.log("Chart API: Falling back to Raw SQL");
            incomes = await prisma.$queryRaw`SELECT amount, "createdAt" FROM "Transaction" WHERE status = 'success' AND type = 'topup' AND "createdAt" >= ${startOfThreeMonthsAgo}`;
            expenses = await prisma.$queryRaw`SELECT amount, date FROM "Expense" WHERE date >= ${startOfThreeMonthsAgo}`;
        }

        // Generate data for current month display
        const daysInMonth = eachDayOfInterval({
            start: startOfCurrentMonth,
            end: now
        });

        const chartData = daysInMonth.map(day => {
            const dateStr = format(day, "dd MMM");
            const dayKey = format(day, "yyyy-MM-dd");

            const dayIncome = (incomes as any[])
                .filter((i: any) => format(new Date(i.createdAt), "yyyy-MM-dd") === dayKey)
                .reduce((sum: number, i: any) => sum + Number(i.amount), 0);

            const dayExpense = (expenses as any[])
                .filter((e: any) => format(new Date(e.date), "yyyy-MM-dd") === dayKey)
                .reduce((sum: number, e: any) => sum + Number(e.amount), 0);

            return {
                name: dateStr,
                income: dayIncome,
                expense: dayExpense
            };
        });

        const totalIncome3M = (incomes as any[]).reduce((sum: number, i: any) => sum + Number(i.amount), 0);
        const totalExpense3M = (expenses as any[]).reduce((sum: number, e: any) => sum + Number(e.amount), 0);

        return NextResponse.json({
            chartData,
            summary3M: {
                income: totalIncome3M,
                expense: totalExpense3M,
                profit: totalIncome3M - totalExpense3M
            }
        });
    } catch (error) {
        console.error("Dashboard Chart Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
