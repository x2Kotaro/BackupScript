import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { controlValue, isOnline } from "@/lib/kaitan";
import { getRun } from "@/lib/kaitan-store";
import { markWatching, queueCommand } from "@/lib/kaitan-control";

export const dynamic = "force-dynamic";

/**
 * POST /api/kaitan/accounts/[robloxId]/control
 *
 *   { action: "watch", repeat: [{ id, flag, value }] }   the control window is open (sent every few seconds),
 *                                                       with the commands it is still waiting on
 *   { action: "set", flag, value }                      change one of the script's controls; a button takes no value
 *
 * Both answer the commands still waiting here, so the window can tell which of
 * its changes are on their way. When this instance has the account's latest
 * report, a value is checked against the control it describes and refused
 * while the script is offline; when the report went to another instance, only
 * the value's shape is checked and the script checks the rest itself.
 */
export async function POST(req: Request, { params }: { params: Promise<{ robloxId: string }> }) {
    const { robloxId } = await params;
    const session = await getServerSession(authOptions);
    const owner = (session?.user as any)?.discordId as string | undefined;

    if (!owner) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    if (!/^\d{1,20}$/.test(robloxId)) {
        return NextResponse.json({ error: "Not found" }, { status: 404 });
    }

    const run = getRun(owner, robloxId);
    const body = await req.json().catch(() => ({}));

    if (body?.action === "set") {
        const flag = typeof body?.flag === "string" ? body.flag : "";

        if (run && !isOnline(run.lastSeenAt)) {
            return NextResponse.json({ error: "สคริปต์ออฟไลน์อยู่ สั่งไม่ได้" }, { status: 409 });
        }

        const value = controlValue(run?.state, flag, body?.value ?? null);

        if (value === undefined) {
            return NextResponse.json({ error: "ค่านี้ใช้ไม่ได้กับฟังก์ชันนี้" }, { status: 400 });
        }

        return NextResponse.json(queueCommand(owner, robloxId, flag, value));
    }

    if (body?.action === "watch") {
        return NextResponse.json({ pending: markWatching(owner, robloxId, body?.repeat, run?.state) });
    }

    return NextResponse.json({ error: "Unknown action" }, { status: 400 });
}
