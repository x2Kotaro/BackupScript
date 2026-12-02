import fs from "fs"
import path from "path"
import { encryptBody } from "@/lib/script-seal"
import { bodyKey } from "@/lib/script-ticket"
import { scriptOrigin } from "@/lib/script-ticket"

/**
 * ══ Server-owned script data (the measured IP), fetched at runtime ══
 *
 * The valuable part of a hub is the data the author measured by hand -- quest
 * chains, mob levels, the exact world position of every quest giver and target.
 * It must NOT ship inside the client script, or a leaked file hands a competitor
 * the whole thing.
 *
 * So the big tables live HERE, as Lua chunks under lib/script-data, and are
 * never put in the distributed source OR the served body bytes. Instead /api/raw
 * injects a short-lived URL (a `getgenv()` slot), and the hub fetches the data
 * at startup from /api/script-data over its own request. The endpoint hands the
 * data back only for a live, unexpired, HWID-bound launch (the same gate as the
 * body), encrypted under the SAME per-launch key the body uses, so the client
 * decodes it with the beacon it already holds.
 *
 * Why a separate fetch instead of embedding the ciphertext in the body: so that
 * peeling the body's seal does NOT also yield the data. The data bytes are not
 * in the file at all -- getting them takes a live call the server sees and can
 * rate-limit, revoke or per-fetch watermark; bulk theft becomes an observable
 * API pattern, not a one-time offline file crack. A dumped body older than the
 * launch TTL (5 min) can no longer fetch anything. A runtime dump taken right
 * after the hub decodes still sees it -- that is the ceiling of any client-run
 * script; this moves the attack to a channel the server controls.
 *
 * The URL slot is `\0\0dl`; the beacon key slot the client decodes with is
 * `\0\0rt` (set by the launch guard / seal). The `key` query names which table.
 */

/** slug -> { requestKey: dataFileBasename (without .lua) }. */
const SCRIPT_DATA: Record<string, Record<string, string>> = {
    kinglegacy: { lc: "king-legacy.lc" },
}

const DATA_DIR = path.join(process.cwd(), "lib", "script-data")

const sourceCache = new Map<string, string | null>()

/** The Lua chunk for a data file (cached), or null if the file is missing. */
function dataSource(basename: string): string | null {
    const cached = sourceCache.get(basename)
    if (cached !== undefined) return cached
    try {
        const src = fs.readFileSync(path.join(DATA_DIR, `${basename}.lua`), "utf-8")
        sourceCache.set(basename, src)
        return src
    } catch {
        // A configured data file that isn't on disk at runtime means the hub
        // silently falls back to an empty table (the feature that needs it is
        // off). Warn once so a deploy/path problem is visible in the logs.
        console.error(`[script-data] missing ${path.join(DATA_DIR, `${basename}.lua`)} -- slug data will not be served`)
        sourceCache.set(basename, null)
        return null
    }
}

/** Whether a slug has any server-owned data. */
export function hasScriptData(slug: string): boolean {
    return SCRIPT_DATA[slug] !== undefined
}

/** Whether (slug, key) names a real data table. */
export function scriptDataExists(slug: string, key: string): boolean {
    const slots = SCRIPT_DATA[slug]
    return !!slots && typeof slots[key] === "string" && dataSource(slots[key]) !== null
}

/**
 * A plain prologue that points the hub at /api/script-data for this launch, by
 * setting the `\0\0dl` getgenv slot to the base data URL (the hub appends
 * `&key=<table>`). Prepended to the served body by /api/raw; carries no data,
 * only a URL whose launch token dies with the body's. "" when the slug has no
 * data or no launch.
 */
export function scriptDataPrologue(slug: string, hwid: string | null | undefined, launch: string | null | undefined): string {
    if (!hasScriptData(slug) || !launch) return ""
    const url = `${scriptOrigin()}/api/script-data/${encodeURIComponent(slug)}?${new URLSearchParams({
        hwid: (hwid || "").trim(),
        k: launch,
    }).toString()}`
    return `do local g=(getgenv and getgenv()) or _G g[string.char(0,0,100,108)]=${JSON.stringify(url)} end\n`
}

/**
 * The data table for (slug, key), encrypted under the launch's body key so the
 * client decodes it with the beacon. null when the pair is unknown, the file is
 * missing, or no key could be derived (no launch / no secret). The endpoint
 * (/api/script-data) is what verifies the launch before calling this.
 */
export function scriptDataPayload(slug: string, key: string, launch: string | null | undefined): string | null {
    const slots = SCRIPT_DATA[slug]
    if (!slots || typeof slots[key] !== "string") return null
    const src = dataSource(slots[key])
    if (src === null) return null
    const k = bodyKey(launch)
    if (!k) return null
    return encryptBody(src, k)
}
