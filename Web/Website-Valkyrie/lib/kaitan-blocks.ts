import { prisma } from "@/lib/prisma";

/**
 * Roblox accounts an admin disconnected (the KaitanBlock table).
 *
 * /api/kaitan/report is hit every 15 s by every running account, and a
 * per-report query is what once saturated the database. So the active blocks
 * are read as one small list and kept for REFRESH_MS; a block made on this
 * process applies at once, and other processes pick it up within REFRESH_MS.
 * If the database can't be read, the last list read stays in force.
 */

const REFRESH_MS = 10_000;

type Cache = { at: number; blocks: Map<string, number | null>; loading: Promise<void> | null };
const globalRef = globalThis as unknown as { __kaitanBlocks?: Cache };
const cache: Cache = (globalRef.__kaitanBlocks ??= { at: 0, blocks: new Map(), loading: null });

async function refresh(): Promise<void> {
    const rows = await prisma.kaitanBlock.findMany({
        where: { OR: [{ expiresAt: null }, { expiresAt: { gt: new Date() } }] },
        select: { robloxId: true, expiresAt: true },
    });
    cache.blocks = new Map(rows.map((r) => [r.robloxId, r.expiresAt ? r.expiresAt.getTime() : null]));
    cache.at = Date.now();
}

async function current(): Promise<Map<string, number | null>> {
    if (Date.now() - cache.at >= REFRESH_MS) {
        cache.loading ??= refresh()
            .catch((err) => {
                console.error("[kaitan-blocks] refresh failed; keeping the last list:", err);
                cache.at = Date.now(); // don't hammer a struggling database
            })
            .finally(() => { cache.loading = null; });
        await cache.loading;
    }
    return cache.blocks;
}

const live = (until: number | null | undefined) => until === null || (until !== undefined && until > Date.now());

/** The block on this Roblox account, or null when it may report. */
export async function activeBlock(robloxId: string): Promise<{ until: Date | null } | null> {
    const until = (await current()).get(robloxId);
    if (!live(until)) return null;
    return { until: until === null ? null : new Date(until as number) };
}

/** Every Roblox id that is blocked right now. */
export async function blockedIds(): Promise<Set<string>> {
    const blocks = await current();
    return new Set([...blocks].filter(([, until]) => live(until)).map(([id]) => id));
}

/** Apply a block made on this process without waiting for the next refresh. */
export function rememberBlock(robloxId: string, expiresAt: Date | null) {
    cache.blocks.set(robloxId, expiresAt ? expiresAt.getTime() : null);
}

/** Lift a block on this process without waiting for the next refresh. */
export function forgetBlock(robloxId: string) {
    cache.blocks.delete(robloxId);
}
