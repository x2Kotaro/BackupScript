import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);

    const denied = guardAdmin(session, "finance");
    if (denied) return denied;

    try {
        const body = await req.json();
        const { type, amount, category, detail, date } = body;

        const parsedAmount = parseFloat(amount);
        if (isNaN(parsedAmount)) {
            return NextResponse.json({ error: "กรุณาระบุจำนวนเงินให้ถูกต้อง (Invalid amount)" }, { status: 400 });
        }

        const db = prisma as any;
        const entryDate = date ? new Date(date) : new Date();
        const now = new Date();

        if (type === "expense") {
            try {
                // Try standard Prisma first
                if (db.expense) {
                    const expense = await db.expense.create({
                        data: {
                            category: category || "other",
                            amount: parsedAmount,
                            description: detail,
                            date: entryDate
                        }
                    });
                    return NextResponse.json({ success: true, data: expense });
                }
                throw new Error("Prisma model 'expense' missing");
            } catch (err) {
                console.log("Prisma model missing or error, falling back to Raw SQL for Expense");
                // Raw SQL Fallback for Expense
                const id = `cl${Math.random().toString(36).substr(2, 9)}`; // simple cuid-like id
                await prisma.$executeRaw`
                    INSERT INTO "Expense" (id, category, amount, description, date, "createdAt")
                    VALUES (${id}, ${category || "other"}, ${parsedAmount}, ${detail}, ${entryDate}, ${now})
                `;
                return NextResponse.json({ success: true, message: "Saved via Raw SQL" });
            }
        } else if (type === "income" || type === "topup") {
            const discordId = (session!.user as any).discordId;
            if (!discordId) {
                return NextResponse.json({ error: "ไม่พบข้อมูล Discord ID ของคุณใน Session" }, { status: 400 });
            }

            // Get user (User model should exist as it was there from the start)
            let user = await prisma.user.findUnique({ where: { discordId } });
            if (!user) {
                user = await prisma.user.create({
                    data: {
                        discordId,
                        name: session!.user?.name || "Admin",
                        email: session!.user?.email || "",
                        role: "admin",
                        balance: 0
                    }
                });
            }

            try {
                // Try standard Prisma first
                if (db.transaction) {
                    const transaction = await db.transaction.create({
                        data: {
                            userId: user.id,
                            type: "topup",
                            amount: parsedAmount,
                            detail: category ? `[${category}] ${detail || ''}` : detail,
                            status: "success",
                            createdAt: entryDate
                        }
                    });

                    // Balance update removed per user request

                    return NextResponse.json({ success: true, data: transaction });
                }
                throw new Error("Prisma model 'transaction' missing");
            } catch (err) {
                console.log("Prisma model missing or error, falling back to Raw SQL for Transaction");
                // Raw SQL Fallback for Transaction
                const id = `cl${Math.random().toString(36).substr(2, 9)}`;
                await prisma.$executeRaw`
                    INSERT INTO "Transaction" (id, "userId", type, amount, detail, status, "createdAt")
                    VALUES (${id}, ${user.id}, 'topup', ${parsedAmount}, ${category ? `[${category}] ${detail || ''}` : detail}, 'success', ${entryDate})
                `;

                // Balance update removed per user request

                return NextResponse.json({ success: true, message: "Saved via Raw SQL" });
            }
        }

        return NextResponse.json({ error: "ประเภทรายการไม่ถูกต้อง" }, { status: 400 });
    } catch (error: any) {
        console.error("Finance API Final Error:", error);
        return NextResponse.json({ error: `เกิดข้อผิดพลาดรุนแรง: ${error?.message || "Internal Server Error"}` }, { status: 500 });
    }
}

export async function GET() {
    const session = await getServerSession(authOptions);

    const denied = guardAdmin(session, "finance");
    if (denied) return denied;

    try {
        const db = prisma as any;
        let transactions, expenses;

        try {
            if (db.transaction && db.expense) {
                // Income = money entering the business, i.e. top-ups only.
                // Purchases just move a user's existing balance into a key, so
                // counting them here would report the same baht twice.
                transactions = await db.transaction.findMany({
                    where: { type: 'topup' },
                    orderBy: { createdAt: 'desc' },
                    take: 50,
                    include: { user: { select: { name: true, discordId: true, image: true } } }
                });
                expenses = await db.expense.findMany({
                    orderBy: { date: 'desc' },
                    take: 50
                });
            } else {
                throw new Error("Models missing");
            }
        } catch (err) {
            console.log("Falling back to Raw SQL for GET");
            // Raw SQL for Transactions with User Join
            transactions = await prisma.$queryRaw`
                SELECT t.*, u.name as "userName", u."discordId" as "userDiscordId", u.image as "userImage"
                FROM "Transaction" t
                LEFT JOIN "User" u ON t."userId" = u.id
                WHERE t.type = 'topup'
                ORDER BY t."createdAt" DESC
                LIMIT 50
            `;
            // Map raw results to match expected structure
            transactions = (transactions as any[]).map(t => ({
                ...t,
                user: { name: t.userName, discordId: t.userDiscordId, image: t.userImage }
            }));

            expenses = await prisma.$queryRaw`
                SELECT * FROM "Expense" ORDER BY date DESC LIMIT 50
            `;
        }

        return NextResponse.json({ transactions, expenses });
    } catch (error) {
        console.error("Finance GET Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
