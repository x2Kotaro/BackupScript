"use client"

import { useParams } from "next/navigation"
import { KaitanDetail } from "@/components/account/kaitan-detail"

// The owner's account page, opened by an admin from "Connected Scripts".
// The dashboard layout (and proxy.ts before it) already require an admin session.
export default function AdminKaitanDetailPage() {
    const params = useParams<{ robloxId: string }>()

    return params?.robloxId ? <KaitanDetail robloxId={params.robloxId} admin /> : null
}
