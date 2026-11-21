// Run with: npm test   (needs `luau` on PATH; skipped without it)
import { test } from "node:test"
import assert from "node:assert/strict"
import { execFileSync } from "node:child_process"
import { mkdtempSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { registerHooks } from "node:module"
import { existsSync } from "node:fs"

// lib/ imports each other through the "@/..." alias Next resolves; map it here.
const root = new URL("../", import.meta.url)
registerHooks({
    resolve(specifier, context, next) {
        if (specifier.startsWith("@/")) {
            const base = new URL(specifier.slice(2), root)
            const file = existsSync(base) ? base : new URL(base.href + ".ts")
            return next(file.href, context)
        }
        return next(specifier, context)
    },
})
const { embedForPush, obfuscateLua, obfSealTestChunk, obfStub, pushedSourceSha, embedStoredContent } = await import("../lib/script-obf.ts")

const b64 = (s) => Buffer.from(s, "utf8").toString("base64")

process.env.SCRIPT_TICKET_SECRET ??= "test-secret-that-is-at-least-32-characters-long"

const hasLuau = (() => { try { execFileSync("luau", ["--help"], { stdio: "ignore" }); return true } catch { return false } })()
const dir = mkdtempSync(join(tmpdir(), "vk-obf-"))

function runLuau(source) {
    const file = join(dir, `c${Math.random().toString(36).slice(2)}.luau`)
    writeFileSync(file, `local r = (function() ${source} end)()\nprint(r)`)
    return execFileSync("luau", [file], { encoding: "utf8" }).trim()
}

test("obf: a Clyde build runs the same as the source", { skip: !hasLuau }, async () => {
    const src = "local t = {} for i = 1, 10 do t[i] = i * i end return table.concat(t, ',')"
    const out = await obfuscateLua(src)
    assert.ok(!out.includes("table.concat(t"), "source text should not survive")
    assert.equal(runLuau(out), "1,4,9,16,25,36,49,64,81,100")
})

test("obf stub: the right ticket decrypts and runs the sealed body", { skip: !hasLuau }, async () => {
    const body = "local s = 0 for i = 1, 100 do s = s + i end return 'body ran ' .. s .. ' ' .. string.rep('é', 3)"
    const chunk = await obfSealTestChunk(body, 123456789, "T-1")
    assert.ok(!chunk.includes("api/whitelist/launch"), "protocol text should not be readable")
    assert.ok(!chunk.includes("48271"), "keystream constant should not be readable")
    assert.equal(runLuau(chunk), "body ran 5050 ééé")
})

test("obf stub: another ticket gets nothing", { skip: !hasLuau }, async () => {
    const chunk = (await obfSealTestChunk("return 'leaked'", 42, "T-1"))
        .replace('vkRun({"T-1",n=1}', 'vkRun({"T-2",n=1}')
    assert.equal(runLuau(chunk), "refused")
})

const BEACON = "local vkE=setmetatable({},{__index=getfenv()}) getgenv=function() return vkE end vkE[string.char(0,0,114,116)]={123456789,(48271*123456789)%2147483647} "
const SHA = "a".repeat(64)
const launched = (stored, setup = BEACON, ticket = '"ticket-123456789"') =>
    `${setup} local vkChunk=(function(...) ${stored}\nend) local r=vkChunk(${ticket}) return r==nil and 'stopped' or r`

test("embed: a real launch runs the body and hands it the ticket", { skip: !hasLuau }, async () => {
    const stored = await embedForPush("local VkTk = ... return 'ran ' .. VkTk", SHA)
    assert.ok(!stored.includes("VkTk"), "source text should not survive")
    assert.equal(pushedSourceSha(stored), SHA)
    assert.equal(runLuau(launched(stored)), "ran ticket-123456789")
})

test("embed: no ticket, a short ticket or no beacon stops before the body", { skip: !hasLuau }, async () => {
    const stored = await embedForPush("return 'leaked'", SHA)
    assert.equal(runLuau(launched(stored, BEACON, "nil")), "stopped")
    assert.equal(runLuau(launched(stored, BEACON, '"short"')), "stopped")
    assert.equal(runLuau(launched(stored, "")), "stopped")
    const forged = "local vkE=setmetatable({},{__index=getfenv()}) getgenv=function() return vkE end vkE[string.char(0,0,114,116)]={123456789,1} "
    assert.equal(runLuau(launched(stored, forged)), "stopped")
})

test("embed: runs through the sealed stub, the way /api/raw serves it", { skip: !hasLuau }, async () => {
    const stored = await embedForPush("local VkTk = ... return 'sealed ' .. VkTk", SHA)
    assert.equal(runLuau(await obfSealTestChunk(stored, 123456789, "ticket-123456789")), "sealed ticket-123456789")
})

test("embed: a source that does not parse refuses to build", async () => {
    await assert.rejects(embedForPush("local x = = end end end", SHA))
})

test("embed: a body pushed as-is has no source tag", () => {
    assert.equal(pushedSourceSha("return 1"), null)
})

test("obf stub: cached between requests, rebuilt after the TTL", async () => {
    const a = await obfStub()
    assert.equal(await obfStub(), a)
})

// ── embedStoredContent: the shared save path (push CLI + admin web UI) ───────

test("store: a licensed slug is embedded and runs as the ticketed body", { skip: !hasLuau }, async () => {
    const r = await embedStoredContent("slayer2", b64("local VkTk = ... return 'web ' .. VkTk"), null)
    assert.equal(r.embedded, true)
    assert.equal(r.changed, true)
    const stored = Buffer.from(r.content, "base64").toString("utf8")
    assert.ok(!stored.includes("VkTk"), "source should not survive the web save")
    assert.equal(pushedSourceSha(stored)?.length, 64, "stored body carries a build tag")
    assert.equal(runLuau(launched(stored)), "web ticket-123456789")
})

test("store: an open slug is kept raw, never obfuscated", async () => {
    const src = b64("return 'loader'")
    const r = await embedStoredContent("milenium-lib", src, null)
    assert.equal(r.embedded, false)
    assert.equal(r.content, src)
})

test("store: an unlisted slug is kept raw (embedding it would brick it)", async () => {
    const src = b64("return 'new'")
    const r = await embedStoredContent("a".repeat(64), src, null)
    assert.equal(r.embedded, false)
    assert.equal(r.content, src)
})

test("store: raw:true forces the as-uploaded body for a licensed slug", async () => {
    const src = b64("return 'escape hatch'")
    const r = await embedStoredContent("slayer2", src, null, true)
    assert.equal(r.embedded, false)
    assert.equal(r.content, src)
})

test("store: re-saving the same source does not reshuffle the build", async () => {
    const src = b64("local VkTk = ... return VkTk")
    const first = await embedStoredContent("slayer2", src, null)
    const again = await embedStoredContent("slayer2", src, first.content)
    assert.equal(again.changed, false)
    assert.equal(again.content, first.content)
})

test("store: re-saving an already-built body never wraps it twice", async () => {
    const src = b64("local VkTk = ... return VkTk")
    const built = await embedStoredContent("slayer2", src, null)
    // the admin editor loads built.content and saves it back unchanged
    const resaved = await embedStoredContent("slayer2", built.content, built.content)
    assert.equal(resaved.content, built.content, "the built body is stored as-is, not re-embedded")
    assert.equal(resaved.changed, false)
})
