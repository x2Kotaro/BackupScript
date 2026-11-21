// Read-only smoke test of the whole site: pages render, public APIs answer,
// protected APIs refuse strangers, dev-only things are not exposed. Sends no
// session and changes nothing, so it is safe against production.
//
//   node scripts/smoke-site.mjs [baseUrl]      (default https://www.valkyriehub.net)

const BASE = (process.argv[2] || "https://www.valkyriehub.net").replace(/\/$/, "")
const SLOW_MS = 3000
let failed = 0

async function hit(path, init = {}) {
    const t0 = Date.now()
    try {
        const res = await fetch(BASE + path, { redirect: "manual", ...init })
        const text = await res.text()
        return { status: res.status, ms: Date.now() - t0, text }
    } catch (e) {
        return { status: 0, ms: Date.now() - t0, text: String(e) }
    }
}

function check(name, cond, detail) {
    if (cond) console.log(`  ✔ ${name}  (${detail})`)
    else { failed++; console.log(`  ✖ ${name}  (${detail})`) }
}

console.log(`Site smoke test → ${BASE}\n`)

console.log("Pages")
for (const path of ["/", "/product", "/topup", "/runner-status", "/product/license"]) {
    const r = await hit(path)
    check(`GET ${path}`, r.status === 200 && r.ms < SLOW_MS, `${r.status}, ${r.ms}ms`)
}

// a real category and product, discovered from the shop so the test follows the data
const shop = await hit("/product")
const category = shop.text.match(/slug\\?":\\?"([a-z0-9-]+)/)?.[1]
if (category) {
    const r = await hit(`/product/category/${category}`)
    check(`GET /product/category/${category}`, r.status === 200 && r.ms < SLOW_MS, `${r.status}, ${r.ms}ms`)
    const product = [...r.text.matchAll(/slug\\?":\\?"([a-z0-9-]+)/g)].map((m) => m[1]).find((s) => s !== category)
    if (product) {
        const d = await hit(`/product/${product}`)
        check(`GET /product/${product}`, d.status === 200 && d.ms < SLOW_MS, `${d.status}, ${d.ms}ms`)
    }
}

console.log("\nPublic APIs")
for (const path of ["/api/auth/providers", "/api/auth/csrf", "/api/stats", "/api/shop"]) {
    const r = await hit(path)
    check(`GET ${path}`, r.status === 200 && r.ms < SLOW_MS, `${r.status}, ${r.ms}ms`)
}

console.log("\nSecurity")
{
    const r = await hit("/api/auth/providers")
    check("only Discord login is offered", r.text.includes('"discord"') && !r.text.includes('"credentials"'), "no any-password Local Dev Login")
}
for (const path of ["/api/user/profile", "/api/kaitan/accounts", "/api/user/orders", "/api/admin/customers", "/api/admin/orders"]) {
    const r = await hit(path)
    check(`GET ${path} without login is refused`, r.status === 401 || r.status === 403, `${r.status}`)
}
{
    const r = await hit("/api/kaitan/report", { method: "POST", headers: { "Content-Type": "application/json" }, body: "{}" })
    check("kaitan report without key → 401", r.status === 401, `${r.status}`)
    const k = await hit("/api/kaitan/report", { method: "POST", headers: { "Content-Type": "application/json", "x-valkyrie-key": "vk_123456_" + "0".repeat(32) }, body: "{}" })
    check("kaitan report with forged key → 401", k.status === 401, `${k.status}`)
}
{
    // fails until SCRIPT_TICKET_ENFORCE=1 is set in Plesk; after that it must pass
    const roblox = { headers: { "User-Agent": "Roblox/WinInet" } }
    const open = await hit("/api/raw/loading", roblox)
    check("loader is open to executors", open.status === 200, `${open.status}`)
    const paid = await hit("/api/raw/anime-zero", roblox)
    check("paid script without a ticket is refused", paid.status === 403, `${paid.status}`)
    const forged = await hit("/api/raw/anime-zero?ticket=9999999999999.AAAA&hwid=x", roblox)
    check("paid script with a forged ticket is refused", forged.status === 403, `${forged.status}`)
}
for (const path of ["/api/auth-debug", "/preview-report", "/preview-control", "/api/dev-kaitan"]) {
    const r = await hit(path)
    check(`${path} is gone`, r.status === 404, `${r.status}`)
}
{
    const res = await fetch(BASE + "/", { redirect: "manual" }).catch(() => null)
    const h = res?.headers
    check("X-Frame-Options on pages", h?.get("x-frame-options") === "DENY", h?.get("x-frame-options") ?? "missing")
    check("CSP on pages", !!h?.get("content-security-policy"), h?.get("content-security-policy") ? "present" : "missing")
}

console.log(failed ? `\n${failed} check(s) failed` : "\nall checks passed")
process.exit(failed ? 1 : 0)
