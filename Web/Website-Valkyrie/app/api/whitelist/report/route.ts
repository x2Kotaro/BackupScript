import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { clientIp } from "@/lib/client-ip";
import { code, sendAlert } from "@/lib/discord-alert";
import { hit, once } from "@/lib/rate-limit";

// Abuse log for the loader's dump guard. The loader POSTs here when it catches a
// hook on loadstring/__namecall (a dump attempt); the server records the public
// IP it already sees on the request -- never an IP the client reports, which
// could be forged -- ties it to the key/Discord that owns the session, and
// alerts the owner's Discord so the key can be banned and the IP blocked.
//
// A public IP identifies the connection and a rough ISP/area, NOT a street
// address. This is abuse enforcement, not location tracking.

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

const NO_STORE = {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
} as const;

const MINUTE = 60_000;

export async function POST(req: Request) {
    const ip = clientIp(req.headers, "unknown");

    // Anyone can POST here, so a flood is cut off before any database work.
    if (hit("report:ip", ip, 10 * MINUTE) > 10) {
        return NextResponse.json({ ok: true }, { headers: NO_STORE });
    }

    let body: Record<string, unknown> = {};
    try { body = await req.json(); } catch { body = {}; }
    const str = (v: unknown, n = 120) => (typeof v === "string" ? v : typeof v === "number" ? String(v) : "").slice(0, n);

    const token = str(body.token, 191);
    const hwid = str(body.hwid, 255);
    const reason = str(body.reason, 64) || "hook";
    const place = str(body.place, 32);
    const job = str(body.job, 64);

    // Best-effort owner lookup; a dump attempt with a stolen/edited key still logs.
    let who = "";
    if (token) {
        try {
            const row = await prisma.whitelist_tokens.findFirst({
                where: { token },
                select: { discord_id: true, discord_name: true },
            });
            if (row) who = `${row.discord_name} (${row.discord_id.toString()})`;
        } catch { /* logging must never throw */ }
    }

    console.warn(`[whitelist/report] dump guard tripped: reason=${reason} ip=${ip} who=${who || "unknown"} key=${token} hwid=${hwid} place=${place} job=${job}`);

    // Discord only hears about reports that name a real licence: the loader
    // always sends the key it is running with, so a report without one is
    // someone poking the endpoint, and it stays in the server log. One card per
    // key + reason every ten minutes, however often the guard fires.
    if (who && once("report:alert", `${token}|${reason}`, 10 * MINUTE)) {
        const unix = Math.floor(Date.now() / 1000);
        await sendAlert("Dump Guard Tripped", [
            "### Detection",
            `> **Reason:** ${code(reason)}`,
            `> **IP:** ${code(ip)}`,
            `> **Time:** <t:${unix}:F> (<t:${unix}:R>)`,
            "",
            "### License",
            `> **Owner:** ${who}`,
            `> **Key:** ${code(token)}`,
            `> **HWID:** ${code(hwid)}`,
            "",
            "### Session",
            `- **Place:** ${code(place)}`,
            `- **Job:** ${code(job)}`,
        ]);
    }

    return NextResponse.json({ ok: true }, { headers: NO_STORE });
}
