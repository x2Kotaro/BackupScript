import type React from "react"
import type { Metadata } from "next"
import { redirect } from "next/navigation"
import { getServerSession } from "next-auth/next"
import { authOptions } from "@/lib/auth"

export const metadata: Metadata = {
    title: "บัญชีของฉัน - VALKYRIE HUB",
    description: "แดชบอร์ดผู้ใช้ ข้อมูลสคริปต์ แบบธรรมดาและไก่ตัน",
}

// Server-side gate, same shape as app/orders/layout.tsx. Every /account page
// is per-user and every API under it checks its own session, so this only
// stops a signed-out visitor from being handed an empty shell to look at.
export default async function AccountLayout({ children }: { children: React.ReactNode }) {
    const session = await getServerSession(authOptions)

    if (!session?.user) redirect("/")

    return <>{children}</>
}
