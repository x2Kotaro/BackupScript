// Run with: npm test
import { test } from "node:test"
import assert from "node:assert/strict"
import { issueTicket, verifyTicket } from "../lib/script-ticket.ts"
import { OPEN_SCRIPTS, SCRIPT_MAPS, scriptAccess } from "../lib/script-access.ts"

const SECRET = "test-secret-that-is-at-least-32-characters-long"
const withSecret = (value, fn) => {
    const before = process.env.SCRIPT_TICKET_SECRET
    process.env.SCRIPT_TICKET_SECRET = value
    try { return fn() } finally {
        if (before === undefined) delete process.env.SCRIPT_TICKET_SECRET
        else process.env.SCRIPT_TICKET_SECRET = before
    }
}

test("ticket: the product and HWID it was issued for verify", () => withSecret(SECRET, () => {
    const t = issueTicket("Anime Zero", "HWID-1")
    assert.ok(t)
    assert.equal(verifyTicket(t, "Anime Zero", "HWID-1"), true)
}))

test("ticket: another map is refused (owning Normal does not unlock Kaitan)", () => withSecret(SECRET, () => {
    const t = issueTicket("Anime Zero", "HWID-1")
    assert.equal(verifyTicket(t, "Anime Zero Kaitan", "HWID-1"), false)
}))

test("ticket: another machine is refused", () => withSecret(SECRET, () => {
    const t = issueTicket("Anime Zero", "HWID-1")
    assert.equal(verifyTicket(t, "Anime Zero", "HWID-2"), false)
    assert.equal(verifyTicket(t, "Anime Zero", ""), false)
}))

test("ticket: a stretched expiry or edited signature is refused", () => withSecret(SECRET, () => {
    const t = issueTicket("Anime Zero", "HWID-1")
    const [exp, sig] = t.split(".")
    assert.equal(verifyTicket(`${Number(exp) + 3600e3}.${sig}`, "Anime Zero", "HWID-1"), false)
    assert.equal(verifyTicket(`${exp}.${sig.slice(0, -1)}A`, "Anime Zero", "HWID-1"), false)
    assert.equal(verifyTicket("garbage", "Anime Zero", "HWID-1"), false)
    assert.equal(verifyTicket("", "Anime Zero", "HWID-1"), false)
    assert.equal(verifyTicket(null, "Anime Zero", "HWID-1"), false)
}))

test("ticket: an expired ticket is refused", () => withSecret(SECRET, () => {
    const realNow = Date.now
    try {
        const t = issueTicket("Anime Zero", "HWID-1")
        Date.now = () => realNow() + 121_000
        assert.equal(verifyTicket(t, "Anime Zero", "HWID-1"), false)
    } finally {
        Date.now = realNow
    }
}))

test("ticket: a missing HWID is the same as \"unknown\" on both ends", () => withSecret(SECRET, () => {
    assert.equal(verifyTicket(issueTicket("Slayer2", ""), "Slayer2", "unknown"), true)
}))

test("ticket: no secret, or a short one, issues nothing and verifies nothing", () => {
    withSecret("", () => assert.equal(issueTicket("Anime Zero", "H"), null))
    const t = withSecret(SECRET, () => issueTicket("Anime Zero", "H"))
    withSecret("too-short", () => assert.equal(verifyTicket(t, "Anime Zero", "H"), false))
})

test("ticket: signed with one secret, refused under another", () => {
    const t = withSecret(SECRET, () => issueTicket("Anime Zero", "H"))
    withSecret(SECRET + "-rotated", () => assert.equal(verifyTicket(t, "Anime Zero", "H"), false))
})

test("ticket: map names compare case-insensitively, like MySQL", () => withSecret(SECRET, () => {
    assert.equal(verifyTicket(issueTicket("anime zero ", "H"), "Anime Zero", "H"), true)
}))

test("script access: the loader and libraries are open, game scripts need their map", () => {
    assert.deepEqual(scriptAccess("loading"), { kind: "open" })
    assert.deepEqual(scriptAccess("ui-lib"), { kind: "open" })
    assert.deepEqual(scriptAccess("anime-zero"), { kind: "licensed", map: "Anime Zero" })
    assert.deepEqual(scriptAccess("anime-zero-kaitan"), { kind: "licensed", map: "Anime Zero Kaitan" })
    assert.deepEqual(scriptAccess("aa"), { kind: "licensed", map: "Anime Adventures" })
    assert.deepEqual(scriptAccess("ltf-lua"), { kind: "licensed", map: "Loot To Forge" })
})

test("script access: an unknown slug is not open", () => {
    assert.deepEqual(scriptAccess("brand-new-game"), { kind: "unlisted" })
})

test("script access: no slug is both open and licensed", () => {
    for (const slug of Object.keys(SCRIPT_MAPS)) assert.equal(OPEN_SCRIPTS.has(slug), false, slug)
})

import { wrapScript } from "../lib/script-wrap.ts"

