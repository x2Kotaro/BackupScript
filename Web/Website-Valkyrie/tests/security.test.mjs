// Run with: npm test
import { test } from "node:test"
import assert from "node:assert/strict"
import {
    arrayOf, bool, escapeLike, httpUrl, id, InputError, int, optionalStr, readJson, str,
} from "../lib/security/input.ts"
import { matchesImageSignature } from "../lib/security/image-signature.ts"
import { registerHooks } from "node:module"
import { encode } from "next-auth/jwt"

// Next resolves the bare "next/server" specifier itself; plain Node needs the file name.
registerHooks({
    resolve(specifier, context, next) {
        return next(specifier === "next/server" ? "next/server.js" : specifier, context)
    },
})
const { guardRequest, buildCsp, guardAdmin } = await import("../proxy.ts")

const jsonRequest = (body) => new Request("http://localhost/api/x", {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: typeof body === "string" ? body : JSON.stringify(body),
})

test("id: accepts plain ids, rejects Prisma operator objects and odd strings", () => {
    assert.equal(id("clx1abc_DEF-9"), "clx1abc_DEF-9")
    assert.throws(() => id({ not: "" }), InputError)
    assert.throws(() => id(["a"]), InputError)
    assert.throws(() => id(""), InputError)
    assert.throws(() => id("a b"), InputError)
    assert.throws(() => id("x' OR '1'='1"), InputError)
    assert.throws(() => id("../etc"), InputError)
    assert.throws(() => id("a".repeat(65)), InputError)
})

test("str / optionalStr: type, length and control characters", () => {
    assert.equal(str("  hi  ", "f"), "hi")
    assert.throws(() => str(5, "f"), InputError)
    assert.throws(() => str({ contains: "x" }, "f"), InputError)
    assert.throws(() => str("x".repeat(11), "f", { max: 10 }), InputError)
    assert.throws(() => str("a\u0000b", "f"), InputError)
    assert.equal(str("line1\nline2", "f"), "line1\nline2")
    assert.equal(optionalStr(undefined, "f"), null)
    assert.equal(optionalStr("", "f"), null)
})

test("int / bool: no coercion surprises", () => {
    assert.equal(int("5", "r", { min: 1, max: 5 }), 5)
    assert.throws(() => int(6, "r", { min: 1, max: 5 }), InputError)
    assert.throws(() => int(2.5, "r"), InputError)
    assert.throws(() => int({ gt: 0 }, "r"), InputError)
    assert.equal(bool(false, "b"), false)
    assert.throws(() => bool("true", "b"), InputError)
})

test("httpUrl: only absolute https", () => {
    assert.equal(httpUrl("https://cdn.example.com/a.png", "u"), "https://cdn.example.com/a.png")
    assert.throws(() => httpUrl("javascript:alert(1)", "u"), InputError)
    assert.throws(() => httpUrl("data:text/html,<script>", "u"), InputError)
    assert.throws(() => httpUrl("http://plain.example.com", "u"), InputError)
    assert.throws(() => httpUrl("/relative", "u"), InputError)
})

test("arrayOf: bounded and item-checked", () => {
    assert.deepEqual(arrayOf(["a", "b"], "k", (v, f) => str(v, f)), ["a", "b"])
    assert.throws(() => arrayOf("a", "k", (v, f) => str(v, f)), InputError)
    assert.throws(() => arrayOf(["a", 1], "k", (v, f) => str(v, f)), InputError)
    assert.throws(() => arrayOf(["a", "b", "c"], "k", (v, f) => str(v, f), { max: 2 }), InputError)
})

test("escapeLike: wildcards match literally", () => {
    assert.equal(escapeLike("50%_off\\"), "50\\%\\_off\\\\")
})

test("readJson: drops prototype-polluting keys, refuses junk and oversize bodies", async () => {
    const body = await readJson(jsonRequest('{"a":1,"__proto__":{"admin":true},"nested":{"constructor":{"x":1}}}'))
    assert.equal(body.a, 1)
    assert.equal(Object.prototype.hasOwnProperty.call(body, "__proto__"), false)
    assert.equal({}.admin, undefined)
    assert.equal(Object.prototype.hasOwnProperty.call(body.nested, "constructor"), false)
    assert.equal(await readJson(jsonRequest("not json")), null)
    assert.equal(await readJson(jsonRequest({ big: "x".repeat(200) }), { maxBytes: 100 }), null)
})

