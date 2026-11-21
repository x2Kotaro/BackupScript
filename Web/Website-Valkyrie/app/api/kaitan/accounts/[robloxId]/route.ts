import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { deleteRun, getRun } from "@/lib/kaitan-store";
import { runDetailPayload } from "@/lib/kaitan-detail";

export const dynamic = "force-dynamic";

async function owner(): Promise<string | null> {
    const session = await getServerSession(authOptions);

    return ((session?.user as any)?.discordId as string | undefined) ?? null;
}

/** GET /api/kaitan/accounts/[robloxId] — everything one run has reported. */
export async function GET(_req: Request, { params }: { params: Promise<{ robloxId: string }> }) {
    const { robloxId } = await params;
    const discordId = await owner();

    if (!discordId) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const run = getRun(discordId, robloxId);

    if (!run) {
        return NextResponse.json({ error: "Not found" }, { status: 404 });
    }

    return NextResponse.json(runDetailPayload(run));
}

/** DELETE /api/kaitan/accounts/[robloxId] — forget a run now instead of waiting. */
export async function DELETE(_req: Request, { params }: { params: Promise<{ robloxId: string }> }) {
    const { robloxId } = await params;
    const discordId = await owner();

    if (!discordId) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    if (!deleteRun(discordId, robloxId)) {
        return NextResponse.json({ error: "Not found" }, { status: 404 });
    }

    return NextResponse.json({ ok: true });
}
