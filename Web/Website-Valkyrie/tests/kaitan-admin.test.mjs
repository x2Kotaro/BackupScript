// Run with: npm test
import { test } from "node:test"
import assert from "node:assert/strict"
import { registerHooks } from "node:module"
import { pathToFileURL } from "node:url"
import path from "node:path"

// Resolve the "@/..." alias the app uses, so lib files load as they are.
const root = path.resolve(import.meta.dirname, "..")
registerHooks({
    resolve(specifier, context, next) {
        if (specifier.startsWith("@/")) {
            return next(pathToFileURL(path.join(root, specifier.slice(2) + ".ts")).href, context)
        }
        return next(specifier, context)
    },
})

// Seed the block cache as fresh, so these tests never query a database.
globalThis.__kaitanBlocks = { at: Date.now(), blocks: new Map(), loading: null }

const store = await import("../lib/kaitan-store.ts")
const blocks = await import("../lib/kaitan-blocks.ts")
const { DISCONNECT_MINUTES, runSummary } = await import("../lib/kaitan-admin.ts")
const { runDetailPayload } = await import("../lib/kaitan-detail.ts")

const report = (extra = {}) => ({
    mode: "kaitan", robloxName: "Player", displayName: "Player", avatarUrl: null, placeId: "1", jobId: "j",
    players: 3, phase: "farm", action: "x", onboarding: null, executor: "exec", progress: 42, done: false,
    uptime: 120, state: { Game: "AA", Stats: [{ label: "Gems", value: "10" }], Controls: [{ big: true }] },
    goal: {}, parts: [], ...extra,
})

test("listAllRuns / findRun / deleteRunEverywhere work across owners", () => {
    store.putRun("owner-a", "111", report())
    store.putRun("owner-a", "222", report())
    store.putRun("owner-b", "333", report())

    const all = store.listAllRuns()
    assert.equal(all.filter((r) => ["111", "222", "333"].includes(r.run.robloxId)).length, 3)
    assert.equal(store.findRun("333").owner, "owner-b")
    assert.equal(store.findRun("999"), null)

    assert.equal(store.deleteRunEverywhere("222"), true)
    assert.equal(store.findRun("222"), null)
    assert.equal(store.findRun("111").owner, "owner-a")
    assert.equal(store.deleteRunEverywhere("222"), false)
})

test("blocks: remembered blocks apply at once, expire, and lift", async () => {
    assert.equal(await blocks.activeBlock("111"), null)

    blocks.rememberBlock("111", null)
    assert.deepEqual(await blocks.activeBlock("111"), { until: null })
    assert.equal((await blocks.blockedIds()).has("111"), true)

    blocks.rememberBlock("444", new Date(Date.now() + 60_000))
    assert.ok((await blocks.activeBlock("444")).until instanceof Date)

    blocks.rememberBlock("555", new Date(Date.now() - 1000))
    assert.equal(await blocks.activeBlock("555"), null)
    assert.equal((await blocks.blockedIds()).has("555"), false)

    blocks.forgetBlock("111")
    assert.equal(await blocks.activeBlock("111"), null)
})

test("admin list rows stay light; the detail matches the owner's page", () => {
    store.putRun("owner-c", "777", report())
    const run = store.findRun("777").run
    const summary = runSummary(run)
    assert.equal(summary.robloxId, "777")
    assert.deepEqual(summary.stats, [{ label: "Gems", value: "10" }])
    assert.equal("state" in summary, false)
    const detail = runDetailPayload(run)
    assert.equal(detail.account.robloxId, "777")
    assert.equal(detail.account.state.Game, "AA")
    assert.ok(Array.isArray(detail.samples))
})

test("disconnect durations are a fixed menu", () => {
    assert.deepEqual([...DISCONNECT_MINUTES], [15, 60, 360, 1440, 10080, 43200])
})
