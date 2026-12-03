// Run with: npm test
import { test } from "node:test"
import assert from "node:assert/strict"
import { registerHooks } from "node:module"
import { pathToFileURL } from "node:url"
import { spawnSync } from "node:child_process"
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
const { watchRun, isWatched, readShared } = await import("../lib/kaitan-live.ts")
const { controlReply } = await import("../lib/kaitan-control.ts")

const report = (progress) => ({
    mode: "manual", robloxName: "a", displayName: "a", avatarUrl: null, placeId: null, jobId: null,
    players: 1, phase: null, action: null, onboarding: null, executor: null, progress, done: false,
    uptime: 1, state: {}, goal: {}, parts: [],
})

// a separate process, like a second Passenger worker: stores one report and says whether it saw a viewer
function otherProcess(owner, robloxId, progress) {
    const code = `
        import { registerHooks } from "node:module"
        import { pathToFileURL } from "node:url"
        import path from "node:path"
        const root = ${JSON.stringify(root)}
        registerHooks({ resolve(s, c, n) { return s.startsWith("@/") ? n(pathToFileURL(path.join(root, s.slice(2) + ".ts")).href, c) : n(s, c) } })
        const { putRun } = await import(pathToFileURL(path.join(root, "lib/kaitan-store.ts")).href)
        const { controlReply } = await import(pathToFileURL(path.join(root, "lib/kaitan-control.ts")).href)
        putRun(${JSON.stringify(owner)}, ${JSON.stringify(robloxId)}, ${JSON.stringify(report(progress))})
        console.log(JSON.stringify(controlReply(${JSON.stringify(owner)}, ${JSON.stringify(robloxId)}, [])))
    `
    const out = spawnSync(process.execPath, ["--disable-warning=MODULE_TYPELESS_PACKAGE_JSON", "--input-type=module", "-e", code], { encoding: "utf8" })
    assert.equal(out.status, 0, out.stderr)
    return JSON.parse(out.stdout.trim().split("\n").pop())
}

test("a stored report reaches the open page; closing it stops live", () => {
    const id = String(Date.now())
    let heard = 0
    assert.equal(isWatched("o1", id), false)
    assert.equal(controlReply("o1", id, []).live, undefined)

    const unwatch = watchRun("o1", id, () => heard++)
    assert.equal(isWatched("o1", id), true)
    assert.equal(controlReply("o1", id, []).live, true)
    assert.equal(controlReply("o1", id, []).fast, true)

    putRun("o1", id, report(10))
    putRun("o1", "99", report(10))
    putRun("o2", id, report(10))
    assert.equal(heard, 1)

    unwatch()
    unwatch()
    putRun("o1", id, report(20))
    assert.equal(heard, 1)
})

test("a report stored by another process reaches this process's page", () => {
    const id = String(Date.now() + 1)
    assert.equal(otherProcess("o9", id, 5).live, undefined)

    const unwatch = watchRun("o9", id, () => {})
    const reply = otherProcess("o9", id, 42)
    assert.equal(reply.live, true)

    const shared = readShared("o9", id, 0)
    assert.ok(shared)
    assert.equal(JSON.parse(shared.json).account.progress, 42)
    assert.equal(readShared("o9", id, shared.at), null)
    unwatch()
})
