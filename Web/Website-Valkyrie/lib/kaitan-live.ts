import { EventEmitter } from "node:events";
import crypto from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { runDetailPayload } from "@/lib/kaitan-detail";
import type { KaitanRun } from "@/lib/kaitan-store";

/**
 * Live push for the account page (Server-Sent Events).
 *
 * The host (Passenger) runs several app processes and sends each request to
 * the least busy one, so the process holding a page's stream is usually not
 * the one a report lands in. Both sides therefore meet in a small folder on
 * the machine:
 *
 *   <key>.watch   touched every few seconds by every open stream: "someone is
 *                 looking", read by whichever process answers the script
 *   <key>.json    the account page payload, written by the process that
 *                 stored the report, only while the account is watched
 *
 * Within one process the EventEmitter delivers at once; the file covers the rest.
 */

const DIR = path.join(os.tmpdir(), "valkyrie-kaitan-live");
/** A stream re-touches its watch file this often... */
const TOUCH_MS = 3_000;
/** ...and the account counts as watched until the file is this old. */
const WATCH_TTL_MS = 8_000;

interface LiveHub {
    bus: EventEmitter;
    viewers: Map<string, number>;
    watchCache: Map<string, { at: number; until: number }>;
}

const globalRef = globalThis as unknown as { __kaitanLive?: LiveHub };
const hub: LiveHub =
    globalRef.__kaitanLive && globalRef.__kaitanLive.watchCache
        ? globalRef.__kaitanLive
        : { bus: new EventEmitter(), viewers: new Map(), watchCache: new Map() };

if (globalRef.__kaitanLive !== hub) {
    hub.bus.setMaxListeners(0);
    globalRef.__kaitanLive = hub;
}

try {
    fs.mkdirSync(DIR, { recursive: true });
} catch {}

function keyOf(owner: string, robloxId: string): string {
    return crypto.createHash("sha1").update(`${owner}:${robloxId}`).digest("hex");
}

function touch(file: string): void {
    try {
        const now = new Date();
        fs.utimesSync(file, now, now);
    } catch {
        try {
            fs.writeFileSync(file, "");
        } catch {}
    }
}

/** Whether any page, in any process, has this account open right now. */
export function isWatched(owner: string, robloxId: string): boolean {
    const key = keyOf(owner, robloxId);
    if ((hub.viewers.get(key) ?? 0) > 0) return true;

    const now = Date.now();
    const cached = hub.watchCache.get(key);
    if (cached && now - cached.at < 1_000) return cached.until > now;

    let until = 0;
    try {
        until = fs.statSync(path.join(DIR, `${key}.watch`)).mtimeMs + WATCH_TTL_MS;
    } catch {}
    hub.watchCache.set(key, { at: now, until });
    if (hub.watchCache.size > 5_000) hub.watchCache.clear();

    return until > now;
}

/** A report for this account was stored: hand it to open pages here and, when watched, in other processes. */
export function publishRun(owner: string, robloxId: string, run: KaitanRun): void {
    const key = keyOf(owner, robloxId);
    hub.bus.emit(key);

    if (!isWatched(owner, robloxId)) return;

    const file = path.join(DIR, `${key}.json`);
    const temp = `${file}.${process.pid}.tmp`;
    try {
        fs.writeFileSync(temp, JSON.stringify(runDetailPayload(run)));
        fs.renameSync(temp, file);
    } catch {}
}

/** The newest payload another process wrote for this account, if it changed since `afterMs`. */
export function readShared(owner: string, robloxId: string, afterMs: number): { at: number; json: string } | null {
    const file = path.join(DIR, `${keyOf(owner, robloxId)}.json`);
    try {
        const at = fs.statSync(file).mtimeMs;
        if (at <= afterMs) return null;
        return { at, json: fs.readFileSync(file, "utf8") };
    } catch {
        return null;
    }
}

/** Someone has this account's page open: `onReport` runs on every report stored in this process until the returned function is called. */
export function watchRun(owner: string, robloxId: string, onReport: () => void): () => void {
    const key = keyOf(owner, robloxId);
    const watchFile = path.join(DIR, `${key}.watch`);
    let open = true;

    hub.bus.on(key, onReport);
    hub.viewers.set(key, (hub.viewers.get(key) ?? 0) + 1);
    touch(watchFile);
    const timer = setInterval(() => touch(watchFile), TOUCH_MS);

    return () => {
        if (!open) return;
        open = false;
        clearInterval(timer);
        hub.bus.off(key, onReport);

        const left = (hub.viewers.get(key) ?? 1) - 1;
        if (left > 0) hub.viewers.set(key, left);
        else hub.viewers.delete(key);
    };
}
