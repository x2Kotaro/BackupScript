/**
 * ══ Whitelist request transport ══
 *
 * The loader (whitelist_check.lua) used to send the licence key in the GET
 * query string: `/api/whitelist/check?token=KEY&...`. That key then landed in
 * the edge/access logs, in any executor that logs request URLs, and in a plain
 * remote-spy capture — all in clear text.
 *
 * The new loader POSTs the fields as a small urlencoded payload that is byte-
 * ciphered and Base64'd first, with a per-request random `r` travelling in the
 * clear so the server can rebuild the keystream. This keeps the key out of URLs
 * and logs and out of a passive network/spy capture.
 *
 * HONEST LIMIT: the loader is public (served to every executor), so the cipher
 * key below is NOT a secret from anyone who reads the loader — they can decode a
 * captured payload the same way the server does. This is transport obfuscation
 * against passive capture, not confidentiality against a determined dumper. The
 * real secret stays server-side in SCRIPT_TICKET_SECRET (the signed ticket the
 * response carries); this layer only stops the key leaking in clear.
 *
 * The cipher is the same integer-only Park–Miller byte-add used by
 * lib/script-seal.ts, so the loader runs it identically on Luau and desktop Lua.
 */

const PM_A = 48271
const PM_M = 2147483647 // 2^31 - 1; A*state < 2^53, exact in a double
const B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

/**
 * The transport key. Matches the integer baked into the loader. Overridable via
 * env so both ends can be rotated together, but it falls back to a constant
 * because — see the header — it is not a real secret anyway.
 */
function transportKey(): number {
    const raw = Number(process.env.WHITELIST_TRANSPORT_KEY)
    if (Number.isInteger(raw) && raw > 0 && raw < PM_M) return raw
    return 0x5f3759df // 1597463007
}

/** Per-request keystream seed, identical to the loader's. */
function seed(r: number): number {
    let st = (transportKey() + r) % PM_M
    if (st <= 0) st += PM_M - 1
    return st
}

/** Requests older than this (by the client's `t`) are rejected as replays. */
export const MAX_SKEW_MS = 120_000

/** Encrypt `plain` under `r` and Base64 the result (mirrors the loader encode). */
export function encodeTransport(plain: string, r: number): string {
    const bytes = Buffer.from(plain, "utf8")
    const out = Buffer.allocUnsafe(bytes.length)
    let st = seed(r)
    for (let i = 0; i < bytes.length; i++) {
        st = (PM_A * st) % PM_M
        out[i] = (bytes[i] + (st % 256)) & 0xff
    }
    return out.toString("base64")
}

/**
 * Reverse of the loader encode: Base64-decode `enc` and subtract the keystream
 * seeded by `r`. Returns the plaintext payload string, or null if `r` is out of
 * range or the Base64 is malformed.
 */
export function decodeTransport(enc: string, r: number): string | null {
    if (!Number.isInteger(r) || r <= 0 || r >= PM_M) return null
    let bytes: Buffer
    try {
        bytes = Buffer.from(enc, "base64")
    } catch {
        return null
    }
    if (bytes.length === 0) return null
    const out = Buffer.allocUnsafe(bytes.length)
    let st = seed(r)
    for (let i = 0; i < bytes.length; i++) {
        st = (PM_A * st) % PM_M
        out[i] = (bytes[i] - (st % 256)) & 0xff
    }
    return out.toString("utf8")
}

// B64 is referenced only so the alphabet stays identical to the loader's and
// to script-seal; Node's own Base64 uses the same table.
void B64
