import type { Metadata } from "next"
import { prisma } from "@/lib/prisma"
import CopyPanel from "./copy-panel"

/**
 * Target of the Discord bot's "Copy Script" button (ProjectV/bot.py copy_buttons).
 * Discord cannot write to the clipboard, so the bot saves a one-time code in the
 * shared `copy_links` table and links here; this page turns it back into the
 * member's script, and a tap on the page copies it. Codes work for 10 minutes.
 */

export const dynamic = "force-dynamic"

export const metadata: Metadata = {
    title: "Copy Script",
    robots: { index: false, follow: false },
    referrer: "no-referrer",
}

const LOADER_URL = "https://raw.githubusercontent.com/x2Kotaro/Valkyrie-Hub/main/Loader.lua"

async function tokenFor(code: string): Promise<string | null> {
    if (!/^[A-Za-z0-9_-]{16,64}$/.test(code)) return null
    try {
        const rows = await prisma.$queryRaw<{ token: string }[]>`
            SELECT t.token AS token
            FROM copy_links c
            JOIN whitelist_tokens t ON t.discord_id = c.discord_id
            WHERE c.code = ${code}
              AND c.created_at > NOW() - INTERVAL 10 MINUTE
              AND t.is_active = 1
            LIMIT 1`
        return rows[0]?.token ?? null
    } catch (error) {
        console.error("Copy link lookup failed:", error)
        return null
    }
}

export default async function CopyPage({
    params,
    searchParams,
}: {
    params: Promise<{ code: string }>
    searchParams: Promise<{ lang?: string }>
}) {
    const { code } = await params
    const { lang } = await searchParams
    const token = await tokenFor(code)
    const script = token
        ? `getgenv().LicenseKey = "${token}"\nloadstring(game:HttpGet('${LOADER_URL}'))()`
        : null
    return <CopyPanel language={lang === "th" ? "th" : "en"} token={token} script={script} />
}
