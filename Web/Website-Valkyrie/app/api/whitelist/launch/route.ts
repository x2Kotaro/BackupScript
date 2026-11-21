import { NextResponse } from "next/server";
import { scriptAccess } from "@/lib/script-access";
import { verifyLaunch, bodyKey } from "@/lib/script-ticket";

// Answers the launch guard at the top of every licensed script (lib/script-guard.ts):
// is this launch token one the site issued for this script and machine, and is
// it still inside its five minutes? Stateless -- an HMAC check, no database.

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

const NO_STORE = {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store, no-cache, must-revalidate",
} as const;

export async function GET(req: Request) {
    const query = new URL(req.url).searchParams;
    const access = scriptAccess(query.get("slug") || "");
    const valid = access.kind === "licensed"
        && verifyLaunch(query.get("k"), access.map, query.get("hwid"));
    // Hand back the body key only on a valid launch. The sealed stub
    // (lib/script-seal.ts) cannot decrypt without it, so a dumped copy whose
    // token has expired, or that never had a real licence, gets nothing to run.
    const k = valid ? bodyKey(query.get("k")) : 0;
    return NextResponse.json(k ? { valid, k: String(k) } : { valid }, { headers: NO_STORE });
}