test("matchesImageSignature: bytes must match the claimed type", () => {
    const png = new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0])
    const html = new TextEncoder().encode("<html><script>alert(1)</script></html>")
    assert.equal(matchesImageSignature(png, "image/png"), true)
    assert.equal(matchesImageSignature(html, "image/png"), false)
    assert.equal(matchesImageSignature(png, "image/jpeg"), false)
    const svg = (s) => new TextEncoder().encode(s)
    assert.equal(matchesImageSignature(svg('<svg xmlns="http://www.w3.org/2000/svg"><rect/></svg>'), "image/svg+xml"), true)
    assert.equal(matchesImageSignature(svg('<svg><script>alert(1)</script></svg>'), "image/svg+xml"), false)
    assert.equal(matchesImageSignature(svg('<svg onload="alert(1)"></svg>'), "image/svg+xml"), false)
})

test("guardRequest: lets normal pages through, refuses probes", () => {
    const req = (url, method = "GET") => {
        const r = new Request(url, { method })
        r.nextUrl = new URL(url)
        return r
    }
    assert.equal(guardRequest(req("http://localhost/product/anime-zero")), null)
    assert.equal(guardRequest(req("http://localhost/account/kaitan/123?game=aa")), null)
    assert.equal(guardRequest(req("http://localhost/?q=union%20of%20friends")), null)

    // Single-encoded ../ is already resolved by the URL parser before the guard
    // sees it; the double-encoded form survives parsing and must be caught here.
    assert.equal(new URL("http://localhost/x/%2e%2e/%2e%2e/etc/passwd").pathname, "/etc/passwd")
    assert.equal(guardRequest(req("http://localhost/x/%252e%252e/secret")).status, 400)
    assert.equal(guardRequest(req("http://localhost/x/%252e%252e%255csecret")).status, 400)
    assert.equal(guardRequest(req("http://localhost/?q=%3Cscript%3Ealert(1)%3C/script%3E")).status, 400)
    assert.equal(guardRequest(req("http://localhost/?id=1%20UNION%20SELECT%20password%20FROM%20User")).status, 400)
    assert.equal(guardRequest(req("http://localhost/?id=1'%20OR%20'1'='1")).status, 400)
    assert.equal(guardRequest(req("http://localhost/?bad=%E0%A4%A")).status, 400)
    assert.equal(guardRequest(req("http://localhost/" + "a".repeat(5000))).status, 414)
})

test("buildCsp: keeps the existing sources and adds the injection hardening", () => {
    const csp = buildCsp()
    assert.match(csp, /default-src 'self';/)
    assert.match(csp, /frame-ancestors 'self';/)
    assert.match(csp, /object-src 'none';/)
    assert.match(csp, /base-uri 'self';/)
    assert.match(csp, /connect-src 'self' blob: https:\/\/api\.anthropic\.com https:\/\/discord\.com;/)
})

// ── Admin gate in proxy.ts ──

const SECRET = "test-secret-for-proxy-gate"

async function adminRequest(path, claims) {
    const headers = new Headers()
    if (claims) {
        const jwt = await encode({ token: claims, secret: SECRET })
        headers.set("cookie", `next-auth.session-token=${jwt}`)
    }
    const { NextRequest } = await import("next/server")
    return new NextRequest(`http://localhost${path}`, { headers })
}

const staff = { discordId: "123456789012345678", isAdmin: true, tracked: true, sessionId: "s1" }

test("guardAdmin: leaves non-admin paths alone", async () => {
    process.env.NEXTAUTH_SECRET = SECRET
    assert.equal(await guardAdmin(await adminRequest("/product/x")), null)
    assert.equal(await guardAdmin(await adminRequest("/api/kaitan/report")), null)
    assert.equal(await guardAdmin(await adminRequest("/api/admin/scripts/push")), null)
    assert.equal((await guardAdmin(await adminRequest("/api/admin/scripts/push/x"))).status, 401)
    assert.equal((await guardAdmin(await adminRequest("/api/admin/scripts"))).status, 401)
})

