import crypto from "crypto"
import { encryptBody } from "@/lib/script-seal"
import { bodyKey, scriptOrigin, watermarkFor } from "@/lib/script-ticket"
import { scriptAccess, SCRIPT_MAPS } from "@/lib/script-access"
import { attachScriptUi, extractScriptUi, readScriptUi } from "@/lib/script-ui"

/**
 * ══ VM obfuscation for what /api/raw serves around the body ══
 *
 * Two things a cracker reads first are plain Lua today: the loader (slug
 * `loading`, open to everyone) and the ticket stub /api/raw puts in front of a
 * licensed body (lib/script-guard.ts / lib/script-seal.ts). Reading them shows
 * the whole protocol -- the transport cipher, how the ticket is compared, the
 * launch endpoint, the seal's keystream, the beacon the body checks. This file
 * runs both through the vendored Clyde VM (vendor/clyde, same build as
 * tools/obfuscate) before they leave the server.
 *
 *   * Loader / other open slugs (SCRIPT_OBF_OPEN, comma list): the stored source
 *     is obfuscated on the way out, cached by its sha256, so a push is picked up
 *     on the next fetch and the database keeps the readable copy.
 *   * Ticket stub (SCRIPT_OBF_STUB=1): ONE fixed Lua program with no per-request
 *     data in it, obfuscated once and re-obfuscated every SCRIPT_OBF_STUB_TTL
 *     minutes (default 30) so the bytes keep changing. The per-request values
 *     (ticket, launch URL, ciphertext) are handed to it as arguments by a tiny
 *     plain wrapper -- they are not secrets, the protocol around them is.
 *
 * Two Clyde limits shape the stub:
 *   * its VM drops the chunk's top-level `...`, so the obfuscated program only
 *     RETURNS a function and the plain wrapper calls it with `table.pack(...)`;
 *   * its VM runs 11-66x slower than native, so the seal's per-byte decrypt loop
 *     is a string constant inside the program, compiled with loadstring at run
 *     time: hidden (encrypted) at rest, native speed when it runs.
 */

type Clyde = {
    lex: (src: string) => { tokens: unknown[]; errors: unknown[] }
    parseWithErrors: (tokens: unknown[]) => { ast: unknown; errors: unknown[] }
    obfuscate: (ast: unknown, opts: { renameLocals: boolean; preserveGlobals: boolean }) => unknown
    compile: (ast: unknown) => unknown
    generateVM: (chunk: unknown, opts: { level: string; executorGlobals: boolean; noCompression?: boolean; forceFeatures?: string[] }) => string
}

let clyde: Promise<Clyde> | null = null
function loadClyde(): Promise<Clyde> {
    clyde ??= import("../vendor/clyde/dist/index.js") as unknown as Promise<Clyde>
    return clyde
}

/**
 * ══ Hardened feature set (the `harden` path) ══
 *
 * The `--vm` default (level "normal") shuffles opcodes per build, but encodes
 * string constants with a LINEAR keystream `(xorKey + i*xorStep + index) & 0xFF`
 * and does nothing else: two known plaintexts recover xorKey/xorStep, the opcode
 * handlers lower 1:1 back to Lua, and a generic Clyde devirtualizer lifts the
 * whole chunk no matter how its locals are named. That is the exact hole a
 * reconstruction of KingLegacy walked through.
 *
 * These Clyde features, forced on at level "normal", close it without touching
 * the level-"max" anti-debug/anti-dump/sandbox-detect bundle (those probe the
 * executor and have false-positived real users before — see the loader's dump
 * guard history), and without max's VM-in-VM (5x size, 11-66x already slow) or
 * its console telemetry:
 *   - lazyDecode + stringMutation : constants keyed by a per-string hash chain
 *     folding each decoded byte back in — NON-LINEAR, so known-plaintext is dead;
 *   - superOperators              : fuses opcode runs into new ops, so the ISA
 *     shape differs per build and no fixed handler table lifts it;
 *   - nonLinearJumps              : jump targets XOR-encoded, control flow hidden;
 *   - constantFolding             : numbers emitted as arithmetic, never literal;
 *   - stringFragment + nopCamouflage : split strings + decoy chunks for noise.
 * Every key is reseeded per build from entropy (vm-gen seeds from Date.now^rand),
 * so a crack of one push does not transfer to the next. Verified: 8/8 builds of
 * two programs (incl. metatables/varargs/pcall/format) run identically to source;
 * ~+7% size over the "normal" build.
 *
 * antiTamper/contextOpcodes are NOT forced: their runtime check/decode is gated
 * behind level "max" in vm-gen, so forcing them at "normal" only encodes without
 * decoding (a broken chunk) or computes a hash nothing checks.
 */
