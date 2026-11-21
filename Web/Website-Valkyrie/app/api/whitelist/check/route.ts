import { NextResponse } from "next/server";
import crypto from "crypto";
import { prisma } from "@/lib/prisma";
import { issueTicket } from "@/lib/script-ticket";
import { clientIp } from "@/lib/client-ip";
import { code, sendAlert } from "@/lib/discord-alert";
import { distinctIn, hit, hitsIn, once } from "@/lib/rate-limit";
import { decodeTransport, MAX_SKEW_MS } from "@/lib/script-transport";

// HTTPS front door for the Luau whitelist checker.
//
// The Roblox loader used to call the legacy check.php host directly. Plain
// HTTP is refused by a growing number of executors (and by Roblox's own
// HttpGet), so the loader now calls this route instead and the site — which
// already holds credentials for the very same database check.php reads — answers
// it over TLS.
//
// The response body keeps the shape check.php returns, because the loader
// branches on the exact `error` strings ("Invalid Key", "Invalid HWID",
// "Key Not Found", "No Permission"). Do not reword them.

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

// Set WHITELIST_UPSTREAM (e.g. the legacy check.php host) to forward instead
// of querying the database here. Useful if check.php ever grows logic this route
// does not mirror; unset, the database is read directly.
const UPSTREAM = process.env.WHITELIST_UPSTREAM || "";

const NO_STORE = {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store, no-cache, must-revalidate",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type",
} as const;

function out(body: Record<string, unknown>, status = 200) {
    return NextResponse.json(body, { status, headers: NO_STORE });
}

function fail(error: string, status: number) {
    return out({ valid: false, error }, status);
}

const MINUTE = 60_000;

/**
 * Failed checks per IP. A player who mistypes a key a few times is nowhere near
 * this; something walking the key space or probing HWIDs is. Only failures
 * count, so a room full of players behind one IP (a cafe, a farm running many
 * clients) is never slowed by the people whose keys work.
 */
const FAIL_WINDOW_MS = 10 * MINUTE;
const FAIL_LIMIT = Number(process.env.WHITELIST_FAIL_LIMIT) || 30;

/**
 * Key sharing. A HWID is whatever the client says it is, so a key handed out
 * together with its owner's HWID passes the pin. What the client cannot fake
 * is the address the request comes from: one key passing from several IPs
 * within a short window is the key being shared. Always alerted;
 * KEY_SHARE_LOCK=1 also refuses the request that crossed the limit.
 */
const SHARE_WINDOW_MS = 30 * MINUTE;
const SHARE_IPS = Number(process.env.KEY_SHARE_IPS) || 3;

function failed(ip: string, error: string, status: number) {
    hit("check:fail", ip, FAIL_WINDOW_MS);
    return fail(error, status);
}

/** Constant-time compare that tolerates differing lengths. */
function sameHwid(a: string, b: string) {
    const left = Buffer.from(a, "utf8");
    const right = Buffer.from(b, "utf8");
    if (left.length !== right.length) return false;
    return crypto.timingSafeEqual(left, right);
}

/**
 * Keys pasted through executor editors arrive with invisible passengers — a BOM,
 * zero-width spaces, or hyphens autocorrected into en/em dashes. The loader
 * strips them too; doing it here as well means an older loader still validates.
 */
