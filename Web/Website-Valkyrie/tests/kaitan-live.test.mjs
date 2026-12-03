// Run with: npm test
import { test } from "node:test"
import assert from "node:assert/strict"
import { registerHooks } from "node:module"
import { pathToFileURL } from "node:url"
import path from "node:path"

const root = path.resolve(import.meta.dirname, "..")
registerHooks({
    resolve(specifier, context, next) {
        if (specifier.startsWith("@/")) {
            return next(pathToFileURL(path.join(root, specifier.slice(2) + ".ts")).href, context)
        }
        return next(specifier, context)
    },
})

const { putRun } = await import("../lib/kaitan-store.ts")
const { watchRun, isWatched } = await import("../lib/kaitan-live.ts")
const { controlReply } = await import("../lib/kaitan-control.ts")

const report = (progress) => ({
    mode: "manual", robloxName: "a", displayName: "a", avatarUrl: null, placeId: null, jobId: null,
    players: 1, phase: null, action: null, onboarding: null, executor: null, progress, done: false,
    uptime: 1, state: {}, goal: {}, parts: [],
})

test("a stored report reaches the open page; closing it stops live", () => {
    let heard = 0
    assert.equal(isWatched("o1", "42"), false)
    assert.equal(controlReply("o1", "42", []).live, undefined)

    const unwatch = watchRun("o1", "42", () => heard++)
    assert.equal(isWatched("o1", "42"), true)
    assert.equal(controlReply("o1", "42", []).live, true)
    assert.equal(controlReply("o1", "42", []).fast, true)

    putRun("o1", "42", report(10))
    putRun("o1", "99", report(10))
    putRun("o2", "42", report(10))
    assert.equal(heard, 1)

    unwatch()
    unwatch()
    putRun("o1", "42", report(20))
    assert.equal(heard, 1)
    assert.equal(isWatched("o1", "42"), false)
})

test("two pages count separately", () => {
    const a = watchRun("o3", "7", () => {})
    const b = watchRun("o3", "7", () => {})
    a()
    assert.equal(isWatched("o3", "7"), true)
    b()
    assert.equal(isWatched("o3", "7"), false)
})
