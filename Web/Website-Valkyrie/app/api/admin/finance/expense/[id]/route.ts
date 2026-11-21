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
            if (db.expense) {
                const expense = await db.expense.update({
                    where: { id },
                    data: {
                        amount: parsedAmount,
                        category: category || "other",
                        description: detail,
                        date: entryDate
                    }
                });

                return NextResponse.json({ success: true, data: expense });
            }
            throw new Error("Prisma model 'expense' missing");
        } catch (err) {
            console.log("Prisma model missing or error, falling back to Raw SQL for Expense Update");
            // Raw SQL Fallback for Expense Update
            await prisma.$executeRaw`
                UPDATE Expense 
                SET amount = ${parsedAmount}, 
                    category = ${category || "other"}, 
                    description = ${detail}, 
                    date = ${entryDate}
                WHERE id = ${id}
            `;

            return NextResponse.json({ success: true, message: "Updated via Raw SQL" });
        }
    } catch (error: any) {
        console.error("Expense PUT Error:", error);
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
            if (db.expense) {
                const expense = await db.expense.delete({
                    where: { id }
                });

                return NextResponse.json({ success: true, data: expense });
            }
            throw new Error("Prisma model 'expense' missing");
        } catch (err) {
            console.log("Prisma model missing or error, falling back to Raw SQL for Expense Delete");
            // Raw SQL Fallback for Expense Delete
            await prisma.$executeRaw`
                DELETE FROM Expense WHERE id = ${id}
            `;

            return NextResponse.json({ success: true, message: "Deleted via Raw SQL" });
        }
    } catch (error: any) {
        console.error("Expense DELETE Error:", error);
        return NextResponse.json({ error: `Internal Server Error: ${error?.message || "Unknown error"}` }, { status: 500 });
    }
}
