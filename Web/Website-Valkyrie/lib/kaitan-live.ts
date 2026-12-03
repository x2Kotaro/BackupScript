import { EventEmitter } from "node:events";

/**
 * Live push for the account page: every report that lands in the store is
 * handed to the pages that have that account open over Server-Sent Events,
 * and the number of open pages tells the script whether to report fast.
 *
 * Process memory like the store itself (see kaitan-store.ts): with several
 * instances a page only hears reports that reached its own instance.
 */

interface LiveHub {
    bus: EventEmitter;
    viewers: Map<string, number>;
}

const globalRef = globalThis as unknown as { __kaitanLive?: LiveHub };
const hub: LiveHub = globalRef.__kaitanLive ?? { bus: new EventEmitter(), viewers: new Map() };

if (!globalRef.__kaitanLive) {
    hub.bus.setMaxListeners(0);
    globalRef.__kaitanLive = hub;
}

function keyOf(owner: string, robloxId: string): string {
    return `${owner}:${robloxId}`;
}

/** A report for this account was stored. */
export function publishRun(owner: string, robloxId: string): void {
    hub.bus.emit(keyOf(owner, robloxId));
}

/** Someone has this account's page open: called on every new report until the returned function is called. */
export function watchRun(owner: string, robloxId: string, onReport: () => void): () => void {
    const key = keyOf(owner, robloxId);
    let open = true;

    hub.bus.on(key, onReport);
    hub.viewers.set(key, (hub.viewers.get(key) ?? 0) + 1);

    return () => {
        if (!open) return;
        open = false;
        hub.bus.off(key, onReport);

        const left = (hub.viewers.get(key) ?? 1) - 1;
        if (left > 0) hub.viewers.set(key, left);
        else hub.viewers.delete(key);
    };
}

/** Whether any page has this account open right now (the script then reports every second). */
export function isWatched(owner: string, robloxId: string): boolean {
    return (hub.viewers.get(keyOf(owner, robloxId)) ?? 0) > 0;
}
