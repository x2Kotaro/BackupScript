// Smoke test for the MacroDroid top-up webhook. Never sends an amount, so it can
// never credit anyone — safe to run against production after every deploy.
//
//   MACRODROID_SECRET=... node scripts/smoke-topup.mjs [baseUrl]
//
// baseUrl defaults to https://www.valkyriehub.net. Exits non-zero on any failure.

const BASE = (process.argv[2] || "https://www.valkyriehub.net").replace(/\/$/, "")
const SECRET = process.env.MACRODROID_SECRET || ""
const URL_ = `${BASE}/api/topup/macrodroid`

let failed = 0
const ok = (name, detail = "") => console.log(`  ✔ ${name}${detail ? `  (${detail})` : ""}`)
const bad = (name, detail = "") => { failed++; console.log(`  ✖ ${name}${detail ? `  (${detail})` : ""}`) }

async function post(url, { headers = {}, body = "", redirect = "manual" } = {}) {
    const t0 = Date.now()
    try {
        const res = await fetch(url, { method: "POST", headers: { "Content-Type": "application/json", ...headers }, body, redirect })
        const text = await res.text()
        let json = null
        try { json = JSON.parse(text) } catch {}
        return { status: res.status, json, ms: Date.now() - t0, location: res.headers.get("location") }
    } catch (e) {
        return { status: 0, json: null, ms: Date.now() - t0, error: String(e) }
    }
}

console.log(`MacroDroid webhook smoke test → ${URL_}\n`)

// 1. reachable and rejects strangers
{
    const r = await post(URL_, { body: "{}" })
    r.status === 401 ? ok("no secret → 401", `${r.ms}ms`) : bad("no secret → 401", `got ${r.status} ${r.error ?? ""}`)
}

// 2. the URL MacroDroid must use: redirects turn POST into GET and lose the body
if (BASE.startsWith("https://www.")) {
    for (const wrong of [BASE.replace("https://www.", "https://"), BASE.replace("https://", "http://")]) {
        const r = await post(`${wrong}/api/topup/macrodroid`, { body: "{}" })
        r.status >= 300 && r.status < 400
            ? ok(`${new URL(wrong).origin} redirects (${r.status}) — MacroDroid must NOT use it`)
            : console.log(`  • ${new URL(wrong).origin} → ${r.status}`)
    }
}

if (!SECRET) {
    console.log("\n  • MACRODROID_SECRET not set: skipping the authenticated checks")
} else {
    const auth = { "x-macro-secret": SECRET }

    // 3. heartbeat
    {
        const r = await post(URL_, { headers: auth, body: JSON.stringify({ heartbeat: true }) })
        r.status === 200 && r.json?.ok ? ok("heartbeat → 200", `${r.ms}ms`) : bad("heartbeat → 200", `got ${r.status}`)
    }

    // 4. secret accepted, no amount → 400 and nothing credited
    {
        const r = await post(URL_, { headers: auth, body: JSON.stringify({ text: "[smoke test] no amount" }) })
        r.status === 400 ? ok("no amount → 400 (secret accepted)") : bad("no amount → 400", `got ${r.status}`)
    }

    // 5. broken JSON (quote/newline from the bank text) must not crash the route
    {
        const r = await post(URL_, { headers: auth, body: '{"text":"[smoke test]\n "quoted" no amount"}' })
        r.status === 400 ? ok("broken JSON → 400, not 500") : bad("broken JSON → 400", `got ${r.status}`)
    }

    // 6. latency: MacroDroid's HTTP action times out; keep well under it
    {
        const times = []
        for (let i = 0; i < 5; i++) times.push((await post(URL_, { headers: auth, body: JSON.stringify({ heartbeat: true }) })).ms)
        const worst = Math.max(...times)
        worst < 3000 ? ok("latency", `worst ${worst}ms of 5`) : bad("latency", `worst ${worst}ms of 5`)
    }
}

console.log(failed ? `\n${failed} check(s) failed` : "\nall checks passed")
process.exit(failed ? 1 : 0)