function cleanToken(raw: string) {
    return raw
        .replace(/\uFEFF/g, "")
        .replace(/[\u200B-\u200D]/g, "")
        .replace(/[\u2010-\u2015]/g, "-")
        .replace(/["']/g, "")
        .replace(/\s/g, "");
}

/**
 * Undoes percent-encoding that survived the one decode `new URL()` already did.
 *
 * Several executors re-encode the URL their `request` is handed, so a key the
 * loader escaped once arrives escaped twice: `LA7F-3TI2` leaves as `LA7F%2D3TI2`
 * and lands here as `LA7F%252D3TI2`, which matches no row and looks to the
 * player like a bad key. None of these fields can legitimately contain a `%`,
 * so decoding until it stops changing is safe.
 */
function undoDoubleEncoding(value: string) {
    let current = value;
    for (let pass = 0; pass < 3 && /%[0-9A-Fa-f]{2}/.test(current); pass++) {
        try {
            const decoded = decodeURIComponent(current);
            if (decoded === current) break;
            current = decoded;
        } catch {
            break;
        }
    }
    return current.trim();
}

type TokenRow = { token: string; discord_id: bigint; discord_name: string; hwid: string | null };

/**
 * Folds the glyph pairs players get wrong when they retype a token by hand.
 * Tokens are generated from A-Z0-9, so `VNV0` and `VNVO` look identical in the
 * Discord embed's font and only one of them exists.
 */
function canonicalToken(token: string) {
    return token.toUpperCase().replace(/O/g, "0").replace(/I/g, "1");
}

/**
 * Exact match first; only a miss falls back to the glyph-folded comparison, and
 * only when it lands on exactly one row — two tokens differing solely by O/0
 * would otherwise hand one player the other's licence.
 */
async function findToken(token: string): Promise<TokenRow | null> {
    const exact = await prisma.whitelist_tokens.findFirst({
        where: { token, is_active: true },
        select: { token: true, discord_id: true, discord_name: true, hwid: true },
    });
    if (exact) return exact;

    const canonical = canonicalToken(token);
    if (canonical === token) return null; // nothing to fold — the exact miss stands

    const rows = await prisma.$queryRaw<TokenRow[]>`
        SELECT token, discord_id, discord_name, hwid
        FROM whitelist_tokens
        WHERE is_active = 1
          AND REPLACE(REPLACE(UPPER(token), 'O', '0'), 'I', '1') = ${canonical}
        LIMIT 2`;
    if (rows.length !== 1) return null;

    console.warn(`[whitelist/check] token matched after glyph folding: sent=${token}`);
    return rows[0];
}

type Params = {
    token: string;
    /** Shop product slug. The most reliable input: it names exactly what was bought. */
    product: string;
    map: string;
    /** Build label ("Kaitan") for a map that ships more than one, sold separately. */
    variant: string;
    placeId: number;
    hwid: string;
    /** New loader: the ciphered envelope was present but its timestamp was stale. */
    stale?: boolean;
};

/**
 * The new loader (v2) POSTs `v=2&r=<int>&d=<base64>`, where `d` is the fields
 * ciphered by lib/script-transport so the key never travels in clear. `r` is a
 * per-request random that seeds the keystream. The decoded payload is itself a
 * urlencoded `token=..&product=..&..&t=..&n=..` string.
 *
 * Returns the fields as a plain record (same shape `pick` reads), plus a `stale`
 * flag when the client's `t` is older than the replay window. An envelope that
 * does not decode returns null and the caller falls back to the clear fields, so
 * a malformed or truncated capture simply fails the key check rather than 500s.
 */
function openEnvelope(body: Record<string, unknown>): { fields: URLSearchParams; stale: boolean } | null {
    if (String(body.v ?? "") !== "2") return null;
    const r = Number(body.r);
    const d = typeof body.d === "string" ? body.d : "";
    if (!d) return null;

    const inner = decodeTransport(d, r);
    if (inner === null || inner.indexOf("=") === -1) return null;

    const fields = new URLSearchParams(inner);
    const t = Number(fields.get("t"));
    // `t` is the client's os.time() in SECONDS. Absent or wildly off = treat as
    // stale so a replayed body cannot be reused past the window. A client clock
    // that is merely skewed still passes the generous MAX_SKEW window.
    const stale = !Number.isFinite(t) || Math.abs(Date.now() - t * 1000) > MAX_SKEW_MS;
    return { fields, stale };
}

async function readParams(req: Request): Promise<Params> {
    const query = new URL(req.url).searchParams;

    let body: Record<string, unknown> = {};
    if (req.method === "POST") {
        try {
            const raw = await req.text();
            if (raw) {
                body = raw.trimStart().startsWith("{")
                    ? JSON.parse(raw)
                    : Object.fromEntries(new URLSearchParams(raw));
            }
        } catch {
            body = {};
        }
    }

    const envelope = openEnvelope(body);

    const pick = (...names: string[]) => {
        for (const name of names) {
            // Ciphered fields first, then the plain POST body / query so an
            // older loader (and the admin's own GET probes) keeps working.
            const value = envelope?.fields.get(name) ?? body[name] ?? query.get(name);
            if (typeof value === "number") return String(value);
            if (typeof value === "string" && value.trim() !== "") return undoDoubleEncoding(value);
        }
        return "";
    };

    return {
        token: cleanToken(pick("token", "key")),
        product: pick("product", "product_slug").slice(0, 191),
        map: pick("map", "map_name"),
        variant: pick("variant", "build").slice(0, 64),
        placeId: Number(pick("place_id", "placeId")) || 0,
        hwid: pick("hwid").slice(0, 255),
        stale: envelope?.stale,
    };
}

/** Straight pass-through to check.php, used only when WHITELIST_UPSTREAM is set. */
async function proxy({ token, product, map, variant, placeId, hwid }: Params) {
    const target = new URL(UPSTREAM);
    target.searchParams.set("token", token);
    if (product) target.searchParams.set("product", product);
    if (map) target.searchParams.set("map", map);
    if (variant) target.searchParams.set("variant", variant);
    if (placeId > 0) target.searchParams.set("place_id", String(placeId));
    if (hwid) target.searchParams.set("hwid", hwid);

    try {
        const upstream = await fetch(target.toString(), {
            method: "GET",
            cache: "no-store",
            signal: AbortSignal.timeout(10_000),
        });
        const text = await upstream.text();
        try {
            return out(JSON.parse(text), upstream.status);
        } catch {
            return fail("Bad response from the server.", 502);
        }
    } catch {
        return fail("DB connection failed", 502);
    }
}

/**
 * Which bot map name this request is asking about.
 *
 * A map that ships two builds sold separately (Normal and Kaitan) is two rows in
 * `maps` and two shop products, one `mapName` each -- the whitelist has no idea
 * they are related, and that is the point: owning one grants nothing about the
 * other. So the answer has to name the build, never the map as a player names it.
 *
 * The product slug is asked first because it is the only input that says which
 * build was bought rather than which game is running. `map` + `variant` is the
 * fallback for a loader that sends no slug, and place_id is the oldest path.
 */
async function resolveMapName(params: Params): Promise<string> {
    if (params.product !== "") {
        const product = await prisma.product.findUnique({
            where: { slug: params.product },
            select: { mapName: true },
        });
        if (product?.mapName) return product.mapName;
    }

    if (params.map !== "") {
        // "Haze Seas" + "Kaitan" -> the "Haze Seas Kaitan" row, when one exists.
        // Falling back to the plain name on a miss is deliberate: a loader that
        // labels every ordinary map "Normal" must not be locked out by it.
        if (params.variant !== "" && params.variant.toLowerCase() !== "normal") {
            const combined = params.map + " " + params.variant;
            const row = await prisma.maps.findFirst({
                where: { map_name: combined },
                select: { map_name: true },
            });
            if (row) return row.map_name;
        }
        return params.map;
    }

    if (params.placeId > 0) {
        const place = await prisma.maps.findFirst({
            where: { place_id: BigInt(params.placeId) },
            select: { map_name: true },
        });
        if (place) return place.map_name;
    }

    return "";
}

export async function OPTIONS() {
    return new NextResponse(null, { status: 204, headers: NO_STORE });
}

export async function POST(req: Request) {
    return GET(req);
}

export async function GET(req: Request) {
    const ip = clientIp(req.headers, "unknown");
    if (hitsIn("check:fail", ip, FAIL_WINDOW_MS) >= FAIL_LIMIT) {
        return fail("Too many attempts, try again later", 429);
    }

    const params = await readParams(req);
    const { token, hwid } = params;
    let map = "";

    // A v2 envelope that decoded but whose timestamp is outside the replay
    // window is a captured body being resent. Counts as a failure for the
    // throttle. The loader signals this to the player as an expired request and
    // simply runs again, minting a fresh `t`.
    if (params.stale) return failed(ip, "Invalid Key", 403);

    if (token === "") return failed(ip, "Key Not Found", 400);

    // The loader always sends a HWID ("unknown" at worst). A check without one
    // is a hand-made request trying to use a key without ever pinning it.
    if (hwid === "") return failed(ip, "Invalid HWID", 403);

    // The Luau checker resolves PlaceId -> product/map and sends it. A request
    // naming none of them must never pass: there is nothing to authorise.
    if (params.product === "" && params.map === "" && params.placeId <= 0) {
        return fail("No Permission", 400);
    }

    if (UPSTREAM) return proxy(params);

    try {
        const user = await findToken(token);
        if (!user) return failed(ip, "Invalid Key", 404);

        map = await resolveMapName(params);

        // An unknown place / product / map name is a rejection, not a free pass.
        if (map === "") return fail("No Permission", 403);

        // "*" is the Premier grant and unlocks every map while it is active. The
        // per-map grant is checked in the same query, so the common case stays a
        // single round trip.
        const permission = await prisma.whitelist_permissions.findFirst({
            where: {
                discord_id: user.discord_id,
                map_name: { in: ["*", map] },
                OR: [{ expires_at: null }, { expires_at: { gt: new Date() } }],
            },
            // An exact grant sorts after "*", so someone who bought this build
            // outright is authorised by that row even when Premier excludes it.
            orderBy: { map_name: "desc" },
            select: { map_name: true, expires_at: true },
        });
        if (!permission) return fail("No Permission", 403);

        // A build sold on its own (a Kaitan version priced separately from the
        // Normal one) opts out of Premier by setting maps.premier_included = 0.
        // Only reached when "*" is what matched, so ordinary joins pay nothing.
        if (permission.map_name === "*") {
            const row = await prisma.maps.findFirst({
                where: { map_name: map },
                select: { premier_included: true },
            });
            if (row?.premier_included === false) return fail("No Permission", 403);
        }

        // First run on a machine claims the HWID; after that it is pinned. The
        // claim is conditional in SQL so two machines racing cannot each
        // overwrite the other's id and both end up believing they own the key.
        const stored = user.hwid ?? "";
        if (hwid !== "") {
            if (stored === "") {
                const claimed = await prisma.whitelist_tokens.updateMany({
                    where: {
                        token: user.token,
                        is_active: true,
                        OR: [{ hwid: null }, { hwid: "" }],
                    },
                    data: { hwid },
                });
                if (claimed.count === 0) {
                    const fresh = await prisma.whitelist_tokens.findFirst({
                        where: { token: user.token, is_active: true },
                        select: { hwid: true },
                    });
                    if (!sameHwid(fresh?.hwid ?? "", hwid)) return failed(ip, "Invalid HWID", 403);
                }
            } else if (!sameHwid(stored, hwid)) {
                return failed(ip, "Invalid HWID", 403);
            }
        }

        const ips = distinctIn("check:key-ips", user.token, ip, SHARE_WINDOW_MS);
        if (ips.length >= SHARE_IPS) {
            const lock = process.env.KEY_SHARE_LOCK === "1";
            console.warn(`[whitelist/check] key used from ${ips.length} IPs in 30 min: key=${user.token} ips=${ips.join(",")} lock=${lock}`);
            if (once("check:share-alert", user.token, 60 * MINUTE)) {
                const unix = Math.floor(Date.now() / 1000);
                void sendAlert("Key Sharing Suspected", [
                    "### Detection",
                    `> **IPs (30 min):** ${code(ips.join(", "))}`,
                    `> **Map:** ${code(map)}`,
                    `> **Action:** ${code(lock ? "refused" : "alert only")}`,
                    `> **Time:** <t:${unix}:F> (<t:${unix}:R>)`,
                    "",
                    "### License",
                    `> **Owner:** ${user.discord_name} (${user.discord_id.toString()})`,
                    `> **Key:** ${code(user.token)}`,
                    `> **HWID:** ${code(hwid)}`,
                ], "Valkyrie Hub // Key Guard");
            }
            if (lock) return fail("Invalid HWID", 403);
        }

        return out({
            valid: true,
            discord_id: user.discord_id.toString(),
            discord_name: user.discord_name,
            map_name: map,
            product: params.product || null,
            premium: permission.map_name === "*",
            expires_at: permission.expires_at ? permission.expires_at.toISOString() : null,
            // The right to fetch this map's script from /api/raw for the next
            // two minutes, from this HWID only. `map` is what the permission
            // row above was found for, so a ticket can only name a map this
            // key is licensed for -- whatever product/map string was sent.
            ticket: issueTicket(map, hwid),
        });
    } catch (error) {
        console.error("[whitelist/check]", error);
        return fail("DB connection failed", 500);
    }
}
