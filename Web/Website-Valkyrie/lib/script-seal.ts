import { bodyKey } from "@/lib/script-ticket"
import { scriptOrigin, watermarkFor } from "@/lib/script-ticket"

/**
 * ══ Server-gated body seal ══
 *
 * /api/raw wraps a licensed body in this stub instead of the plain launch guard
 * (lib/script-guard.ts) when SCRIPT_SEAL=1. The body is ENCRYPTED with a key
 * only /api/whitelist/launch will hand back, and only for a launch token that
 * is still valid and bound to this HWID. The stub:
 *
 *   1. checks it was started by the loader (`chunk(ticket)`), like the old guard;
 *   2. asks /api/whitelist/launch for the key (sending the launch token it carries);
 *   3. decrypts the body with that key and runs it.
 *
 * The difference from the plain guard: the guard was a removable `if … return`
 * in front of plaintext, so a dumped copy ran once the guard was deleted. Here
 * the body is ciphertext — delete the stub and nothing decrypts it. The key
 * never travels in the file; it is fetched per run, expires with the launch
 * token (5 min), and is refused once the token no longer verifies. A copy
 * dumped from memory while it runs is still readable (nothing client-side stops
 * that), but it cannot be re-run elsewhere without a live licence minting a
 * fresh token.
 *
 * The cipher is an integer-only Park–Miller keystream, chained onto the
 * previous ciphertext byte (CBC-style), so it runs identically on Luau and
 * desktop Lua (the tests use luau) yet cannot be peeled a byte at a time. The
 * ciphertext is Base64 (A–Za–z0–9+/=, none of them special in a Lua string), so
 * it embeds as one plain `"…"` literal.
 */

const PM_A = 48271
const PM_M = 2147483647 // 2^31 - 1; A*state < 2^53, exact in a Lua double
const PM_Q = 44488 // floor(PM_M / PM_A), for Schrage's method
const PM_R = 3399 // PM_M % PM_A
const B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

/**
 * Encrypt `body` under seed `k` and Base64 the result. Mirrors the Lua decrypt
 * below. Each byte is offset by the Park–Miller keystream AND chained onto the
 * previous ciphertext byte (`prev`), so a plaintext byte decrypts only in order
 * behind all the ones before it — a captured ciphertext cannot be peeled a byte
 * at a time, and a known-plaintext stretch no longer hands back the bare
 * keystream for that region. O(n), one pass, still integer-only so Luau runs it.
 */
export function encryptBody(body: string, k: number): string {
    const bytes = Buffer.from(body, "utf8")
    const out = Buffer.allocUnsafe(bytes.length)
    let state = k % PM_M
    if (state <= 0) state += PM_M - 1
    // Runs on every paid-script fetch (~3 MB for the big hubs). Schrage's method gives
    // (PM_A * state) % PM_M exactly with 32-bit integer math, which V8 keeps in Smi/int32
    // registers instead of the float multiply + fmod of the plain form (~3-5x faster,
    // byte-identical output - see tests/script-seal.test.mjs).
    let prev = 0
    const n = bytes.length
    for (let i = 0; i < n; i++) {
        state = PM_A * (state % PM_Q) - PM_R * ((state / PM_Q) | 0)
        if (state < 0) state += PM_M
        prev = (bytes[i] + (state & 0xff) + prev) & 0xff
        out[i] = prev
    }
    return out.toString("base64")
}

/**
 * Lua that turns a Base64 ciphertext local `vkEnc` and an integer key `vkK` into
 * the source string `vkSrc`. Base64 decode and the keystream subtract are fused
 * into one pass so a large body is walked once. Shared by the real stub and the
 * offline round-trip test.
 */
