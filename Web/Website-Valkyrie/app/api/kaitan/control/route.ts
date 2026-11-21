import { NextResponse } from "next/server";
import { ownerOfScriptKey } from "@/lib/kaitan";
import { controlReply } from "@/lib/kaitan-control";

export const dynamic = "force-dynamic";

/**
 * POST /api/kaitan/control — { userId, acks }
 *
 * Called by the script, not a browser: the light-weight "anything for me?" it
 * sends every 2 s while someone has the Control Script window open. Same key as
 * /api/kaitan/report. Answers the commands still waiting and whether to keep
 * polling fast; the full report keeps going on its own 15 s beat.
 */
export async function POST(req: Request) {
    const owner = await ownerOfScriptKey(req.headers.get("x-valkyrie-key"));

    if (owner === "secret") {
        return NextResponse.json({ error: "Server key secret not configured" }, { status: 500 });
    }

    if (!owner) {
        return NextResponse.json({ error: "Invalid key" }, { status: 401 });
    }

    const body = await req.json().catch(() => null);
    const robloxId = String(body?.userId ?? "");

    if (!/^\d+$/.test(robloxId)) {
        return NextResponse.json({ error: "userId must be a Roblox user id" }, { status: 400 });
    }

    // no run check: the report may have reached another instance, and the
    // queue is keyed by this key's owner, so nobody else's commands can show up
    return NextResponse.json(controlReply(owner, robloxId, body?.acks));
}
