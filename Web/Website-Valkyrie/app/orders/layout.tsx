import type React from "react"
import type { Metadata } from "next"
import { redirect } from "next/navigation"
import { getServerSession } from "next-auth/next"
import { authOptions } from "@/lib/auth"

export const metadata: Metadata = {
    title: "Order History - VALKYRIE HUB",
    description: "ประวัติการสั่งซื้อ",
}

// Server-side gate — see app/dashboard/layout.tsx. Orders are per-user, so a
// signed-out visitor gets nothing here anyway (the API checks its own session),
// but this keeps them off the page instead of showing an empty shell.
export default async function OrdersLayout({
    children,
}: {
    children: React.ReactNode
}) {
    const session = await getServerSession(authOptions)

    if (!session?.user) redirect("/")

    return (
        <div className="orders-layout">
            {children}
        </div>
    )
}
