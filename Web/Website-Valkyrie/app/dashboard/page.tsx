"use client"

import { useSession, signOut } from "next-auth/react"
import { useRouter } from "next/navigation"
import { useEffect } from "react"
import ValkyrieHubDashboard from "@/components/dashboard/admin/dashboard"
import TwoFactorVerification from "@/components/dashboard/admin/two-factor-verification"

export default function DashboardPage() {
    const { data: session, status } = useSession()
    const router = useRouter()

    useEffect(() => {
        if (status === "loading") return

        // ถ้าไม่ได้ login → redirect ไปหน้าแรก
        if (!session) {
            router.push("/")
            return
        }

        // โดน Owner เตะออก → บังคับ signOut ให้ token หมดจริง
        if ((session as any).kicked) {
            signOut({ callbackUrl: "/" })
            return
        }

        // ผู้ใช้ทั่วไป (non-admin) ไม่มี dashboard → เด้งกลับหน้าแรก
        if (!session.user?.isAdmin) {
            router.push("/")
            return
        }
    }, [session, status, router])

    // Loading state
    if (status === "loading") {
        return (
            <div className="h-screen w-screen bg-[#09090b] flex items-center justify-center">
                <div className="flex flex-col items-center gap-4">
                    <div className="w-10 h-10 border-2 border-[var(--bo-accent)] border-t-transparent rounded-full animate-spin"></div>
                    <p className="text-[#a1a1aa] text-sm font-medium tracking-tight">กำลังโหลด...</p>
                </div>
            </div>
        )
    }

    // ถ้าไม่ใช่ login หรือไม่ใช่ admin ไม่ให้แสดง (กำลัง redirect กลับหน้าแรก)
    if (!session || !session.user?.isAdmin) {
        return null
    }

    if ((session.user as any).requires2FA) {
        return <TwoFactorVerification />
    }

    return <ValkyrieHubDashboard />
}
