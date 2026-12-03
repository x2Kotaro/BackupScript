import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { getRun } from "@/lib/kaitan-store";
import { runDetailPayload } from "@/lib/kaitan-detail";
import { watchRun } from "@/lib/kaitan-live";

export const dynamic = "force-dynamic";
export const runtime = "nodejs";

/** A comment line this often keeps proxies and the layer-7 firewall from closing an idle stream. */
const PING_MS = 20_000;
/** Each stream is closed after this and the browser reconnects, so a half-dead socket cannot linger. */
const LIFETIME_MS = 5 * 60_000;

/**
 * GET /api/kaitan/accounts/[robloxId]/stream — Server-Sent Events.
 *
 * Sends the same payload as GET /api/kaitan/accounts/[robloxId] at once, then
 * again every time the script reports. While a stream is open the report reply
 * carries `live`, and the script reports every second instead of every 15 s.
 * `event: gone` = the run is no longer held (deleted or expired).
 */
export async function GET(req: Request, { params }: { params: Promise<{ robloxId: string }> }) {
    const { robloxId } = await params;
    const session = await getServerSession(authOptions);
    const owner = ((session?.user as any)?.discordId as string | undefined) ?? null;

    if (!owner) return new Response("Unauthorized", { status: 401 });
    if (!getRun(owner, robloxId)) return new Response("Not found", { status: 404 });

    const encoder = new TextEncoder();
    let close = () => {};

    const stream = new ReadableStream<Uint8Array>({
        start(controller) {
            let closed = false;

            const write = (text: string) => {
                if (closed) return;
                try {
                    controller.enqueue(encoder.encode(text));
                } catch {
                    close();
                }
            };

            const send = () => {
                const run = getRun(owner, robloxId);

                if (!run) {
                    write("event: gone\ndata: {}\n\n");
                    close();
                    return;
                }
                write(`data: ${JSON.stringify(runDetailPayload(run))}\n\n`);
            };

            const unwatch = watchRun(owner, robloxId, send);
            const ping = setInterval(() => write(": ping\n\n"), PING_MS);
            const end = setTimeout(() => close(), LIFETIME_MS);

            close = () => {
                if (closed) return;
                closed = true;
                unwatch();
                clearInterval(ping);
                clearTimeout(end);
                req.signal.removeEventListener("abort", close);
                try {
                    controller.close();
                } catch {}
            };

            req.signal.addEventListener("abort", close);
            write("retry: 1000\n\n");
            send();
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
            // nginx (Plesk): pass each event through instead of buffering
            "X-Accel-Buffering": "no",
        },
    });
}
