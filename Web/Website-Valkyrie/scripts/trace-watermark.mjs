/**
 * Trace a leaked script back to the key that leaked it.
 *
 *   node scripts/trace-watermark.mjs vk:a07116a89823d890
 *   node scripts/trace-watermark.mjs a07116a89823d890      # the vk: is optional
 *
 * A paid script served from /api/raw carries `--vk:<16 hex>` inside it (once
 * decoded): an HMAC of the machine it went to, not the HWID itself. This walks
 * whitelist_tokens, recomputes the tag for each row's HWID with the same
 * SCRIPT_TICKET_SECRET, and prints whose key matches — then ban it in Discord.
 */
import { PrismaClient } from "@prisma/client"
import crypto from "crypto"
import { readFileSync } from "fs"

for (const line of readFileSync(".env", "utf-8").split(/\r?\n/)) {
    const m = /^\s*([A-Z0-9_]+)\s*=\s*(.*)\s*$/.exec(line)
    if (m && !process.env[m[1]]) process.env[m[1]] = m[2].replace(/^["']|["']$/g, "")
}

const secret = process.env.SCRIPT_TICKET_SECRET || ""
if (secret.length < 32) {
    console.error("SCRIPT_TICKET_SECRET missing (or under 32 chars) in .env — set the same value as the server.")
    process.exit(2)
}
const target = (process.argv[2] || "").replace(/^vk:/, "").trim().toLowerCase()
if (!/^[0-9a-f]{16}$/.test(target)) {
    console.error("Pass the watermark, e.g.  node scripts/trace-watermark.mjs vk:a07116a89823d890")
    process.exit(2)
}

const tag = (hwid) =>
    crypto.createHmac("sha256", secret).update(`wm:${(hwid || "").trim() || "unknown"}`).digest("hex").slice(0, 16)

const prisma = new PrismaClient()
const rows = await prisma.whitelist_tokens.findMany({
    select: { token: true, discord_id: true, discord_name: true, hwid: true, is_active: true },
})
const hits = rows.filter((r) => tag(r.hwid) === target)

if (hits.length === 0) {
    console.log(`No key matches vk:${target}. The HWID may have been reset since, or the file predates watermarking.`)
} else {
    console.log(`vk:${target} was served to:`)
    for (const h of hits) {
        console.log(`  discord ${h.discord_id} (${h.discord_name}) | token ${h.token} | hwid ${h.hwid ?? "-"} | ${h.is_active ? "active" : "inactive"}`)
    }
}
await prisma.$disconnect()