const HARDEN_FEATURES = [
    "lazyDecode",
    "stringMutation",
    "superOperators",
    "nonLinearJumps",
    "constantFolding",
    "stringFragment",
    "nopCamouflage",
]

/**
 * Same pipeline as `node tools/clyde/dist/cli/obfuscate.js --vm`, minus Clyde's
 * leading `--[[ banner ]]` (it names the obfuscator). Throws on a syntax error.
 *
 * `harden` forces the non-linear / fused feature set above (HARDEN_FEATURES).
 * It is for the paid body embedded on push (embedForPush) -- the one a cracker
 * actually attacks. The loader and the fixed stub stay on the plain "normal"
 * build: they must run first on every executor before any whitelist state
 * exists, so they get the most conservative, longest-proven pipeline.
 */
export async function obfuscateLua(source: string, opts: { harden?: boolean } = {}): Promise<string> {
    const c = await loadClyde()
    const { tokens, errors } = c.lex(source)
    if (errors.length > 0) throw new Error(`clyde lex: ${JSON.stringify(errors[0])}`)
    // parse() alone recovers from a syntax error and builds a broken program
    const parsed = c.parseWithErrors(tokens)
    if (parsed.errors.length > 0) throw new Error(`clyde parse: ${JSON.stringify(parsed.errors[0])}`)
    const ast = c.obfuscate(parsed.ast, { renameLocals: true, preserveGlobals: true })
    let out = c.generateVM(c.compile(ast), {
        level: "normal",
        executorGlobals: true,
        ...(opts.harden ? { forceFeatures: HARDEN_FEATURES } : {}),
    }).trimStart()
    if (out.startsWith("--[[")) {
        const end = out.indexOf("]]")
        if (end >= 0) out = out.slice(end + 2).trimStart()
    }
    return packLua(hideEnvProbe(out))
}

/**
 * Clyde's VM resolves a global by indexing the script environment, which it emits
 * verbatim as `(type(getfenv)=="function" and getfenv(0) or _G)` at every lookup.
 * That exact phrase is a fixed signature a deobfuscator greps for, and it names
 * `getfenv` once per lookup in the clear. Hoist the environment to one local with
 * a random name and read `getfenv` into its own local first, so the signature
 * phrase never appears and `getfenv` is named a single time, as a plain assignment
 * that reads like any script's. `getfenv` is the one primitive that must be named
 * to reach the environment table before any other global can be fetched by its
 * (already encoded) name; it cannot be removed entirely without breaking the
 * cross-executor bootstrap. Behaviour is identical -- the local holds the same
 * table, assigned once before first use.
 */
function hideEnvProbe(out: string): string {
    const probe = '(type(getfenv)=="function" and getfenv(0) or _G)'
    if (!out.includes(probe)) return out
    const g = "_" + crypto.randomBytes(5).toString("hex")
    const env = "_" + crypto.randomBytes(5).toString("hex")
    const prologue = `local ${g}=getfenv\nlocal ${env}=(type(${g})=="function" and ${g}(0)) or _G\n`
    return prologue + out.split(probe).join(env)
}

/** A fresh random Lua identifier, e.g. `_a1b2c3d4`. */
function rid(): string {
    return "_" + crypto.randomBytes(4).toString("hex")
}

/** `v` as a random two-term sum, so the constant never appears literally. */
function num(v: number): string {
    const r = crypto.randomInt(1, v)
    return `(${r}+${v - r})`
}

