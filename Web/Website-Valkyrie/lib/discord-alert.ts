/**
 * Owner alerts posted to DUMP_ALERT_WEBHOOK, in the same card the ProjectV bot
 * uses for its logs (bot.py card()): a Components V2 container holding one
 * text block, so no colour stripe -- a plain embed always gets one. If Discord
 * refuses the card the alert still goes out as a plain embed.
 */

const USERNAME = "Valkyrie Hub // Dump Guard";

/** Inline-code a value for the card, never breaking out of the backticks. */
export function code(v: string) {
    return `\`${(v || "-").replace(/`/g, "'")}\``;
}

export async function sendAlert(title: string, lines: string[], footer = USERNAME): Promise<void> {
    const webhook = process.env.DUMP_ALERT_WEBHOOK || "";
    if (!webhook) return;

    const body = lines.join("\n");
    const text = [`## ${title}`, body, "", `-# ${footer}`].join("\n").slice(0, 4000);
    const send = (url: URL | string, payload: object) => fetch(url, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ username: USERNAME, ...payload }),
        signal: AbortSignal.timeout(6000),
        cache: "no-store",
    });

    try {
        const url = new URL(webhook);
        url.searchParams.set("with_components", "true");
        const res = await send(url, {
            flags: 1 << 15, // IS_COMPONENTS_V2
            components: [{ type: 17, components: [{ type: 10, content: text }] }],
        });
        if (!res.ok) {
            console.warn(`[discord-alert] card rejected: ${res.status} ${(await res.text()).slice(0, 500)}`);
            await send(webhook, { embeds: [{ title, description: body.slice(0, 4000) }] });
        }
    } catch (err) {
        console.warn(`[discord-alert] failed: ${err instanceof Error ? err.message : String(err)}`);
    }
}
