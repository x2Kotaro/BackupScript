import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";

export async function GET() {
    const session = await getServerSession(authOptions);

    const denied = guardAdmin(session, "dashboard");
    if (denied) return denied;

    try {
        const db = prisma as any;
        const startOfMonth = new Date();
        startOfMonth.setDate(1);
        startOfMonth.setHours(0, 0, 0, 0);

        const startOfLastMonth = new Date(startOfMonth);
        startOfLastMonth.setMonth(startOfLastMonth.getMonth() - 1);
        const endOfLastMonth = new Date(startOfMonth);
        endOfLastMonth.setMilliseconds(-1);

        const threeMonthsAgo = new Date();
        threeMonthsAgo.setMonth(threeMonthsAgo.getMonth() - 2);
        threeMonthsAgo.setDate(1);
        threeMonthsAgo.setHours(0, 0, 0, 0);

        let totalUserBalanceSum, monthlyIncomeSum, monthlyExpensesSum, lastMonthIncomeSum, lastMonthExpensesSum, summary3MIncomeSum, summary3MExpenseSum;
        let overallIncomeSum, overallExpenseSum;

        try {
            // Check if models exist
            if (!db.transaction || !db.expense) throw new Error("Models missing");

            const overallIncomeRes = await db.transaction.aggregate({
                where: { status: "success", type: "topup" },
                _sum: { amount: true }
            });
            overallIncomeSum = overallIncomeRes._sum.amount || 0;

            const overallExpenseRes = await db.expense.aggregate({
                _sum: { amount: true }
            });
            overallExpenseSum = overallExpenseRes._sum.amount || 0;

            const monthlyIncomeRes = await db.transaction.aggregate({
                where: { status: "success", type: "topup", createdAt: { gte: startOfMonth } },
                _sum: { amount: true }
            });
            monthlyIncomeSum = monthlyIncomeRes._sum.amount || 0;

            const monthlyExpensesRes = await db.expense.aggregate({
                where: { date: { gte: startOfMonth } },
                _sum: { amount: true }
            });
            monthlyExpensesSum = monthlyExpensesRes._sum.amount || 0;

            const lastMonthIncomeRes = await db.transaction.aggregate({
                where: { status: "success", type: "topup", createdAt: { gte: startOfLastMonth, lte: endOfLastMonth } },
                _sum: { amount: true }
            });
            lastMonthIncomeSum = lastMonthIncomeRes._sum.amount || 0;

            const lastMonthExpensesRes = await db.expense.aggregate({
                where: { date: { gte: startOfLastMonth, lte: endOfLastMonth } },
                _sum: { amount: true }
            });
            lastMonthExpensesSum = lastMonthExpensesRes._sum.amount || 0;

            const summary3MIncomeRes = await db.transaction.aggregate({
                where: { status: "success", type: "topup", createdAt: { gte: threeMonthsAgo } },
                _sum: { amount: true }
            });
            summary3MIncomeSum = summary3MIncomeRes._sum.amount || 0;

            const summary3MExpenseRes = await db.expense.aggregate({
                where: { date: { gte: threeMonthsAgo } },
                _sum: { amount: true }
            });
            summary3MExpenseSum = summary3MExpenseRes._sum.amount || 0;

        } catch (err) {
            console.log("Stats API: Falling back to Raw SQL");

            const oIncomeRes: any = await prisma.$queryRaw`SELECT SUM(amount) as sum FROM "Transaction" WHERE status = 'success' AND type = 'topup'`;
            overallIncomeSum = Number(oIncomeRes[0]?.sum || 0);

            const oExpenseRes: any = await prisma.$queryRaw`SELECT SUM(amount) as sum FROM "Expense"`;
            overallExpenseSum = Number(oExpenseRes[0]?.sum || 0);

            const mIncomeRes: any = await prisma.$queryRaw`SELECT SUM(amount) as sum FROM "Transaction" WHERE status = 'success' AND type = 'topup' AND "createdAt" >= ${startOfMonth}`;
            monthlyIncomeSum = Number(mIncomeRes[0]?.sum || 0);

            const mExpenseRes: any = await prisma.$queryRaw`SELECT SUM(amount) as sum FROM "Expense" WHERE date >= ${startOfMonth}`;
            monthlyExpensesSum = Number(mExpenseRes[0]?.sum || 0);

            const lMonthIncomeRes: any = await prisma.$queryRaw`SELECT SUM(amount) as sum FROM "Transaction" WHERE status = 'success' AND type = 'topup' AND "createdAt" >= ${startOfLastMonth} AND "createdAt" <= ${endOfLastMonth}`;
            lastMonthIncomeSum = Number(lMonthIncomeRes[0]?.sum || 0);

            const lMonthExpenseRes: any = await prisma.$queryRaw`SELECT SUM(amount) as sum FROM "Expense" WHERE date >= ${startOfLastMonth} AND date <= ${endOfLastMonth}`;
            lastMonthExpensesSum = Number(lMonthExpenseRes[0]?.sum || 0);

            const s3MIncomeRes: any = await prisma.$queryRaw`SELECT SUM(amount) as sum FROM "Transaction" WHERE status = 'success' AND type = 'topup' AND "createdAt" >= ${threeMonthsAgo}`;
            summary3MIncomeSum = Number(s3MIncomeRes[0]?.sum || 0);

            const s3MExpenseRes: any = await prisma.$queryRaw`SELECT SUM(amount) as sum FROM "Expense" WHERE date >= ${threeMonthsAgo}`;
            summary3MExpenseSum = Number(s3MExpenseRes[0]?.sum || 0);
        }

        const incomeGrowth = lastMonthIncomeSum
            ? (monthlyIncomeSum - lastMonthIncomeSum) / lastMonthIncomeSum * 100
            : 0;

        const expenseGrowth = lastMonthExpensesSum
            ? (monthlyExpensesSum - lastMonthExpensesSum) / lastMonthExpensesSum * 100
            : 0;

        // Current Balance = Overall Income - Overall Expense
        const currentBalance = overallIncomeSum - overallExpenseSum;
        const currentProfit = monthlyIncomeSum - monthlyExpensesSum;

        return NextResponse.json({
            balance: currentBalance,
            overallIncome: overallIncomeSum,
            overallExpense: overallExpenseSum,
            monthlyIncome: monthlyIncomeSum,
            monthlyExpenses: monthlyExpensesSum,
            netProfit: currentProfit,
            incomeGrowth: incomeGrowth.toFixed(1),
            expenseGrowth: expenseGrowth.toFixed(1),
            summary3M: {
                income: summary3MIncomeSum,
                expense: summary3MExpenseSum,
                profit: summary3MIncomeSum - summary3MExpenseSum
            }
        });
    } catch (error) {
        console.error("Dashboard Stats Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
