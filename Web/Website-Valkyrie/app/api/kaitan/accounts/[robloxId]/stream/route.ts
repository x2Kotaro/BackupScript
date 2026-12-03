import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { getRun } from "@/lib/kaitan-store";
import { runDetailPayload } from "@/lib/kaitan-detail";
import { readShared, watchRun } from "@/lib/kaitan-live";

export const dynamic = "force-dynamic";
export const runtime = "nodejs";

/** A named ping this often: keeps proxies from closing the stream and tells the page it is still alive. */
const PING_MS = 10_000;
/** How often the payload other processes write is checked. */
const SHARED_MS = 400;
/** Each stream is closed after this and the browser reconnects, so a half-dead socket cannot linger. */
const LIFETIME_MS = 5 * 60_000;

/**
 * GET /api/kaitan/accounts/[robloxId]/stream — Server-Sent Events.
 *
 * Sends the account page payload whenever the script reports, whichever app
 * process the report reached (see kaitan-live.ts). While a stream is open the
 * report reply carries `live`, and the script reports every second.
 * A process that holds nothing for the account yet stays quiet (pings only)
 * until the first report arrives; the page keeps polling until it gets data.
 */
export async function GET(req: Request, { params }: { params: Promise<{ robloxId: string }> }) {
    const { robloxId } = await params;
    const session = await getServerSession(authOptions);
    const owner = ((session?.user as any)?.discordId as string | undefined) ?? null;

    if (!owner) return new Response("Unauthorized", { status: 401 });
    if (!/^\d+$/.test(robloxId)) return new Response("Bad id", { status: 400 });

    const encoder = new TextEncoder();
    let close = () => {};

    const stream = new ReadableStream<Uint8Array>({
        start(controller) {
            let closed = false;
            let lastSeen = "";
            let sharedAt = 0;

            const write = (text: string) => {
                if (closed) return;
                try {
                    controller.enqueue(encoder.encode(text));
                } catch {
                    close();
                }
            };

            // only ever send something newer than what this page already has
            const sendJson = (json: string, seen: string) => {
                if (!seen || seen <= lastSeen) return;
                lastSeen = seen;
                write(`data: ${json}\n\n`);
            };

            const sendLocal = () => {
                const run = getRun(owner, robloxId);
                if (!run) return;
                const payload = runDetailPayload(run);
                sendJson(JSON.stringify(payload), payload.account.lastSeenAt);
            };

            const sendShared = () => {
                const shared = readShared(owner, robloxId, sharedAt);
                if (!shared) return;
                sharedAt = shared.at;
                const seen = /"lastSeenAt":"([^"]+)"/.exec(shared.json)?.[1] ?? "";
                sendJson(shared.json, seen);
            };

            const unwatch = watchRun(owner, robloxId, sendLocal);
            const poll = setInterval(sendShared, SHARED_MS);
            const ping = setInterval(() => write("event: ping\ndata: {}\n\n"), PING_MS);
            const end = setTimeout(() => close(), LIFETIME_MS);

            close = () => {
                if (closed) return;
                closed = true;
                unwatch();
                clearInterval(poll);
                clearInterval(ping);
                clearTimeout(end);
                req.signal.removeEventListener("abort", close);
                try {
                    controller.close();
                } catch {}
            };

            req.signal.addEventListener("abort", close);
            // padding past any small proxy buffer, then the reconnect delay and a first ping
            write(`:${" ".repeat(2048)}\n\nretry: 1000\n\nevent: ping\ndata: {}\n\n`);
            sendLocal();
            sendShared();
        },
        cancel() {
            close();
        },
    });

    return new Response(stream, {
        headers: {
            "Content-Type": "text/event-stream; charset=utf-8",
            // no-transform also keeps Next's gzip from buffering the stream
            "Cache-Control": "no-cache, no-transform",
            Connection: "keep-alive",
            // nginx / Passenger: pass each event through instead of buffering
            "X-Accel-Buffering": "no",
        },
    });
}