function decodeToSrcLua(): string[] {
    return [
        "local vkA,vkM=48271,2147483647",
        "local vkSt=vkK%vkM",
        "if vkSt<=0 then vkSt=vkSt+vkM-1 end",
        `local vkAlpha=${JSON.stringify(B64)}`,
        "local vkLut={}",
        "for vkI=1,#vkAlpha do vkLut[string.byte(vkAlpha,vkI)]=vkI-1 end",
        "local vkOut={}",
        "local vkJ,vkBits,vkN,vkPrev=0,0,0,0",
        "for vkI=1,#vkEnc do",
        "local vkV=vkLut[string.byte(vkEnc,vkI)]",
        "if vkV then",
        "vkBits=vkBits*64+vkV vkN=vkN+6",
        "if vkN>=8 then",
        "vkN=vkN-8",
        "local vkP=2^vkN",
        "local vkEb=math.floor(vkBits/vkP)%256",
        "vkBits=vkBits%vkP",
        "vkSt=(vkA*vkSt)%vkM",
        "local vkB=(vkEb-(vkSt%256)-vkPrev)%256",
        "vkPrev=vkEb",
        "vkJ=vkJ+1 vkOut[vkJ]=string.char(vkB)",
        "end end end",
        "local vkSrc=table.concat(vkOut)",
    ]
}

/**
 * The full stub: `--[[vk:<watermark>]]` on the first line (so even the encrypted
 * file on the wire carries the HWID tag a leak is traced by), then a `do` block
 * that proves the loader started it, fetches the key, decrypts and runs.
 */
export function sealBody(
    body: string,
    slug: string,
    hwid: string | null | undefined,
    ticket: string,
    launch: string,
): string {
    const k = bodyKey(launch)
    if (!k) return body // no secret configured — nothing to seal with
    const enc = encryptBody(body, k)
    const query = new URLSearchParams({ slug, hwid: (hwid || "").trim(), k: launch }).toString()
    const url = `${scriptOrigin()}/api/whitelist/launch?${query}`
    return [
        `--[[vk:${watermarkFor(hwid)}]]`,
        "do",
        "local vkArg=...",
        `if vkArg~=${JSON.stringify(ticket)} then return end`,
        `local vkUrl=${JSON.stringify(url)}`,
        "local vkReq=(syn and syn.request) or (http and http.request) or http_request or request",
        "local vkK",
        "for vkTry=1,3 do",
        "local vkBody",
        'if vkReq then local s,r=pcall(vkReq,{Url=vkUrl,Method="GET"}) if s and type(r)=="table" and type(r.Body)=="string" then vkBody=r.Body end end',
        'if not vkBody then local s,r=pcall(function() return game:HttpGet(vkUrl) end) if s and type(r)=="string" then vkBody=r end end',
        "if vkBody then local vkM=string.match(vkBody,'\"k\":\"(%d+)\"') if vkM then vkK=tonumber(vkM) break end end",
        "if vkTry<3 then task.wait(vkTry*2) end",
        "end",
        "if not vkK then return end",
        `local vkEnc=${JSON.stringify(enc)}`,
        ...decodeToSrcLua(),
        // Runtime proof the body reads at its hidden checkpoints: the live key
        // and one Park-Miller step of it. Only a body started by this stub (a
        // real, unexpired launch) sees it; a raw dump run on its own does not.
        "local vkG=(getgenv and getgenv()) or _G",
        "vkG[string.char(0,0,114,116)]={vkK,(vkA*(vkK%vkM))%vkM}",
        "local vkFn=(loadstring or load)(vkSrc)",
        "if vkFn then return vkFn(...) end",
        "end",
    ].join("\n")
}

/**
 * Offline round-trip used by the test: the same decode path with the key handed
 * in as a literal instead of fetched, so it runs under a plain `luau` with no
 * network. Not served to anyone.
 */
export function sealTestChunk(body: string, k: number): string {
    const enc = encryptBody(body, k)
    return [
        `local vkK=${k}`,
        `local vkEnc=${JSON.stringify(enc)}`,
        ...decodeToSrcLua(),
        "local vkFn=(loadstring or load)(vkSrc)",
        "if vkFn then return vkFn() end",
    ].join("\n")
}
