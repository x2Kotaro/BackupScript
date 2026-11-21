import type React from "react"
import { redirect } from "next/navigation"
import { getServerSession } from "next-auth/next"
import { authOptions } from "@/lib/auth"

// Server-side gate. page.tsx repeats these checks for the case where a session
// is revoked while the tab is open, but a client redirect runs after the shell
// has already been sent — this stops the request before that.
export default async function DashboardLayout({
    children,
}: {
    children: React.ReactNode
}) {
    const session = await getServerSession(authOptions)

    if (!session?.user) redirect("/")
    if (!(session.user as any).isAdmin) redirect("/")

    return <>{children}</>
}
