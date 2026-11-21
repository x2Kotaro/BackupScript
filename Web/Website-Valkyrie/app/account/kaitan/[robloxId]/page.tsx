"use client"

import { useParams } from "next/navigation"
import { KaitanDetail } from "@/components/account/kaitan-detail"

export default function KaitanDetailPage() {
    const params = useParams<{ robloxId: string }>()

    return params?.robloxId ? <KaitanDetail robloxId={params.robloxId} /> : null
}
