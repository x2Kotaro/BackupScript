import { NextResponse } from "next/server";
import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { apiKeyFor, sendDiscordWebhook } from "@/lib/kaitan";

export const dynamic = "force-dynamic";

/**
 * GET /api/kaitan/settings — the user's API key.
 *
 * The key is derived from the Discord id, not looked up, so this is the same
 * value every time and there is nothing to save. The webhook URL is not here
 * on purpose: it lives in the script's own config, because the script is what
 * sends the notification.
 */
export async function GET() {
    const session = await getServerSession(authOptions);
    const discordId = (session?.user as any)?.discordId as string | undefined;

    if (!discordId) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        return NextResponse.json({ apiKey: apiKeyFor(discordId) });
    } catch {
        return NextResponse.json({ error: "Server key secret not configured" }, { status: 500 });
    }
}

/**
 * POST /api/kaitan/settings — { action: "test", webhookUrl }
 *
 * Sends one embed so the user can see their webhook work before pasting it
 * into the script. The URL is not stored; it is used for this one request and
 * forgotten.
 */
export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const discordId = (session?.user as any)?.discordId as string | undefined;

    if (!discordId) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const body = await req.json().catch(() => ({}));

    if (body?.action !== "test") {
        return NextResponse.json({ error: "Unknown action" }, { status: 400 });
    }

    const url = typeof body?.webhookUrl === "string" ? body.webhookUrl.trim() : "";

    if (url === "") {
        return NextResponse.json({ error: "ยังไม่ได้ใส่ Webhook URL" }, { status: 400 });
    }

    const sent = await sendDiscordWebhook(url, {
        title: "🔔 ทดสอบการแจ้งเตือน",
        description: "ถ้าเห็นข้อความนี้ webhook สามารถใช้งานได้",
    });

    if (!sent) {
        return NextResponse.json({ error: "ส่งไม่สำเร็จ — ตรวจ URL อีกครั้ง" }, { status: 400 });
    }

    return NextResponse.json({ ok: true });
}
