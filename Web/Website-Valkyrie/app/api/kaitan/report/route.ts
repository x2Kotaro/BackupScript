import { NextResponse } from "next/server";
import {
    MAX_ACCOUNTS_PER_OWNER,
    cleanGenericState,
    fetchRobloxAvatar,
    fetchRobloxUser,
    ownerOfKey,
    ownerOfToken,
    parseMode,
    type KaitanPart,
    type KaitanState,
} from "@/lib/kaitan";
import { deleteRunEverywhere, getRun, putRun } from "@/lib/kaitan-store";
import { activeBlock } from "@/lib/kaitan-blocks";
import { controlReply } from "@/lib/kaitan-control";
import { gameKey, getSettings } from "@/lib/kaitan-settings";
import { carryReply } from "@/lib/kaitan-carry";

export const dynamic = "force-dynamic";

// Generous on purpose: Controls (the Control Script UI) can legitimately run to
// tens of KB, and refusing a real report would drop the run from the dashboard.
const MAX_REPORT_BYTES = 1024 * 1024;

function asString(value: unknown): string | null {
    if (value === undefined || value === null) return null;

    const text = String(value).trim();
    return text.length === 0 || text.length > 200 ? null : text;
}

function asNumber(value: unknown, fallback = 0): number {
    const n = Number(value);
    return Number.isFinite(n) ? n : fallback;
}

/**
 * POST /api/kaitan/report
 *
 * Called by GFCKT.lua, not by a browser. There is no session on this request:
 * the `x-valkyrie-key` header is the whole of the authentication.
 *
 * Two things are accepted there, and both name a Discord account:
 *
 *   vk_<discordId>_<hmac>   issued by the settings page; verified by signature
 *   <licence key>           the key the loader already checked; verified by a
 *                           read on whitelist_tokens
 *
 * The second is why the script's config can ship empty — a run that got past
 * the whitelist is already holding a key nobody had to paste twice.
 *
 * The body's `mode` is "manual" for a run played by hand (แบบธรรมดา) and
 * "kaitan" for the automated grind; a report without it is treated as Kaitan,
 * which is what every script sent before the field existed.
 *
 * Nothing is written to a database — the snapshot goes into memory and expires
 * on its own. Discord notifications are sent by the script, not from here.
 */
