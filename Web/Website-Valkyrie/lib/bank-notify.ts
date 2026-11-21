// Parsing for the bank notifications MacroDroid forwards to
// /api/topup/macrodroid. Kept free of imports so `node --test` can load it
// directly (see tests/bank-notify.test.mjs).

/**
 * The transfer amount in a notification, or null when there is none.
 *
 * An explicit `amount` field wins. Otherwise the text is searched, preferring a
 * number written right before "บาท"/"THB" or after "฿": banks also print times
 * like "20.40 น.", and a bare "first decimal number" rule would read that as the
 * amount. Only numbers with satang count, since the satang is the matching code.
 */
export function extractAmount(body: unknown, rawText = ""): number | null {
    const b = (body ?? {}) as Record<string, unknown>;

    const direct = Number(String(b.amount ?? "").replace(/[^\d.]/g, ""));
    if (Number.isFinite(direct) && direct > 0) return direct;

    const text = String(b.text ?? b.ref ?? rawText ?? "").replace(/,/g, "");
    const patterns = [
        /(\d+\.\d{1,2})\s*(?:บาท|THB)/i,
        /฿\s*(\d+\.\d{1,2})/,
        /(\d+\.\d{1,2})/,
    ];

    for (const pattern of patterns) {
        const m = text.match(pattern);
        if (!m) continue;
        const n = Number(m[1]);
        if (Number.isFinite(n) && n > 0) return n;
    }

    return null;
}

/**
 * The request body as an object, plus the raw text it came from.
 *
 * MacroDroid pastes the notification straight into a JSON template, so a quote
 * or a line break in the bank's text produces invalid JSON. That used to drop
 * the notification without a trace; now the raw text is still searched for the
 * amount.
 */
export function parseBody(raw: string): { body: Record<string, unknown>; rawText: string; json: boolean } {
    try {
        const parsed = JSON.parse(raw);
        if (parsed && typeof parsed === "object") return { body: parsed, rawText: raw, json: true };
    } catch {
        // fall through: keep the raw text so the amount can still be read
    }
    return { body: {}, rawText: raw, json: false };
}

/** Same notification text, ignoring whitespace differences a resend may add. */
export function sameNotification(a: string | null | undefined, b: string | null | undefined): boolean {
    if (!a || !b) return false;
    const norm = (s: string) => s.replace(/\s+/g, " ").trim();
    return norm(a) === norm(b);
}
