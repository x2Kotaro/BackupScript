// Load test for /api/kaitan/report: N simulated accounts reporting at once.
// Uses a signed vk_ key for a made-up owner, so it touches no database and no
// real account; the runs live in the target server's memory and expire on
// their own (30 min). Run it against a local `next start`, not production.
//
//   KAITAN_SECRET=... node scripts/load-kaitan.mjs [baseUrl] [accounts] [rounds] [concurrency]
//   (falls back to NEXTAUTH_SECRET, like the server does)

import crypto from "node:crypto"

const BASE = (process.argv[2] || "http://localhost:3000").replace(/\/$/, "")
const ACCOUNTS = Number(process.argv[3] || 300)
const ROUNDS = Number(process.argv[4] || 3)
const CONCURRENCY = Number(process.argv[5] || 50)

const secret = process.env.KAITAN_SECRET || process.env.NEXTAUTH_SECRET
if (!secret) {
    console.error("KAITAN_SECRET or NEXTAUTH_SECRET must be set (same value as the server)")
    process.exit(2)
}
// 100 accounts per owner: one owner may hold at most MAX_ACCOUNTS_PER_OWNER (200)
const PER_OWNER = 100
const keyFor = (i) => {
    const owner = "90000" + String(process.pid).padStart(5, "0") + String(Math.floor(i / PER_OWNER)).padStart(4, "0")
    return `vk_${owner}_${crypto.createHmac("sha256", secret).update(`kaitan:${owner}`).digest("hex").slice(0, 32)}`
}

const report = (i, round) => JSON.stringify({
    userId: String(8_000_000_000 + i),
    name: `load${i}`,
    displayName: `Load ${i}`,
    hideName: true, // no Roblox lookups: measure the site, not Roblox
    mode: i % 2 ? "kaitan" : "manual",
    phase: "farming",
    progress: (round * 7 + i) % 100,
    uptime: round * 15,
    state: { Game: "Anime Zero", Rebirth: i % 50, Eggs: i, Money: i * 1000, Stats: [{ label: "Wave", value: String(round) }] },
})

async function send(i, round) {
    const t0 = performance.now()
    try {
        const res = await fetch(`${BASE}/api/kaitan/report`, {
            method: "POST",
            headers: { "Content-Type": "application/json", "x-valkyrie-key": keyFor(i) },
            body: report(i, round),
        })
        await res.arrayBuffer()
        return { ok: res.status === 200, status: res.status, ms: performance.now() - t0 }
    } catch (e) {
        return { ok: false, status: 0, ms: performance.now() - t0 }
    }
}

const pct = (sorted, p) => sorted[Math.min(sorted.length - 1, Math.floor((p / 100) * sorted.length))].toFixed(0)

console.log(`${ACCOUNTS} accounts × ${ROUNDS} rounds, concurrency ${CONCURRENCY} → ${BASE}`)
for (let round = 1; round <= ROUNDS; round++) {
    const jobs = Array.from({ length: ACCOUNTS }, (_, i) => i)
    const results = []
    const t0 = performance.now()
    await Promise.all(Array.from({ length: CONCURRENCY }, async () => {
        while (jobs.length) results.push(await send(jobs.shift(), round))
    }))
    const wall = (performance.now() - t0) / 1000
    const ms = results.map((r) => r.ms).sort((a, b) => a - b)
    const errors = results.filter((r) => !r.ok)
    const codes = [...new Set(errors.map((r) => r.status))].join(",")
    console.log(
        `round ${round}: ${(results.length / wall).toFixed(0)} req/s, p50 ${pct(ms, 50)}ms p95 ${pct(ms, 95)}ms max ${pct(ms, 100)}ms, errors ${errors.length}${codes ? ` (${codes})` : ""}`,
    )
}
console.log(`real load is ${ACCOUNTS} accounts / 15 s ≈ ${(ACCOUNTS / 15).toFixed(0)} req/s`)
