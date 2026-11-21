/**
 * The connecting client's IP.
 *
 * With Cloudflare proxying (orange cloud) in front of Plesk, CF sets
 * CF-Connecting-IP to the real client and OVERWRITES whatever the client sent,
 * so it is the one trustworthy source of the client address. It is only trusted
 * because the origin is locked to accept connections from Cloudflare's IP ranges
 * alone (Plesk firewall allowlist / Authenticated Origin Pulls -- see
 * docs/cloudflare.md): a request that reached Plesk directly could forge this
 * header, but the firewall refuses such requests before they get here. Without
 * that lock, do NOT trust CF-Connecting-IP.
 *
 * Fallback chain for before Cloudflare is enabled: nginx (Plesk, in front of
 * Passenger) APPENDS the address it accepted the connection from to
 * X-Forwarded-For, after whatever the client already put there. So the header
 * reads "<anything the client wrote>, <real address>" and only the LAST entry
 * is trustworthy -- the first one is whatever the client chose to send. Measured
 * on production 2026-10-15: a request sent with `X-Forwarded-For: 203.0.113.7`
 * arrived as "203.0.113.7, <real IP>", and reading entry [0] logged the forged
 * address. X-Real-IP is only a fallback for when no X-Forwarded-For arrives.
 */
export function clientIp<T extends string | null>(
    headers: { get(name: string): string | null },
    fallback: T,
): string | T {
    const cf = headers.get("cf-connecting-ip");
    if (cf) {
        const addr = cf.trim();
        if (addr) return addr;
    }

    const xff = headers.get("x-forwarded-for");
    if (xff) {
        const parts = xff.split(",").map((part) => part.trim()).filter(Boolean);
        if (parts.length > 0) return parts[parts.length - 1];
    }
    return headers.get("x-real-ip") || fallback;
}
