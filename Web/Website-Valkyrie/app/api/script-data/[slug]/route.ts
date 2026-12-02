import { NextResponse } from "next/server";
import { scriptAccess } from "@/lib/script-access";
import { verifyLaunch } from "@/lib/script-ticket";
import { scriptDataPayload } from "@/lib/script-data";

// Serves a hub's measured data tables (lib/script-data) at runtime, so they
// never ship inside the client script (lib/script-data.ts explains why). Hands
// a table back only for a live, unexpired, HWID-bound launch -- the same gate
// /api/whitelist/launch uses -- encrypted under that launch's body key, which
// the running script already holds as its beacon. A leaked file whose launch
// has expired, or that never had a licence, gets nothing. Stateless HMAC check,
// no database.

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

const NO_STORE = {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store, no-cache, must-revalidate",
} as const;

export async function GET(
    req: Request,
    { params }: { params: Promise<{ slug: string }> },
) {
    const { slug } = await params;
    const query = new URL(req.url).searchParams;
    const access = scriptAccess(slug);
    const key = (query.get("key") || "").trim();
    const valid = access.kind === "licensed"
        && /^[a-z]{1,8}$/.test(key)
        && verifyLaunch(query.get("k"), access.map, query.get("hwid"));
    const data = valid ? scriptDataPayload(slug, key, query.get("k")) : null;
    return NextResponse.json(data ? { valid: true, data } : { valid: false }, { headers: NO_STORE });
}