test("guardAdmin: no or bad token is refused", async () => {
    process.env.NEXTAUTH_SECRET = SECRET
    assert.equal((await guardAdmin(await adminRequest("/api/admin/customers"))).status, 401)
    const page = await guardAdmin(await adminRequest("/dashboard"))
    assert.equal(page.status, 307)
    assert.equal(page.headers.get("location"), "http://localhost/")

    const forged = await adminRequest("/api/admin/customers")
    forged.headers.set("cookie", "next-auth.session-token=eyJhbGciOiJub25lIn0.e30.")
    assert.equal((await guardAdmin(forged)).status, 401)
})

test("guardAdmin: a non-admin or untracked token is refused", async () => {
    process.env.NEXTAUTH_SECRET = SECRET
    assert.equal((await guardAdmin(await adminRequest("/api/admin/x", { ...staff, isAdmin: false }))).status, 401)
    assert.equal((await guardAdmin(await adminRequest("/api/admin/x", { ...staff, tracked: false }))).status, 401)
    assert.equal((await guardAdmin(await adminRequest("/api/admin/x", { ...staff, sessionId: undefined }))).status, 401)
})

test("guardAdmin: token signed with another secret is refused", async () => {
    process.env.NEXTAUTH_SECRET = "a-different-secret"
    assert.equal((await guardAdmin(await adminRequest("/api/admin/x", staff))).status, 401)
})

test("guardAdmin: valid admin passes; pending 2FA only reaches the 2FA endpoints", async () => {
    process.env.NEXTAUTH_SECRET = SECRET
    assert.equal(await guardAdmin(await adminRequest("/api/admin/customers", staff)), null)
    assert.equal(await guardAdmin(await adminRequest("/dashboard", staff)), null)

    const pending = { ...staff, requires2FA: true }
    assert.equal((await guardAdmin(await adminRequest("/api/admin/customers", pending))).status, 401)
    assert.equal(await guardAdmin(await adminRequest("/api/admin/2fa/verify", pending)), null)
    assert.equal(await guardAdmin(await adminRequest("/dashboard", pending)), null)
})

test("guardAdmin: fails closed when the secret is missing", async () => {
    delete process.env.NEXTAUTH_SECRET
    assert.equal((await guardAdmin(await adminRequest("/api/admin/x", staff))).status, 401)
})

// ── Balance changes and Founder alerts ──

const { applyBalanceChange } = await import("../lib/balance.ts")
const { escapeHtml, sendFounderAlert } = await import("../lib/email.ts")

function fakeTx(balance) {
    const writes = { user: [], transaction: [], activity: [] }
    return {
        writes,
        user: {
            findUnique: async () => (balance === null ? null : { id: "u1", balance }),
            update: async (args) => { writes.user.push(args) },
        },
        transaction: { create: async (args) => { writes.transaction.push(args) } },
        activity: { create: async (args) => { writes.activity.push(args) } },
    }
}

test("applyBalanceChange: add / subtract / set, with the approver in the log", async () => {
    const tx = fakeTx(100)
    const r = await applyBalanceChange(tx, { userId: "u1", mode: "add", amount: 50.555, actorName: "Admin A", approvedBy: "Founder" })
    assert.deepEqual(r, { ok: true, before: 100, balance: 150.56, change: 50.56 })
    assert.equal(tx.writes.user[0].data.balance, 150.56)
    assert.match(tx.writes.transaction[0].data.detail, /by Admin A, approved by Founder/)
    assert.equal(tx.writes.transaction[0].data.type, "adjustment")

    assert.equal((await applyBalanceChange(fakeTx(100), { userId: "u1", mode: "set", amount: 20, actorName: "x" })).balance, 20)
})

test("applyBalanceChange: refuses a negative result and writes nothing", async () => {
    const tx = fakeTx(10)
    const r = await applyBalanceChange(tx, { userId: "u1", mode: "subtract", amount: 11, actorName: "x" })
    assert.equal(r.ok, false)
    assert.equal(tx.writes.user.length + tx.writes.transaction.length + tx.writes.activity.length, 0)
    assert.equal((await applyBalanceChange(fakeTx(null), { userId: "u1", mode: "add", amount: 1, actorName: "x" })).ok, false)
})

test("email: values are escaped; an unconfigured mailer skips without throwing", async () => {
    assert.equal(escapeHtml(`<img src=x onerror="alert(1)">&'`), "&lt;img src=x onerror=&quot;alert(1)&quot;&gt;&amp;&#39;")
    delete process.env.SMTP_USER
    assert.equal(await sendFounderAlert("s\r\nBcc: evil@example.com", "h", [["a", "b"]]), false)
})
