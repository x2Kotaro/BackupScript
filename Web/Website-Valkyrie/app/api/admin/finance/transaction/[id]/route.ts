import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";

export async function PUT(
    req: Request,
    { params }: { params: Promise<{ id: string }> }
) {
    const { id } = await params;
    const session = await getServerSession(authOptions);

    const denied = guardAdmin(session, "finance");
    if (denied) return denied;

    try {
        const body = await req.json();
        const { amount, category, detail, date } = body;

        const parsedAmount = parseFloat(amount);
        if (isNaN(parsedAmount)) {
            return NextResponse.json({ error: "Invalid amount" }, { status: 400 });
        }

        const db = prisma as any;
        const entryDate = date ? new Date(date) : new Date();

        try {
            // Try standard Prisma first
            if (db.transaction) {
                const transaction = await db.transaction.update({
                    where: { id },
                    data: {
                        amount: parsedAmount,
                        detail: category && detail ? `[${category}] ${detail}` : detail,
                        createdAt: entryDate
                    }
                });

                return NextResponse.json({ success: true, data: transaction });
            }
            throw new Error("Prisma model 'transaction' missing");
        } catch (err) {
            console.log("Prisma model missing or error, falling back to Raw SQL for Transaction Update");
            // Raw SQL Fallback for Transaction Update
            const updateDetail = category && detail ? `[${category}] ${detail}` : detail;
            await prisma.$executeRaw`
                UPDATE Transaction 
                SET amount = ${parsedAmount}, 
                    detail = ${updateDetail}, 
                    createdAt = ${entryDate}
                WHERE id = ${id}
            `;

            return NextResponse.json({ success: true, message: "Updated via Raw SQL" });
        }
    } catch (error: any) {
        console.error("Transaction PUT Error:", error);
        return NextResponse.json({ error: `Internal Server Error: ${error?.message || "Unknown error"}` }, { status: 500 });
    }
}

export async function DELETE(
    req: Request,
    { params }: { params: Promise<{ id: string }> }
) {
    const { id } = await params;
    const session = await getServerSession(authOptions);

    const denied = guardAdmin(session, "finance");
    if (denied) return denied;

    try {
        const db = prisma as any;

        try {
            // Try standard Prisma first
            if (db.transaction) {
                // Get transaction to adjust user balance
                const transaction = await db.transaction.findUnique({
                    where: { id },
                    include: { user: true }
                });

                if (!transaction) {
                    return NextResponse.json({ error: "Transaction not found" }, { status: 404 });
                }

                // Delete transaction
                await db.transaction.delete({
                    where: { id }
                });

                // Balance update removed per user request (Finance is only for logging)

                return NextResponse.json({ success: true, data: transaction });
            }
            throw new Error("Prisma model 'transaction' missing");
        } catch (err) {
            console.log("Prisma model missing or error, falling back to Raw SQL for Transaction Delete");
            // Raw SQL Fallback for Transaction Delete
            const transaction: any = await prisma.$queryRaw`
                SELECT t.*, u.id as userId 
                FROM Transaction t
                LEFT JOIN User u ON t.userId = u.id
                WHERE t.id = ${id}
                LIMIT 1
            `;

            if (!transaction || transaction.length === 0) {
                return NextResponse.json({ error: "Transaction not found" }, { status: 404 });
            }

            const tx = transaction[0];

            // Delete transaction
            await prisma.$executeRaw`
                DELETE FROM Transaction WHERE id = ${id}
            `;

            // Balance update removed per user request (Finance is only for logging)

            return NextResponse.json({ success: true, message: "Deleted via Raw SQL" });
        }
    } catch (error: any) {
        console.error("Transaction DELETE Error:", error);
        return NextResponse.json({ error: `Internal Server Error: ${error?.message || "Unknown error"}` }, { status: 500 });
    }
}