/**
 * ══ Outer packer ══
 *
 * Clyde is open source (vendor/clyde/SOURCE.md), so a deobfuscator can carry a
 * Clyde devirtualizer and lift the VM back no matter how its locals are named.
 * The defence is to not ship anything that reads as Clyde: encrypt the whole
 * VM chunk under a per-build key and emit a small plain loader that decrypts it
 * at run time and loadstrings the result. A site that recognises the Clyde VM
 * now sees only a generic loader and an opaque Base64 blob -- the Clyde bytes
 * exist only in memory after the loader runs. This does not stop an attacker who
 * runs the script and dumps the decrypted chunk (then still faces the VM), but
 * it defeats the upload-a-file deobfuscators the Clyde devirtualizer powers.
 *
 * The cipher is the proven encryptBody / Park–Miller pair the seal already uses
 * (same integer-only math on Luau and desktop Lua). Every name here is random
 * and the key changes each build, so the loader carries no fixed signature; the
 * key rides in the file because a self-decrypting chunk must, which is the known
 * ceiling of any client-side packer.
 */
function packLua(chunk: string): string {
    const k = crypto.randomInt(1, 2147483647)
    const enc = encryptBody(chunk, k)
    const B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    const nA = rid(), nM = rid(), nSt = rid(), nAlpha = rid(), nLut = rid()
    const nI = rid(), nV = rid(), nBits = rid(), nN = rid(), nP = rid()
    const nEb = rid(), nOut = rid(), nJ = rid(), nB = rid(), nEnc = rid()
    const nPrev = rid()
    // Every constant (Park–Miller multiplier/modulus and the key) is built from a
    // random sum so none of them shows up literally for a signature scan.
    return [
        `local ${nA},${nM}=${num(48271)},${num(2147483647)}`,
        `local ${nSt}=${num(k)}%${nM}`,
        `if ${nSt}<=0 then ${nSt}=${nSt}+${nM}-1 end`,
        `local ${nAlpha}=${JSON.stringify(B64)}`,
        `local ${nLut}={}`,
        `for ${nI}=1,#${nAlpha} do ${nLut}[string.byte(${nAlpha},${nI})]=${nI}-1 end`,
        `local ${nEnc}=${JSON.stringify(enc)}`,
        `local ${nOut},${nJ},${nBits},${nN},${nPrev}={},0,0,0,0`,
        `for ${nI}=1,#${nEnc} do`,
        `local ${nV}=${nLut}[string.byte(${nEnc},${nI})]`,
        `if ${nV} then`,
        `${nBits}=${nBits}*64+${nV} ${nN}=${nN}+6`,
        `if ${nN}>=8 then ${nN}=${nN}-8 local ${nP}=2^${nN} local ${nEb}=math.floor(${nBits}/${nP})%256 ${nBits}=${nBits}%${nP}`,
        `${nSt}=(${nA}*${nSt})%${nM} local ${nB}=(${nEb}-(${nSt}%256)-${nPrev})%256 ${nPrev}=${nEb} ${nJ}=${nJ}+1 ${nOut}[${nJ}]=string.char(${nB})`,
        `end end end`,
        `return (loadstring or load)(table.concat(${nOut}))()`,
    ].join("\n")
}

// ── embed on push ──────────────────────────────────────────────────────────

/**
 * The token check every paid body gets on push, compiled INTO the VM. It needs
 * what only a real launch provides: the ticket the loader hands the chunk and
 * the beacon the launch guard / seal sets once /api/whitelist/launch vouched for
 * this copy. A dump that was cut out of its stub has neither and stops silently.
 * The constants go through strings because Clyde leaves numbers in the clear.
 */
const TOKEN_CHECK = [
    "do",
    "local vkT=...",
    "local vkB=((getgenv and getgenv()) or _G)[string.char(0,0,114,116)]",
    "local vkM,vkA=tonumber('2147483647'),tonumber('48271')",
    "if type(vkT)~='string' or #vkT<12 or type(vkB)~='table' or type(vkB[1])~='number' or (vkB[1]%vkM*vkA)%vkM~=vkB[2] then return end",
    "end",
].join("\n")

const SOURCE_TAG = /^--\[\[vksrc:([0-9a-f]{64})\]\]\n/

/** sha256 of the source a pushed body was built from, null for a body stored as pushed. */
export function pushedSourceSha(stored: string): string | null {
    return SOURCE_TAG.exec(stored)?.[1] ?? null
}

