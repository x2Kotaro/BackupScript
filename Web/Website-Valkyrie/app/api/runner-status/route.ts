import { NextResponse } from "next/server"
import { getServerSession } from "next-auth"
import { authOptions } from "@/lib/auth"
import { prisma } from "@/lib/prisma"
import { bool, inputErrorMessage, isRecord, readJson, str } from "@/lib/security/input"

export const revalidate = 60 // cache 60 seconds

export async function GET() {
    try {
        const headers = {
            "User-Agent": "WEAO-3PService",
            "Accept": "application/json",
        }

        const [currentRes, futureRes, exploitsRes] = await Promise.all([
            fetch("https://weao.xyz/api/versions/current", { headers, next: { revalidate: 60 } }),
            fetch("https://weao.xyz/api/versions/future", { headers, next: { revalidate: 60 } }),
            fetch("https://weao.xyz/api/status/exploits", { headers, next: { revalidate: 60 } }),
        ])

        const current = currentRes.ok ? await currentRes.json() : null
        const future = futureRes.ok ? await futureRes.json() : null
        let exploits = exploitsRes.ok ? await exploitsRes.json() : []

        // Try getting disabled overrides from database if table exists
        let disabledTitles: string[] = []
        try {
            const overrides = await (prisma as any).exploitOverride.findMany()
            disabledTitles = overrides.filter((o: any) => o.isDisabled).map((o: any) => o.exploitTitle)
        } catch {
            // DB table might not exist yet if db push was skipped
        }

        // Apply disabled status
        exploits = exploits.map((e: any) => ({
            ...e,
            isDisabledByAdmin: disabledTitles.includes(e.title),
        }))

        // Explicit CDN cache: `revalidate` alone governs the data cache, not what
        // the edge is allowed to hold, so without this header every client poll
        // reached the function and paid origin transfer for an identical body.
        return NextResponse.json(
            { current, future, exploits, fetchedAt: new Date().toISOString() },
            { headers: { "Cache-Control": "public, s-maxage=60, stale-while-revalidate=300" } },
        )
    } catch (err) {
        console.error("[runner-status] fetch error:", err)
        return NextResponse.json({ error: "Failed to fetch version data" }, { status: 500 })
    }
}

// POST endpoint for Admin to toggle disabled status of an exploit
export async function POST(req: Request) {
    try {
        const session = await getServerSession(authOptions)
        if (!session?.user || !(session.user as any).isAdmin) {
            return NextResponse.json({ error: "Unauthorized" }, { status: 401 })
        }

        const body = await readJson(req, { maxBytes: 4_000 })
        if (!isRecord(body)) {
            return NextResponse.json({ error: "Missing exploitTitle" }, { status: 400 })
        }
        let exploitTitle: string
        let isDisabled: boolean
        try {
            exploitTitle = str(body.exploitTitle, "exploitTitle", { min: 1, max: 200 })
            isDisabled = bool(body.isDisabled, "isDisabled")
        } catch (error) {
            const message = inputErrorMessage(error)
            if (message) return NextResponse.json({ error: message }, { status: 400 })
            throw error
        }

        const override = await (prisma as any).exploitOverride.upsert({
            where: { exploitTitle },
            update: { isDisabled },
            create: { exploitTitle, isDisabled },
        })

        return NextResponse.json({ success: true, override })
    } catch (err) {
        console.error("[runner-status] POST error:", err)
        return NextResponse.json({ error: "Failed to update override" }, { status: 500 })
    }
}