// Mirror of the stub's own per-layer decode, to prove the wrap round-trips and
// the embedded chunks/seed are self-consistent — the Lua side is checked separately.
function decodeLayer(stub) {
    const B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    const sm = stub.match(/=(\d+)-(\d+)/)              // seed p-q (now one line, no \n)
    const seed = Number(sm[1]) - Number(sm[2])

    // A number literal the wrapper may emit in any base with `_` separators.
    const luaNum = (t) => {
        t = t.replace(/_/g, "")
        if (/^0[xX]/.test(t)) return parseInt(t.slice(2), 16)
        if (/^0[bB]/.test(t)) return parseInt(t.slice(2), 2)
        return parseInt(t, 10)
    }
    const NUM = "(?:0[xX][0-9A-Fa-f_]+|0[bB][01_]+|\\d[\\d_]*)"

    let enc
    const tbl = stub.match(/\{([^{}]*\[0\]=[^,}]+[^{}]*)\}/)   // number table holds [0]=N
    if (tbl) {
        const map = {}
        for (const m of tbl[1].matchAll(new RegExp(`\\[(\\d+)\\]=(${NUM})`, "g"))) map[Number(m[1])] = luaNum(m[2])
        const N = map[0]
        const P = Math.max(...Object.keys(map).map(Number))
        enc = Buffer.alloc(N)
        let ci = 0
        for (let idx = 1; idx <= P; idx++) for (let g = 0; g < 3; g++) if (ci < N) enc[ci++] = Math.floor(map[idx] / 256 ** g) % 256
    } else {
        const parts = [...stub.match(/local \w+=\{((?:"[^"]*",?)+)\}/)[1].matchAll(/"([^"]*)"/g)].map((m) => m[1])
        const seq = stub.match(/local \w+=\{([\d,]+)\}/)[1].split(",").map(Number)
        const text = seq.map((idx) => parts[idx - 1]).join("")
        if (/string\.gmatch/.test(stub)) {                // base-10/16 mixed tokens
            const toks = text.match(/[0-9A-Za-z]+/g)
            const N = Number(toks[0])
            enc = Buffer.alloc(N)
            let ci = 0
            for (let t = 1; t < toks.length; t++) {
                const x = Number(toks[t])
                for (let g = 0; g < 3; g++) if (ci < N) enc[ci++] = Math.floor(x / 256 ** g) % 256
            }
        } else if (/^[01]+$/.test(text)) {                // base-2
            enc = Buffer.alloc(text.length / 8)
            for (let i = 0; i < enc.length; i++) enc[i] = parseInt(text.substr(i * 8, 8), 2)
        } else {                                          // shuffled base-64
            const alpha = [...stub.matchAll(/"([A-Za-z0-9+/]{64})"/g)].map((m) => m[1])
                .find((a) => new Set(a).size === 64 && [...a].every((ch) => B64.includes(ch)))
            const toStd = {}
            for (let v = 0; v < 64; v++) toStd[alpha[v]] = B64[v]
            const std = [...text].map((ch) => toStd[ch] ?? ch).join("")
            enc = Buffer.from(std, "base64")
        }
    }

    const out = Buffer.alloc(enc.length)
    let st = seed
    for (let i = 0; i < enc.length; i++) {
        st = (st * 48271) % 2147483647
        out[i] = (enc[i] - (st % 256)) & 255
    }
    return out.toString("utf8")
}

function unwrap(stub) {
    let s = stub.trim()
    // Peel layers while the text still ends in our layer signature (works for every codec).
    while (/return\(loadstring or load\)\(\w+\)\(\.\.\.\)/.test(s)) s = decodeLayer(s).trim()
    return s
}

test("wrap: the stub decodes back to exactly the source", () => {
    const body = 'local t={} for i=1,50 do t[i]=i end return "ok:ไทย:\\n:" .. #t'
    assert.equal(unwrap(wrapScript(body)), body)
})

test("wrap: every fetch is different bytes, same meaning (polymorphic)", () => {
    const body = "return 1+1"
    const a = wrapScript(body)
    const b = wrapScript(body)
    assert.notEqual(a, b)
    assert.equal(unwrap(a), body)
    assert.equal(unwrap(b), body)
})

test("wrap: the watermark rides inside the payload, not in clear", () => {
    const wrapped = wrapScript("return 0", "vk:LEAKER")
    assert.equal(wrapped.includes("LEAKER"), false, "not readable in the served file")
    assert.ok(unwrap(wrapped).startsWith("--vk:LEAKER"), "present once decoded")
})

test("wrap: the outermost layer is not plain base64 (top is numbers/table)", () => {
    for (let t = 0; t < 20; t++) {
        const top = wrapScript("return 1", undefined, 2).trimStart()
        // the first data holder is a number table {[..]=..} or a numeric string, never a 64-char b64 alphabet up front
        assert.equal(/^local \w+="[A-Za-z0-9+/]{40,}"/.test(top.replace(/^[^\n]*\n/, "")), false)
    }
})

test("wrap: a large body survives (base64 accumulator does not lose precision)", () => {
    const body = "return '" + "x".repeat(300_000) + "'"
    assert.equal(unwrap(wrapScript(body)), body)
})