/**
 * What /api/admin/scripts/push stores for a paid script: token check + source,
 * VM-obfuscated, tagged with the source's sha256 so the push tool can still tell
 * "already live" (a Clyde build differs every time). Open scripts stay as pushed,
 * SCRIPT_OBF_OPEN covers them on serve.
 *
 * The VM drops a chunk's top-level `...`, but a function inside it keeps its own
 * varargs, so the whole body becomes one function that the plain tail calls with
 * the chunk's `...`. That keeps the ticket visible to a source that reads `...`
 * (Anime-Zero's `local VkTk = ...`), with no plain prologue left outside the VM.
 */
export async function embedForPush(source: string, sha: string): Promise<string> {
    // Hardening is env-gated and OFF by default: the forced superOperators/
    // nonLinearJumps profile regressed the large King Legacy build at runtime
    // ("too many results to unpack" inside the VM) even though it passed the
    // small offline tests. The plain level-"normal" build is the proven one.
    // Re-enable with SCRIPT_OBF_HARDEN=1 once the offending feature is isolated.
    const program = await obfuscateLua(`return function(...)\n${TOKEN_CHECK}\n${source}\nend`, { harden: process.env.SCRIPT_OBF_HARDEN === "1" })
    return `--[[vksrc:${sha}]]\nreturn (function()\n${program}\nend)()(...)`
}

/**
 * The body to store for a slug an admin saves, from the raw source they upload
 * — the one place every save path (the `push` CLI and the admin web UI) decides
 * whether to obfuscate. A LICENSED (paid) slug is stored with the token check
 * embedded and VM-obfuscated (`embedForPush`), so the serve-time seal can
 * encrypt it per fetch. OPEN scripts (the loader, UI libraries) and UNLISTED
 * slugs are stored exactly as uploaded: an open script carries nothing to gate,
 * and an unlisted slug has no map, so /api/raw never sets the beacon an embedded
 * body checks — embedding one would brick it. `raw: true` forces the as-uploaded
 * body for a licensed slug too, the escape hatch for a VM build that misbehaves.
 *
 * `uploadedB64` is the base64 source (storedScriptContent); `currentB64` the
 * body already stored, or null when creating. An unchanged source is left
 * byte-for-byte alone (`changed: false`) so re-saving a script's name or
 * visibility never reshuffles a working build. Throws if the obfuscator fails,
 * so a caller that means to embed never silently stores a plain paid body.
 */
export async function embedStoredContent(
    slug: string,
    uploadedB64: string,
    currentB64: string | null,
    raw = false,
): Promise<{ content: string; embedded: boolean; changed: boolean }> {
    const source = Buffer.from(uploadedB64, "base64").toString("utf-8")
    // The admin editor loads the stored body; saving it back (say to flip
    // isActive) re-uploads a body that is already built. Wrapping it a second
    // time would double the VM and brick it, so a body that already carries a
    // build tag is stored exactly as uploaded.
    if (pushedSourceSha(source) !== null) {
        return { content: uploadedB64, embedded: true, changed: currentB64 !== uploadedB64 }
    }
    const embed = !raw && scriptAccess(slug).kind === "licensed"
    if (!embed) {
        return { content: uploadedB64, embedded: false, changed: currentB64 !== uploadedB64 }
    }
    const sha = crypto.createHash("sha256").update(source).digest("hex")
    if (currentB64) {
        const current = Buffer.from(currentB64, "base64").toString("utf-8")
        if (pushedSourceSha(current) === sha) {
            if (readScriptUi(current)?.sourceSha === sha) return { content: currentB64, embedded: true, changed: false }
            const ui = extractScriptUi(source, SCRIPT_MAPS[slug] || slug)
            const content = ui ? Buffer.from(attachScriptUi(current, ui)).toString("base64") : currentB64
            return { content, embedded: true, changed: content !== currentB64 }
        }
    }
    const built = await embedForPush(source, sha)
    const ui = extractScriptUi(source, SCRIPT_MAPS[slug] || slug)
    const content = Buffer.from(ui ? attachScriptUi(built, ui) : built).toString("base64")
    return { content, embedded: true, changed: true }
}

// ── open slugs (the loader) ────────────────────────────────────────────────

const openCache = new Map<string, Promise<string>>()

