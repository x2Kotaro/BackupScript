import crypto from "crypto";
import { controlValue, type ControlValue, type KaitanState } from "@/lib/kaitan";
import { isWatched } from "@/lib/kaitan-live";

/**
 * Control Script: the account page changes a script's settings — switches,
 * sliders, dropdowns, text boxes — and presses its buttons.
 *
 * The site cannot reach into a Roblox client, so a change is a command left
 * here for the script to collect. It asks on every report (every 15 s), and
 * every 2 s while someone has the control window open — the page marks itself
 * as watching, and the reply tells the script to speed up.
 *
 * Kept in process memory next to the runs (lib/kaitan-store.ts), no database.
 * With several server instances the page and the script may reach different
 * ones, so the page is the one that remembers: it keeps every command it sent
 * until done and repeats them on each "watch" ping, and whichever instance the
 * ping lands on queues the ones it has not seen. Sooner or later the instance
 * the script asks has them. Repeats are harmless — a command keeps its id, the
 * script applies an id once and acknowledges it every time it sees it, and an
 * instance that got the acknowledgement stops handing it out (and reports it
 * as done to the page).
 */

export interface ControlCommand {
    id: string;
    flag: string;
    value: ControlValue;
    /** when the page made the change (ms) — repeats keep it, so the newest change to a control always wins */
    at: number;
}

interface ControlState {
    commands: ControlCommand[];
    /** id -> when the script acknowledged it, so a repeat from the page is not queued again */
    acked: Map<string, number>;
    watchUntil: number;
}

/** A command the script never picked up is dropped after this. */
const COMMAND_TTL_MS = 2 * 60_000;
/** Remember acknowledged ids a bit longer than the page keeps repeating them. */
const ACKED_TTL_MS = 5 * 60_000;
/** How long one "the window is open" ping keeps the script polling fast. */
const WATCH_MS = 30_000;
const MAX_PER_ACCOUNT = 30;

const globalRef = globalThis as unknown as { __kaitanControl?: Map<string, ControlState> };
const controls: Map<string, ControlState> = globalRef.__kaitanControl ?? new Map();

if (!globalRef.__kaitanControl) {
    globalRef.__kaitanControl = controls;
}

function keyOf(owner: string, robloxId: string): string {
    return `${owner}:${robloxId}`;
}

function stateOf(owner: string, robloxId: string): ControlState {
    const key = keyOf(owner, robloxId);
    let state = controls.get(key);

    // (an entry left by an older version of this file, after a hot reload, is started over)
    if (!state || !(state.acked instanceof Map)) {
        state = { commands: [], acked: new Map(), watchUntil: 0 };
        controls.set(key, state);
    }

    const now = Date.now();
    state.commands = state.commands.filter((command) => command.at >= now - COMMAND_TTL_MS);
    for (const [id, at] of state.acked) {
        if (at < now - ACKED_TTL_MS) state.acked.delete(id);
    }

    return state;
}

function publicCommands(state: ControlState) {
    return state.commands.map(({ id, flag, value, at }) => ({ id, flag, value, at }));
}

function add(state: ControlState, command: ControlCommand): void {
    if (state.acked.has(command.id) || state.commands.some((existing) => existing.id === command.id)) return;

    // a newer change to the same control replaces the older one (buttons excepted: two presses are two presses)
    if (command.value !== null) {
        if (state.commands.some((existing) => existing.flag === command.flag && existing.at > command.at)) return;
        state.commands = state.commands.filter((existing) => existing.flag !== command.flag);
    }

    state.commands.push(command);
    state.commands = state.commands.slice(-MAX_PER_ACCOUNT);
}

/** Queue a change made on the page. Answers the new command and everything still waiting here. */
export function queueCommand(owner: string, robloxId: string, flag: string, value: ControlValue) {
    const state = stateOf(owner, robloxId);
    const command: ControlCommand = { id: crypto.randomUUID(), flag, value, at: Date.now() };

    add(state, command);
    state.watchUntil = Date.now() + WATCH_MS;

    return { command: { id: command.id, flag, value, at: command.at }, pending: publicCommands(state) };
}

/**
 * The control window is open: ask the script to poll every 2 s for a while, and
 * queue the commands the page is still waiting on that this instance has not
 * seen (each re-checked like a fresh one). Answers what is still waiting here —
 * a repeated id missing from the answer has been applied.
 */
export function markWatching(owner: string, robloxId: string, repeats: unknown, report: KaitanState | undefined) {
    const state = stateOf(owner, robloxId);
    const now = Date.now();

    state.watchUntil = now + WATCH_MS;

    for (const raw of Array.isArray(repeats) ? repeats.slice(0, MAX_PER_ACCOUNT) : []) {
        const id = typeof raw?.id === "string" && /^[0-9a-f-]{36}$/.test(raw.id) ? raw.id : null;
        const flag = typeof raw?.flag === "string" ? raw.flag : "";
        const value = id ? controlValue(report, flag, raw?.value ?? null) : undefined;
        const at = Number(raw?.at);

        // made too long ago (or "in the future") = not taken
        if (id && value !== undefined && at >= now - COMMAND_TTL_MS && at <= now + 5_000) add(state, { id, flag, value, at });
    }

    return publicCommands(state);
}

/** What the script gets back: the commands to apply and whether to poll fast. Drops what it says it has applied first. */
export function controlReply(owner: string, robloxId: string, acks: unknown) {
    const state = stateOf(owner, robloxId);
    const now = Date.now();

    for (const id of Array.isArray(acks) ? acks.slice(0, 100) : []) {
        if (typeof id === "string" && id.length <= 64) state.acked.set(id, now);
    }

    state.commands = state.commands.filter((command) => !state.acked.has(command.id));

    const commands = publicCommands(state);

    // live = the account page is open over SSE: the script reports every second while it is
    const live = isWatched(owner, robloxId);

    return { commands, fast: live || state.watchUntil > now || commands.length > 0, ...(live ? { live: true } : {}) };
}
