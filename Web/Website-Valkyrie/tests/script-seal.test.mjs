// Run with: npm test   (the luau round-trip is skipped without `luau` on PATH)
import { test } from "node:test"
import assert from "node:assert/strict"
import { execFileSync } from "node:child_process"
import { existsSync, mkdtempSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { registerHooks } from "node:module"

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
const { encryptBody, sealTestChunk } = await import("../lib/script-seal.ts")

const PM_A = 48271
const PM_M = 2147483647

// The original float form of the cipher; the fast version must match it byte for byte,
// because the Lua stub on every customer's executor decrypts with this exact keystream.
function reference(body, k) {
    const bytes = Buffer.from(body, "utf8")
    const out = Buffer.allocUnsafe(bytes.length)
    let state = k % PM_M
    if (state <= 0) state += PM_M - 1
    let prev = 0
    for (let i = 0; i < bytes.length; i++) {
        state = (PM_A * state) % PM_M
        prev = (bytes[i] + (state % 256) + prev) & 0xff
        out[i] = prev
    }
    return out.toString("base64")
}

const KEYS = [1, 2, 3, 255, 256, 44487, 44488, 44489, 48271, 1 << 30, PM_M - 2, PM_M - 1, PM_M, PM_M + 1, 0, 123456789]

test("encryptBody: byte-identical to the original cipher for edge keys", () => {
    const body = "local x = 1\nprint('สวัสดี', x)\n" + "\u0000ÿ€😀".repeat(50)
    for (const k of KEYS) assert.equal(encryptBody(body, k), reference(body, k), `key ${k}`)
})

test("encryptBody: byte-identical for random bodies and keys", () => {
    let seed = 1234567
    const rand = () => (seed = (seed * 16807) % PM_M)
    for (let round = 0; round < 300; round++) {
        const length = rand() % 2000
        const bytes = Buffer.alloc(length)
        for (let i = 0; i < length; i++) bytes[i] = rand() & 0xff
        const body = bytes.toString("latin1")
        const k = (rand() % (PM_M - 1)) + 1
        assert.equal(encryptBody(body, k), reference(body, k), `round ${round}`)
    }
})

test("encryptBody: the keystream never drifts over a long body (every state visited)", () => {
    // 2 MB walks 2M consecutive generator states; one wrong step would change every byte after it
    const body = "a".repeat(2_000_000)
    assert.equal(encryptBody(body, 987654321), reference(body, 987654321))
})

test("encryptBody: empty body", () => {
    assert.equal(encryptBody("", 5), "")
})

test("encryptBody: faster than the original on a hub-sized body", () => {
    const body = "local x = 1 -- ".repeat(220_000) // ~3.3 MB, the size of the big paid hubs
    const time = (fn) => {
        fn()
        const start = process.hrtime.bigint()
        for (let i = 0; i < 3; i++) fn()
        return Number(process.hrtime.bigint() - start) / 3e6
    }
    const slow = time(() => reference(body, 42))
    const fast = time(() => encryptBody(body, 42))
    console.log(`encryptBody ${body.length} bytes: original ${slow.toFixed(1)} ms, now ${fast.toFixed(1)} ms`)
    assert.ok(fast < slow, `expected a speedup, got ${fast.toFixed(1)} ms vs ${slow.toFixed(1)} ms`)
})

const hasLuau = (() => {
    try {
        execFileSync("luau", ["--help"], { stdio: "ignore" })
        return true
    } catch {
        return false
    }
})()

test("encryptBody: the Lua stub still decrypts it (luau round-trip)", { skip: !hasLuau && "luau not installed" }, () => {
    const dir = mkdtempSync(join(tmpdir(), "vk-seal-"))
    const source = `local t = {} for i = 1, 300 do t[i] = string.char(i % 256) end return #table.concat(t) .. "|ok|สวัสดี"`
    for (const k of [1, 44488, PM_M - 1, 777777777]) {
        const file = join(dir, `k${k}.luau`)
        writeFileSync(file, `print((function()\n${sealTestChunk(source, k)}\nend)())\n`)
        const result = execFileSync("luau", [file], { encoding: "utf8" }).trim()
        assert.equal(result, "300|ok|สวัสดี", `key ${k}`)
    }
})
