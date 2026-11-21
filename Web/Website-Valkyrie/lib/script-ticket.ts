import crypto from "crypto"

/**
 * ══ Script access tickets ══
 *
 * `/api/raw/<slug>` used to decide access from the User-Agent alone, so anyone
 * sending `User-Agent: Roblox` could download a paid script without owning it —
 * the licence check in `/api/whitelist/check` was never coupled to the endpoint
 * that actually serves the bytes.
 *
 * A ticket couples them. On a successful whitelist check the server signs a
 * short-lived token bound to the map the key was just authorised for (see
 * lib/script-access.ts for why a map, not a product) and to the machine that
 * asked, and the loader hands it back when it fetches the script. The raw
 * route serves a paid script only against a ticket whose signature, map and
 * HWID all check out and that has not expired.
 *
 * The token is stateless (an HMAC, nothing stored), so it survives Passenger's
 * many processes and needs no database read on the hot path. It is NOT a
 * session or a bearer credential for anything else: it proves one thing, that
 * this HWID passed the whitelist for this map within the last TTL.
 *
 *   SCRIPT_TICKET_SECRET   signing key, at least 32 characters. Deliberately
 *                          no fallback to NEXTAUTH_SECRET: a guessable value
 *                          there would make tickets forgeable. Unset or short,
 *                          no ticket is issued and none verifies.
 *   SCRIPT_TICKET_ENFORCE  "1" to require a valid ticket. Left unset the route
 *                          still issues and accepts tickets but falls back to
 *                          the old User-Agent check when one is missing, so the
 *                          new loader can roll out before enforcement is on.
 */

const TTL_MS = 120_000

function secret(): string {
    const key = process.env.SCRIPT_TICKET_SECRET || ""
    return key.length >= 32 ? key : ""
}

export function ticketsEnforced(): boolean {
    return process.env.SCRIPT_TICKET_ENFORCE === "1"
}

/**
 * Origin the launch guard / seal stub phones back to. Production by default;
 * SCRIPT_ORIGIN points a local `next dev` at itself (e.g. http://127.0.0.1:3000)
 * so the whole loader -> check -> raw -> launch chain can be tested offline.
 */
export function scriptOrigin(): string {
    return (process.env.SCRIPT_ORIGIN || "https://www.valkyriehub.net").replace(/\/+$/, "")
}

/** HWID is optional on executors that cannot report one; normalise both ends the same way. */
function normHwid(hwid: string | null | undefined): string {
    const value = (hwid || "").trim()
    return value === "" ? "unknown" : value
}

/** MySQL compares map names case-insensitively, so the ticket does too. */
function normMap(map: string): string {
    return map.trim().toLowerCase()
}

function sign(payload: string, key: string): string {
    return crypto.createHmac("sha256", key).update(payload).digest("base64url")
}

/**
 * Returns `<exp>.<sig>` or null when no secret is configured. `exp` travels in
 * clear so the server can rebuild the payload, but it is inside the signed
 * string too — changing it breaks the signature.
 */
export function issueTicket(map: string, hwid: string | null | undefined): string | null {
    const key = secret()
    if (!key || !normMap(map)) return null
    const exp = Date.now() + TTL_MS
    const sig = sign(`${normMap(map)}|${normHwid(hwid)}|${exp}`, key)
    return `${exp}.${sig}`
}

export function verifyTicket(
    ticket: string | null | undefined,
    map: string,
    hwid: string | null | undefined,
): boolean {
    const key = secret()
    if (!key || !ticket || !normMap(map)) return false

    const dot = ticket.indexOf(".")
    if (dot <= 0) return false

    const exp = Number(ticket.slice(0, dot))
    if (!Number.isFinite(exp) || exp < Date.now()) return false

    const expected = sign(`${normMap(map)}|${normHwid(hwid)}|${exp}`, key)
    const given = Buffer.from(ticket.slice(dot + 1))
    const want = Buffer.from(expected)
    if (given.length !== want.length) return false
    return crypto.timingSafeEqual(given, want)
}

/**
 * ══ Launch tokens ══
 *
 * A ticket opens the download; a launch token is what the served script itself
 * carries. /api/raw writes one into the guard at the top of every licensed body
 * (lib/script-guard.ts), and the guard asks /api/whitelist/launch about it
 * before anything else runs. A body dumped from memory and run again later
 * still holds the token it was served with, so once LAUNCH_TTL_MS has passed it
 * stops at its first line instead of running without a key.
 *
 * Signed under a different prefix than tickets, so neither can stand in for the
 * other.
 */
const LAUNCH_TTL_MS = 300_000

export function issueLaunch(map: string, hwid: string | null | undefined): string | null {
    const key = secret()
    if (!key || !normMap(map)) return null
    const exp = Date.now() + LAUNCH_TTL_MS
    const sig = sign(`launch|${normMap(map)}|${normHwid(hwid)}|${exp}`, key)
    return `${exp}.${sig}`
}

export function verifyLaunch(
    token: string | null | undefined,
    map: string,
    hwid: string | null | undefined,
): boolean {
    const key = secret()
    if (!key || !token || !normMap(map)) return false

    const dot = token.indexOf(".")
    if (dot <= 0) return false

    const exp = Number(token.slice(0, dot))
    if (!Number.isFinite(exp) || exp < Date.now()) return false

    const expected = sign(`launch|${normMap(map)}|${normHwid(hwid)}|${exp}`, key)
    const given = Buffer.from(token.slice(dot + 1))
    const want = Buffer.from(expected)
    if (given.length !== want.length) return false
    return crypto.timingSafeEqual(given, want)
}

/**
 * A short, stable tag for the machine a licensed download went to, folded into
 * the wrapped script by /api/raw. A raw file that turns up being shared can be
 * matched back to the `whitelist_tokens.hwid` it was served to — and so to the
 * key that leaked it — without putting the raw HWID in the file.
 */
/**
 * ══ Body key (server-gated decryption) ══
 *
 * The per-run key the sealed body (lib/script-seal.ts) is encrypted under.
 * /api/raw derives it from the launch token it mints and encrypts the body with
 * it; /api/whitelist/launch re-derives the SAME key from the token the guard
 * sends back and returns it only when verifyLaunch passes. So the body cannot
 * be decrypted without a live, unexpired, HWID-bound launch — deleting the
 * guard from a dumped copy leaves ciphertext, not a runnable script.
 *
 * Returns a 31-bit, non-zero seed for the stub's Park–Miller keystream (the same
 * integer-only cipher as script-wrap), or 0 when no secret is configured.
 */
const PM_M = 2147483647 // 2^31 - 1

export function bodyKey(launch: string | null | undefined): number {
    const key = secret()
    if (!key || !launch) return 0
    const h = crypto.createHmac("sha256", key).update(`bodykey|${launch}`).digest()
    return (h.readUInt32BE(0) % (PM_M - 1)) + 1 // 1 .. M-1
}

export function watermarkFor(hwid: string | null | undefined): string {
    const key = secret()
    if (!key) return ""
    return crypto.createHmac("sha256", key).update(`wm:${normHwid(hwid)}`).digest("hex").slice(0, 16)
}
