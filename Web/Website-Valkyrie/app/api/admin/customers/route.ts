import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";

export async function GET() {
    const session = await getServerSession(authOptions);

    const denied = guardAdmin(session, "customers");
    if (denied) return denied;

    try {
        const users = await prisma.user.findMany({
            orderBy: { createdAt: "desc" },
            include: {
                _count: {
                    select: { transactions: { where: { type: "purchase" } } }
                },
                transactions: {
                    where: { type: "purchase" },
                    orderBy: { createdAt: "desc" },
                    take: 10
                }
            }
        });

        console.log(`[Admin] Fetched ${users.length} users. First user discordId: ${users[0]?.discordId}`);
        // Log all users who have 'undefined' as string or missing discordId
        const problematicUsers = users.filter(u => !u.discordId || u.discordId === 'undefined');
        if (problematicUsers.length > 0) {
            console.warn(`[Admin] Found ${problematicUsers.length} problematic users:`, problematicUsers.map(u => ({ id: u.id, name: u.name, discordId: u.discordId })));
        }

        // Map to match the Customer interface if possible, or just return raw
        const customers = users.map(user => ({
            id: user.id,
            name: user.name || 'Unknown',
            email: user.email || 'No Email',
            image: user.image,
            initials: (user.name || 'U')[0].toUpperCase(),
            color: 'from-indigo-500 to-purple-600', // Default color
            joinDate: new Date(user.createdAt).toLocaleDateString('th-TH', { day: '2-digit', month: 'short', year: 'numeric' }),
            transactionCount: (user as any)._count?.transactions || 0,
            totalValue: `฿ ${user.transactions.filter(t => t.type === 'purchase').reduce((sum, t) => sum + t.amount, 0).toLocaleString()}`,
            lastTransactionTime: user.transactions.length > 0
                ? new Date(user.transactions[0].createdAt).toLocaleDateString('th-TH')
                : '-',
            status: user.role === 'banned' ? 'Banned' : 'Active',
            isBanned: user.role === 'banned',
            discordId: (user as any).discordId || user.discordId,
            credit: user.balance,
            transactions: user.transactions.map(t => ({
                type: t.type,
                title: t.detail,
                date: new Date(t.createdAt).toLocaleString('th-TH'),
                amount: `฿ ${t.amount.toLocaleString()}`,
                status: t.status,
                statusText: t.status === 'success' ? 'สำเร็จ' : 'ล้มเหลว'
            }))
        }));

        // Calculate Stats
        const now = new Date();
        const startOfDay = new Date(now.getFullYear(), now.getMonth(), now.getDate());

        const totalCustomers = users.length;
        const newToday = users.filter(u => new Date(u.createdAt) >= startOfDay).length;
        const activeCustomers = users.filter(u => (u as any)._count?.transactions > 0).length;

        const totalTransactionsCount = await prisma.transaction.count({
            where: { type: 'purchase', status: 'success' }
        });

        const stats = {
            totalCustomers,
            newToday,
            activeCustomers,
            totalTransactions: totalTransactionsCount
        };

        return NextResponse.json({ customers, stats });
    } catch (error) {
        console.error("Customers GET Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
