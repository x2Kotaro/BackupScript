import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { deleteRunEverywhere, findRun } from "@/lib/kaitan-store";
import { forgetBlock, rememberBlock } from "@/lib/kaitan-blocks";
import { DISCONNECT_MINUTES } from "@/lib/kaitan-admin";
import { runDetailPayload } from "@/lib/kaitan-detail";
import { inputErrorMessage, isRecord, oneOf, optionalStr, readJson, str } from "@/lib/security/input";

export const dynamic = "force-dynamic";

const robloxIdOf = async (params: Promise<{ robloxId: string }>) =>
    str((await params).robloxId, "robloxId", { min: 1, max: 20, pattern: /^\d+$/ });

/** GET — one connected run in full (same payload as the owner's page), with its owner. Any admin. */
export async function GET(_req: Request, { params }: { params: Promise<{ robloxId: string }> }) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session);
    if (denied) return denied;

    let robloxId: string;
    try {
        robloxId = await robloxIdOf(params);
    } catch {
        return NextResponse.json({ error: "Invalid Roblox id" }, { status: 400 });
    }

    const found = findRun(robloxId);
    if (!found) return NextResponse.json({ error: "Not connected" }, { status: 404 });

    const owner = await prisma.user.findUnique({
        where: { discordId: found.owner },
        select: { discordId: true, name: true, image: true },
    });

    return NextResponse.json({
        ...runDetailPayload(found.run),
        owner: owner ?? { discordId: found.owner, name: null, image: null },
    });
}

/**
 * POST — any admin.
 *   { action: "disconnect", minutes: 15 | 60 | 360 | 1440 | 10080 | 43200 | null, reason? }
 *       null minutes = until an admin reconnects it
 *   { action: "reconnect" }
 */
export async function POST(req: Request, { params }: { params: Promise<{ robloxId: string }> }) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session);
    if (denied) return denied;

    const body = await readJson(req, { maxBytes: 2_000 });
    let robloxId: string;
    let action: "disconnect" | "reconnect";
    let minutes: number | null = null;
    let reason: string | null = null;
    try {
        robloxId = await robloxIdOf(params);
        if (!isRecord(body)) throw new Error("body");
        action = oneOf(body.action, "action", ["disconnect", "reconnect"] as const);
        if (action === "disconnect") {
            if (body.minutes !== null && body.minutes !== undefined) {
                if (!(DISCONNECT_MINUTES as readonly unknown[]).includes(body.minutes)) {
                    return NextResponse.json({ error: "Invalid duration" }, { status: 400 });
                }
                minutes = body.minutes as number;
            }
            reason = optionalStr(body.reason, "reason", { max: 200 });
        }
    } catch (error) {
        const message = inputErrorMessage(error) ?? "Invalid request";
        return NextResponse.json({ error: message }, { status: 400 });
    }

    if (action === "reconnect") {
        await prisma.kaitanBlock.deleteMany({ where: { robloxId } });
        forgetBlock(robloxId);
        return NextResponse.json({ ok: true, reconnected: true });
    }

    const admin = (session as any).user;
    const found = findRun(robloxId);
    const expiresAt = minutes === null ? null : new Date(Date.now() + minutes * 60_000);
    const data = {
        ownerDiscordId: found?.owner ?? null,
        robloxName: found?.run.robloxName ?? found?.run.displayName ?? null,
        reason,
        blockedBy: String(admin?.discordId || "admin"),
        blockedByName: admin?.name ?? null,
        expiresAt,
    };

    const block = await prisma.kaitanBlock.upsert({
        where: { robloxId },
        create: { robloxId, ...data },
        update: { ...data, createdAt: new Date() },
    });
    rememberBlock(robloxId, expiresAt);
    deleteRunEverywhere(robloxId);

    return NextResponse.json({ ok: true, block });
}