export async function POST(req: Request) {
    const key = req.headers.get("x-valkyrie-key")?.trim();

    if (!key) {
        return NextResponse.json({ error: "Missing x-valkyrie-key" }, { status: 401 });
    }

    let owner: string | null = null;

    if (key.startsWith("vk_")) {
        try {
            owner = ownerOfKey(key);
        } catch {
            // KAITAN_SECRET/NEXTAUTH_SECRET missing: a server misconfiguration,
            // not something the caller can fix by sending a different key
            return NextResponse.json({ error: "Server key secret not configured" }, { status: 500 });
        }
    } else {
        owner = await ownerOfToken(key);
    }

    if (!owner) {
        return NextResponse.json({ error: "Invalid key" }, { status: 401 });
    }

    // Everything a report carries is kept in memory and served to the dashboard
    // on every poll, so an oversized one (a script bug, or worse) is refused
    // before it is parsed.
    const raw = await req.text().catch(() => "");
    if (raw.length > MAX_REPORT_BYTES) {
        return NextResponse.json({ error: "Report too large" }, { status: 413 });
    }

    let body: any;

    try {
        body = JSON.parse(raw);
    } catch {
        return NextResponse.json({ error: "Body is not JSON" }, { status: 400 });
    }

    const robloxId = asString(body?.userId);

    if (!robloxId || !/^\d+$/.test(robloxId)) {
        return NextResponse.json({ error: "userId must be a Roblox user id" }, { status: 400 });
    }

    // Disconnected by an admin: refuse the report and drop the run here.
    // `disconnected: true` is the signal for the Luau side to stop / kick.
    const block = await activeBlock(robloxId);
    if (block) {
        deleteRunEverywhere(robloxId);
        return NextResponse.json(
            {
                ok: false,
                disconnected: true,
                error: "Disconnected by an admin",
                until: block.until ? block.until.toISOString() : null,
            },
            { status: 403 },
        );
    }

    // Controls arrive as one JSON string (`ControlsJson`): sent as nested JSON they
    // pushed a hub report past ModSecurity's 1000-key limit and Apache refused it
    // before it got here. The plain `Controls` array from older scripts still works.
    const rawState = (body?.state ?? {}) as KaitanState & { ControlsJson?: unknown; HologramJson?: unknown; DungeonConfigJson?: unknown; PopupsJson?: unknown; LegacyJson?: unknown };
    // King Legacy's bag is hundreds of rows: one string for the same reason as ControlsJson
    if (typeof rawState.LegacyJson === "string") {
        try {
            const legacy = JSON.parse(rawState.LegacyJson);
            if (legacy && typeof legacy === "object") rawState.Legacy = legacy;
        } catch {
            // no King Legacy page for this report
        }
        delete rawState.LegacyJson;
    }
    if (typeof rawState.ControlsJson === "string") {
        try {
            const controls = JSON.parse(rawState.ControlsJson);
            if (Array.isArray(controls)) rawState.Controls = controls;
        } catch {
            // a broken string = no Control Script for this report, the rest still counts
        }
        delete rawState.ControlsJson;
    }
    if (typeof rawState.HologramJson === "string") {
        try {
            const hologram = JSON.parse(rawState.HologramJson);
            if (hologram && typeof hologram === "object") rawState.Hologram = hologram;
        } catch {
            // same: no map editor for this report
        }
        delete rawState.HologramJson;
    }
    if (typeof rawState.DungeonConfigJson === "string") {
        try {
            const dungeon = JSON.parse(rawState.DungeonConfigJson);
            if (dungeon && typeof dungeon === "object") rawState.DungeonConfig = dungeon;
        } catch {
            // same: no Dungeon Config window for this report
        }
        delete rawState.DungeonConfigJson;
    }
    if (typeof rawState.PopupsJson === "string") {
        try {
            const popups = JSON.parse(rawState.PopupsJson);
            if (popups && typeof popups === "object") rawState.Popups = popups;
        } catch {
            // same: those windows just stay on Roblox for this report
        }
        delete rawState.PopupsJson;
    }
    const state = cleanGenericState(rawState);
    const parts = Array.isArray(body?.parts) ? (body.parts as KaitanPart[]).slice(0, 40) : [];
    const existing = getRun(owner, robloxId);

    // The picture and the username are asked for once per run, then carried
    // forward by the store. The script already sends the names; the headshot is
    // the only thing it has no way to know.
    //
    // Hide Name in the script (Configuration > Hide Name): the account shows as
    // "Valkyrie Hub" with no headshot, here as in the game. Turning it off
    // sends the real names again and the headshot is fetched afresh.
    const hidden = body?.hideName === true;
    let avatarUrl = hidden || existing?.hidden ? null : (existing?.avatarUrl ?? null);
    let robloxName = asString(body?.name) ?? existing?.robloxName ?? null;
    let displayName = asString(body?.displayName) ?? existing?.displayName ?? null;

    if (hidden) {
        robloxName = displayName = "Valkyrie Hub";
    } else if (!avatarUrl) {
        avatarUrl = await fetchRobloxAvatar(robloxId);
    }

    if (!robloxName) {
        const profile = await fetchRobloxUser(robloxId);

        robloxName = profile?.name ?? null;
        displayName = displayName ?? profile?.displayName ?? null;
    }

    const run = putRun(owner, robloxId, {
        mode: parseMode(body?.mode),
        robloxName,
        displayName,
        avatarUrl,
        hidden,
        placeId: asString(body?.placeId),
        jobId: asString(body?.jobId),
        players: Math.max(0, Math.round(asNumber(body?.players))),
        phase: asString(body?.phase),
        action: asString(body?.action),
        onboarding: asString(body?.onboarding),
        executor: asString(body?.executor),
        progress: Math.max(0, Math.min(100, asNumber(body?.progress))),
        done: body?.done === true || state?.Done === true,
        uptime: Math.max(0, Math.round(asNumber(body?.uptime))),
        state,
        goal: body?.goal ?? {},
        parts,
    });

    if (!run) {
        return NextResponse.json(
            { error: `Account limit reached (${MAX_ACCOUNTS_PER_OWNER})` },
            { status: 429 },
        );
    }

    // Global Settings (Kaitan page) for this game: the script applies them when
    // `at` is newer than what it already has, and keeps them in its own file
    const game = run.mode === "kaitan" ? gameKey(state?.Game) : null;
    const shared = game ? getSettings(owner, game) : null;
    // Carry: the group this account is in (made automatically) and where the other side is
    const carry = game ? carryReply(owner, game, robloxId) : null;

    // Control Script: changes made on the account page ride back on the reply
    return NextResponse.json({
        ok: true,
        progress: run.progress,
        ...(shared ? { global: { game, values: shared.values, at: shared.at } } : {}),
        ...(carry ? { carry } : {}),
        ...controlReply(owner, robloxId, body?.acks),
    });
}
