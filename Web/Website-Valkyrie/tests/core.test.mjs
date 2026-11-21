// Run with: npm test
import { test } from "node:test"
import assert from "node:assert/strict"
import { buildPromptPayPayload } from "../lib/promptpay.ts"
import { GRACE_HOURS, claimableWhere, graceCutoff } from "../lib/bank-topup.ts"
import { hasPermission, parsePermissions, serializePermissions } from "../lib/permissions.ts"
import { gameKey, getSettings, putSettings } from "../lib/kaitan-settings.ts"
import { daysLeft, durationLabelToDays, MAX_ADD_DAYS, parseAddDays, parsePlans } from "../lib/license.ts"

// Independent CRC-16/CCITT-FALSE, so the payload's checksum is checked against
// something other than the code that produced it.
function crc16(str) {
    let crc = 0xffff
    for (const ch of Buffer.from(str, "latin1")) {
        crc ^= ch << 8
        for (let i = 0; i < 8; i++) crc = crc & 0x8000 ? ((crc << 1) ^ 0x1021) & 0xffff : (crc << 1) & 0xffff
    }
    return crc.toString(16).toUpperCase().padStart(4, "0")
}

// ── Active keys: days left shown to the owner ─────────────────────────────

test("license: daysLeft rounds up and treats no expiry as permanent", () => {
    const now = new Date("2026-11-01T00:00:00Z")
    assert.equal(daysLeft(null, now), null)
    assert.equal(daysLeft(new Date("2026-11-01T12:00:00Z"), now), 1)
    assert.equal(daysLeft(new Date("2026-12-01T00:00:00Z"), now), 30)
    assert.equal(daysLeft(new Date("2026-12-01T00:00:01Z"), now), 31)
})

test("license: parseAddDays only accepts whole days in range", () => {
    assert.equal(parseAddDays(30), 30)
    assert.equal(parseAddDays(" 7 "), 7)
    assert.equal(parseAddDays(MAX_ADD_DAYS), MAX_ADD_DAYS)
    for (const bad of [0, -1, 1.5, MAX_ADD_DAYS + 1, "", "abc", null, undefined]) {
        assert.equal(parseAddDays(bad), null, String(bad))
    }
})

// ── Product plans: the label decides how many days the keys grant ─────────

test("plans: duration labels map to the days the keys grant", () => {
    assert.equal(durationLabelToDays("7 วัน"), 7)
    assert.equal(durationLabelToDays("14 วัน"), 14)
    assert.equal(durationLabelToDays("1 เดือน"), 30)
    assert.equal(durationLabelToDays("1 ปี"), 365)
    assert.equal(durationLabelToDays("ถาวร"), null)
    for (const bad of ["", "0 วัน", "7d", "สักพัก"]) assert.equal(durationLabelToDays(bad), undefined, bad)
})

test("plans: rows are validated before anything is written", () => {
    assert.deepEqual(parsePlans([{ duration: "7 วัน", price: "69", originalPrice: "" }], "ถาวร"), [
        { id: undefined, duration: "7 วัน", days: 7, price: 69, originalPrice: null },
    ])
    assert.equal(typeof parsePlans([{ duration: "ถาวร", price: "69" }], "ถาวร"), "string", "same as the parent")
    assert.equal(typeof parsePlans([{ duration: "7 วัน", price: "1" }, { duration: "7 วัน", price: "2" }], "ถาวร"), "string", "duplicate")
    assert.equal(typeof parsePlans([{ duration: "7 วัน", price: "" }], "ถาวร"), "string", "no price")
    assert.equal(typeof parsePlans([{ duration: "7d", price: "1" }], "ถาวร"), "string", "unknown label")
    assert.equal(typeof parsePlans("nope", "ถาวร"), "string")
})

// ── PromptPay QR: a wrong payload sends money to the wrong place ──────────

test("promptpay: phone number target, amount locked, valid CRC", () => {
    const p = buildPromptPayPayload("081-234-5678", 149.99)
    assert.ok(p)
    assert.ok(p.includes("0113" + "0066812345678"), "phone becomes 0066 + 9 digits")
    assert.ok(p.includes("5406149.99"), "amount tag carries the satang code")
    assert.ok(p.includes("010212"), "dynamic QR: one-time, amount cannot be edited")
    assert.equal(p.slice(-4), crc16(p.slice(0, -4)))
})

test("promptpay: national id and e-wallet targets", () => {
    assert.ok(buildPromptPayPayload("1234567890123", 1)?.includes("02131234567890123"))
    assert.ok(buildPromptPayPayload("123456789012345", 1)?.includes("0315123456789012345"))
})

test("promptpay: invalid target refuses instead of guessing", () => {
    assert.equal(buildPromptPayPayload("12345", 10), null)
    assert.equal(buildPromptPayPayload("", 10), null)
})

test("promptpay: amount always has two decimals", () => {
    assert.ok(buildPromptPayPayload("0812345678", 70)?.includes("540570.00"))
})

// ── bank top-up lifecycle ─────────────────────────────────────────────────

test("bank topup: late transfers are claimable for the whole grace period", () => {
    const now = new Date("2026-10-12T16:00:00Z")
    assert.equal(now.getTime() - graceCutoff(now).getTime(), GRACE_HOURS * 3600e3)
    const where = claimableWhere(now)
    assert.deepEqual(where.status.in.sort(), ["expired", "pending"])
    assert.equal(where.createdAt.gt.getTime(), graceCutoff(now).getTime())
})

// ── admin permissions ─────────────────────────────────────────────────────

test("permissions: owner passes, admin needs the toggle, user never", () => {
    const owner = { user: { isAdmin: true, isOwner: true, permissions: [] } }
    const admin = { user: { isAdmin: true, isOwner: false, permissions: ["orders"] } }
    const user = { user: { isAdmin: false, isOwner: false, permissions: ["orders"] } }
    assert.equal(hasPermission(owner, "customers"), true)
    assert.equal(hasPermission(admin, "orders"), true)
    assert.equal(hasPermission(admin, "customers"), false)
    assert.equal(hasPermission(user, "orders"), false, "a forged permissions list without isAdmin is ignored")
    assert.equal(hasPermission(null, "orders"), false)
})

test("permissions: stored blob is cleaned of unknown keys", () => {
    assert.deepEqual(parsePermissions('["orders","hack","orders"]'), ["orders", "orders"])
    assert.deepEqual(parsePermissions("not json"), [])
    assert.equal(serializePermissions(["orders", "bogus", "orders"]), '["orders"]')
})

// ── Kaitan global settings: the newest write must always win ─────────────

test("kaitan settings: newest `at` wins, a stale copy cannot overwrite", () => {
    const owner = "test-owner-" + Date.now()
    putSettings(owner, "anime-zero", { a: 1 }, 2000)
    assert.deepEqual(putSettings(owner, "anime-zero", { a: 0 }, 1000).values, { a: 1 })
    assert.deepEqual(putSettings(owner, "anime-zero", { a: 2 }, 3000).values, { a: 2 })
    assert.deepEqual(getSettings(owner, "anime-zero")?.values, { a: 2 })
    assert.equal(getSettings(owner, "other-game"), null)
})

test("kaitan settings: game name maps to its settings key", () => {
    assert.equal(gameKey(" Anime Zero "), "anime-zero")
    assert.equal(gameKey("Something Else"), null)
    assert.equal(gameKey(undefined), null)
})