export function obfOpenSlugs(): Set<string> {
    // Secure by default: the loader (slug `loading`) ships VM-obfuscated unless
    // SCRIPT_OBF_OPEN is set to another list, or to `none`/`off` to disable.
    // A build failure still falls back to the plain source (obfuscateOpen), so
    // this can never take the loader down -- only serve it readable.
    const raw = process.env.SCRIPT_OBF_OPEN
    if (raw === undefined) return new Set(["loading"])
    if (raw.trim().toLowerCase() === "none" || raw.trim().toLowerCase() === "off") return new Set()
    return new Set(raw.split(",").map((s) => s.trim()).filter(Boolean))
}

/**
 * The obfuscated copy of an open script, built once per distinct source. A
 * failed build is dropped from the cache and the plain source is served, so a
 * Clyde bug can never take the loader down.
 */
export async function obfuscateOpen(slug: string, source: string): Promise<string> {
    const sha = crypto.createHash("sha256").update(source).digest("hex")
    const key = `${slug}:${sha}`
    let job = openCache.get(key)
    if (!job) {
        for (const old of openCache.keys()) if (old.startsWith(`${slug}:`)) openCache.delete(old)
        job = obfuscateLua(source)
        openCache.set(key, job)
    }
    try {
        return await job
    } catch (error) {
        openCache.delete(key)
        console.error(`[script-obf] ${slug} served plain, obfuscation failed:`, error)
        return source
    }
}

// ── ticket stub ────────────────────────────────────────────────────────────

/**
 * Native decrypt (Base64 + Park–Miller byte subtract), the same cipher as
 * lib/script-seal.ts encryptBody (keystream + ciphertext chaining). Returned as source so the stub can compile it
 * with loadstring and keep it out of the VM.
 */
const DECODE_LUA = [
    "return function(e,k)",
    "local A,M=48271,2147483647",
    "local s=k%M if s<=0 then s=s+M-1 end",
    "local a='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'",
    "local l={} for i=1,#a do l[string.byte(a,i)]=i-1 end",
    "local o,j,b,n,pv={},0,0,0,0",
    "for i=1,#e do local v=l[string.byte(e,i)] if v then",
    "b=b*64+v n=n+6",
    "if n>=8 then n=n-8 local p=2^n local x=math.floor(b/p)%256 b=b%p",
    "s=(A*s)%M j=j+1 o[j]=string.char((x-(s%256)-pv)%256) pv=x end end end",
    "return table.concat(o)",
    "end",
].join("\n")

/**
 * The stub program. Returns `function(args, ticket, url, enc)`:
 *   args   - table.pack of the chunk's `...` (the loader passes the ticket);
 *   ticket - the ticket this copy was served for;
 *   url    - /api/whitelist/launch with this copy's launch token;
 *   enc    - the sealed body (Base64 ciphertext), or nil for the plain guard.
 * Gives back `true, fn` (sealed: fn = the decrypted body), `true` (guard: go
 * on), or `false` (stop, silently). Sets the beacon the body checks.
 */
function stubProgram(): string {
    return [
        "return function(vkArgs,vkTicket,vkUrl,vkEnc)",
        "if type(vkArgs)~='table' or vkArgs[1]~=vkTicket then return false end",
        "local vkReq=(syn and syn.request) or (http and http.request) or http_request or request",
        "local vkOk,vkK=false,nil",
        "for vkTry=1,3 do",
        "local vkBody",
        "if vkReq then local s,r=pcall(vkReq,{Url=vkUrl,Method='GET'}) if s and type(r)=='table' and type(r.Body)=='string' and r.Body~='' then vkBody=r.Body end end",
        "if not vkBody then local s,r=pcall(function() return game:HttpGet(vkUrl) end) if s and type(r)=='string' and r~='' then vkBody=r end end",
        "if vkBody then",
        "vkOk=string.find(vkBody,'\"valid\":true',1,true)~=nil",
        "local vkKs=string.match(vkBody,'\"k\":\"(%d+)\"')",
        "if vkKs then vkK=tonumber(vkKs) end",
        "if vkOk then break end",
        "end",
        "if vkTry<3 then task.wait(vkTry*2) end",
        "end",
        "if not vkOk then return false end",
        // Clyde encrypts string constants but leaves numbers in the clear, so
        // the beacon's Park–Miller constants and key go through strings.
        "if vkK then local vkA,vkM=tonumber('48271'),tonumber('2147483647') local vkG=(getgenv and getgenv()) or _G vkG[string.char(0,0)..'rt']={vkK,(vkA*(vkK%vkM))%vkM} end",
        "if vkEnc==nil then return true end",
        "if not vkK then return false end",
        `local vkDecode=(loadstring or load)(${luaLong(DECODE_LUA)})()`,
        "local vkFn=(loadstring or load)(vkDecode(vkEnc,vkK))",
        "if not vkFn then return false end",
        "return true,vkFn",
        "end",
    ].join("\n")
}

