/**
 * Sliding-window counters kept in this process's memory.
 *
 * Passenger runs several processes and each keeps its own counters, so a
 * limit here is per process: an abuser spread across all of them gets a few
 * times the stated allowance. That is fine for what these guard (brute force,
 * alert spam, key sharing) -- the point is to make abuse slow and visible, not
 * to count exactly. Nothing here touches the database.
 */

type Window = { hits: number[] };

const buckets = new Map<string, Map<string, Window>>();

function bucket(name: string) {
    let found = buckets.get(name);
    if (!found) {
        found = new Map();
        buckets.set(name, found);
    }
    return found;
}

function prune(windows: Map<string, Window>, now: number, windowMs: number) {
    // Cheap housekeeping: only when the map grows, so the hot path stays O(1).
    if (windows.size < 5000) return;
    for (const [key, win] of windows) {
        if (win.hits.length === 0 || now - win.hits[win.hits.length - 1] > windowMs) windows.delete(key);
    }
}

/** Hits for `key` inside the last `windowMs`, without recording one. */
export function hitsIn(name: string, key: string, windowMs: number): number {
    const win = bucket(name).get(key);
    if (!win) return 0;
    const now = Date.now();
    win.hits = win.hits.filter((t) => now - t < windowMs);
    return win.hits.length;
}

/** Records a hit for `key` and returns how many fall inside the last `windowMs`. */
export function hit(name: string, key: string, windowMs: number): number {
    const windows = bucket(name);
    const now = Date.now();
    prune(windows, now, windowMs);
    const win = windows.get(key) ?? { hits: [] };
    win.hits = win.hits.filter((t) => now - t < windowMs);
    win.hits.push(now);
    windows.set(key, win);
    return win.hits.length;
}

/**
 * Distinct values seen for `key` inside the last `windowMs` (e.g. the IPs a
 * licence key was used from), after recording `value`.
 */
const seen = new Map<string, Map<string, number>>();

export function distinctIn(name: string, key: string, value: string, windowMs: number): string[] {
    const id = `${name}\u0000${key}`;
    const now = Date.now();
    const values = seen.get(id) ?? new Map<string, number>();
    values.set(value, now);
    for (const [v, t] of values) if (now - t >= windowMs) values.delete(v);
    seen.set(id, values);
    if (seen.size > 20000) {
        for (const [k, vs] of seen) {
            let fresh = false;
            for (const t of vs.values()) if (now - t < windowMs) { fresh = true; break; }
            if (!fresh) seen.delete(k);
        }
    }
    return [...values.keys()];
}

/** True once per `everyMs` for `key`; used to keep repeated alerts from flooding Discord. */
export function once(name: string, key: string, everyMs: number): boolean {
    if (hitsIn(name, key, everyMs) > 0) return false;
    hit(name, key, everyMs);
    return true;
}
