// Run with: npm test   (node's built-in runner; Node 22.6+ strips the TS types)
import { test } from "node:test"
import assert from "node:assert/strict"
import { extractAmount, parseBody, sameNotification } from "../lib/bank-notify.ts"

const KBANK = "บัญชี xxx-x-x8468-x  จำนวนเงิน 149.99 บาท  วันที่ 12 ต.ค. 69  23:01 น."

test("reads the amount from a real notification", () => {
    assert.equal(extractAmount({ text: KBANK }), 149.99)
})

test("explicit amount field wins over the text", () => {
    assert.equal(extractAmount({ amount: "70.44", text: KBANK }), 70.44)
    assert.equal(extractAmount({ amount: 150.51 }), 150.51)
})

test("thousands separators", () => {
    assert.equal(extractAmount({ text: "จำนวนเงิน 4,000.00 บาท" }), 4000)
    assert.equal(extractAmount({ text: "รับเงิน 1,234.56 บาท" }), 1234.56)
})

test("a time written with a dot is not mistaken for the amount", () => {
    assert.equal(extractAmount({ text: "เวลา 20.40 น. รับเงิน 150.78 บาท" }), 150.78)
    assert.equal(extractAmount({ text: "20.40 น. เงินเข้า ฿69.07" }), 69.07)
})

test("no amount with satang means no match", () => {
    assert.equal(extractAmount({ text: "แจ้งเตือนทั่วไป ไม่มียอดเงิน" }), null)
    assert.equal(extractAmount({}), null)
    assert.equal(extractAmount({ amount: "0" }), null)
})

test("broken JSON from MacroDroid still yields the amount", () => {
    // a line break and a quote pasted into the JSON template
    const raw = '{"text":"บัญชี xxx\n จำนวนเงิน 150.21 บาท "ด่วน""}'
    const { body, rawText, json } = parseBody(raw)
    assert.equal(json, false)
    assert.equal(extractAmount(body, rawText), 150.21)
})

test("valid JSON parses normally", () => {
    const { body, json } = parseBody(JSON.stringify({ text: KBANK }))
    assert.equal(json, true)
    assert.equal(extractAmount(body), 149.99)
})

test("a resend of the same notification is recognised, a new one is not", () => {
    assert.equal(sameNotification(KBANK, KBANK.replace(/\s+/g, " ")), true)
    assert.equal(sameNotification(KBANK, KBANK.replace("23:01", "23:05")), false)
    assert.equal(sameNotification(null, KBANK), false)
})