/** A Lua long string that cannot be closed early by its own content. */
function luaLong(text: string): string {
    let eq = "="
    while (text.includes(`]${eq}]`)) eq += "="
    return `[${eq}[${text}]${eq}]`
}

let stub: { at: number; job: Promise<string> } | null = null

function stubTtlMs(): number {
    const minutes = Number(process.env.SCRIPT_OBF_STUB_TTL) || 30
    return Math.max(1, minutes) * 60_000
}

/** The obfuscated stub program, rebuilt every SCRIPT_OBF_STUB_TTL minutes. */
export async function obfStub(): Promise<string> {
    if (!stub || Date.now() - stub.at > stubTtlMs()) {
        const job = obfuscateLua(stubProgram())
        stub = { at: Date.now(), job }
        job.catch(() => { if (stub?.job === job) stub = null })
    }
    return stub.job
}

/** Secure by default: the obfuscated stub ships unless SCRIPT_OBF_STUB=0. */
export function obfStubEnabled(): boolean {
    return process.env.SCRIPT_OBF_STUB !== "0"
}

function launchUrl(slug: string, hwid: string | null | undefined, launch: string): string {
    const query = new URLSearchParams({ slug, hwid: (hwid || "").trim(), k: launch }).toString()
    return `${scriptOrigin()}/api/whitelist/launch?${query}`
}

/**
 * Obfuscated replacement for sealBody: the plain part is only the watermark,
 * the call and the per-request values. Everything stays inside one `do` block
 * so nothing counts against the body's 200-local limit.
 */
export async function obfSealBody(
    body: string,
    slug: string,
    hwid: string | null | undefined,
    ticket: string,
    launch: string,
): Promise<string> {
    const k = bodyKey(launch)
    if (!k) return body
    const program = await obfStub()
    return [
        `--[[vk:${watermarkFor(hwid)}]]`,
        "do",
        "local vkRun=(function()",
        program,
        "end)()",
        `local vkOk,vkFn=vkRun(table.pack(...),${JSON.stringify(ticket)},${JSON.stringify(launchUrl(slug, hwid, launch))},${JSON.stringify(encryptBody(body, k))})`,
        "if not (vkOk and vkFn) then return end",
        "return vkFn(...)",
        "end",
    ].join("\n")
}

/** Obfuscated replacement for launchGuard (SCRIPT_SEAL off): the body follows in plain. */
export async function obfLaunchGuard(
    slug: string,
    hwid: string | null | undefined,
    ticket: string,
    launch: string,
): Promise<string> {
    const program = await obfStub()
    return [
        "do",
        "local vkRun=(function()",
        program,
        "end)()",
        `if not vkRun(table.pack(...),${JSON.stringify(ticket)},${JSON.stringify(launchUrl(slug, hwid, launch))}) then return end`,
        "end",
    ].join("\n")
}

/** Offline chunk for the test: the obfuscated stub with a fake request() that hands back `k`. */
export async function obfSealTestChunk(body: string, k: number, ticket: string): Promise<string> {
    const program = await obfStub()
    return [
        `request=function() return {Body='{"valid":true,"k":"${k}"}'} end local vkEnv=setmetatable({},{__index=getfenv()}) getgenv=function() return vkEnv end`,
        "local vkRun=(function()",
        program,
        "end)()",
        `local vkOk,vkFn=vkRun({${JSON.stringify(ticket)},n=1},${JSON.stringify(ticket)},"http://x",${JSON.stringify(encryptBody(body, k))})`,
        "if not (vkOk and vkFn) then return 'refused' end",
        `return vkFn(${JSON.stringify(ticket)})`,
    ].join("\n")
}
