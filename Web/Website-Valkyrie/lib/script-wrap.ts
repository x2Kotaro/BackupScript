import crypto from "crypto"

/**
 * ══ Polymorphic wrapping for /api/raw ══
 *
 * Wraps a script body in a self-decoding Lua stub that differs on every fetch:
 * random keys, seeds and identifier names; decoy junk code (numbers, nested
 * calls, metatables); the payload serialised through one of several codecs
 * chosen at random — a shuffled-key number table, base-10 packed numbers,
 * base-2 bits, or a shuffled base-64 alphabet — with the string-based ones cut
 * into shuffled chunks; and several such layers nested, the outermost never
 * plain base-64. Two downloads share no bytes, so a shared "cracked" copy
 * matches nobody else's and signature deobfuscators have nothing constant.
 *
 * This is a growing, home-grown layer, hardened step by step — NOT a VM
 * obfuscator like Luraph, and it does not claim to be. A determined analyst who
 * runs the stub recovers the body; the point is to make that cost real, break
 * automated/signature tools and shared copies, and leave a watermark. For
 * VM-grade strength, obfuscate the body before pushing; this wraps the result.
 *
 * It does NOT keep the running script secret: the body is plain Lua once the
 * stub runs, and an executor can read it from memory. Nothing served can stop
 * that — the client has to run the real code.
 *
 * The keystream is a byte add with a Park–Miller generator, reversible by
 * design (the key is in the stub). Integer math only, so the stub runs the same
 * on a Roblox executor (Luau) and on desktop Lua, which the tests exercise.
 */

const A = 48271
const M = 2147483647 // 2^31 - 1; products stay under 2^53, so Lua doubles are exact
const B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

const DEFAULT_LAYERS = 2
const MAX_LAYERS = 4
const FAT_LIMIT = 400_000 // above this, skip codecs that inflate size (bits, tables)

function rand(n = 4): string {
    const head = "lIO"[crypto.randomInt(3)]
    return head + crypto.randomBytes(n).toString("hex")
}

const luaStr = (s: string) => `"${s}"`

/** Sprinkle `_` between digits (Luau allows it in a numeral), never at an edge. */
function usep(digits: string): string {
    if (digits.length < 2) return digits
    let out = digits[0]
    for (let i = 1; i < digits.length; i++) {
        if (crypto.randomInt(3) === 0) out += "_"
        out += digits[i]
    }
    return out
}

/**
 * A non-negative integer as a BARE Luau source literal in a random base — decimal,
 * `0x` hex or `0b` binary — with random underscores, leading zeros and digit case.
 * Valid anywhere a number literal is, so `0X100^g`, `%0b1_0000_0000` all parse.
 *
 * Only ever emitted where the Lua compiler reads the literal. NEVER for a value
 * the stub parses back at runtime with `tonumber` (that handles `0x` but not `0b`
 * or `_`), which is why the data codecs keep their own `numLit`.
 */
function klit(n: number): string {
    const base = crypto.randomInt(3)
    if (base === 1) {
        let h = [...n.toString(16)].map((c) => (crypto.randomInt(2) ? c.toUpperCase() : c)).join("")
        if (crypto.randomInt(2)) h = "0".repeat(crypto.randomInt(1, 3)) + h
        return (crypto.randomInt(2) ? "0x" : "0X") + usep(h)
    }
    if (base === 2 && n <= 0x3ffff) {
        let b = n.toString(2)
        if (crypto.randomInt(2)) b = "0".repeat(crypto.randomInt(1, 3)) + b
        return (crypto.randomInt(2) ? "0b" : "0B") + usep(b)
    }
    return usep(String(n))
}

/** Express `n` as a shuffled sum of 2–3 mixed-base terms, parenthesised. */
function splitNum(n: number): string {
    const parts = crypto.randomInt(2) ? 2 : 3
    const terms: number[] = []
    let rem = n
    for (let i = 0; i < parts - 1 && rem > 2; i++) {
        const t = crypto.randomInt(1, rem)
        terms.push(t)
        rem -= t
    }
    terms.push(rem)
    return "(" + shuffle(terms).map(klit).join("+") + ")"
}

function shuffle<T>(arr: T[]): T[] {
    for (let i = arr.length - 1; i > 0; i--) {
        const j = crypto.randomInt(i + 1)
        ;[arr[i], arr[j]] = [arr[j], arr[i]]
    }
    return arr
}

// ── Decoy junk: valid Lua, no side effects, result unused. Pure misdirection. ──
// No name here is a Lua global or anything the stub uses, so a decoy can never
// shadow and break the real decode.
const DECOY_NAMES = [
    "hacker", "kuy", "skid", "noob", "deobf", "dumper", "cry", "hehe",
    "boom", "trash", "fake", "ghost", "leaker", "sniff", "ez", "gg",
]
const decoy = () => DECOY_NAMES[crypto.randomInt(DECOY_NAMES.length)] + crypto.randomBytes(1).toString("hex")
const rnum = () => klit(crypto.randomInt(2, 999999))

function junkLine(): string {
    const n = decoy()
    switch (crypto.randomInt(9)) {
        case 0: return `local ${n}=(((${rnum()}+${rnum()})*${rnum()})-${rnum()})`
        case 1: return `local ${n}=setmetatable({${rnum()}},{__index=function() return ${rnum()} end})`
        case 2: return `local ${n}=getmetatable(setmetatable({},{__metatable=${rnum()}}))`
        case 3: return `local ${n}=select("#",${rnum()},${rnum()},${rnum()})`
        case 4: return `local ${n}=(function(...) return (${rnum()}) end)(${rnum()})`
        case 5: return `local ${n}=(function() local ${decoy()}=${rnum()} return (${rnum()})+${rnum()} end)()`
        // Decoy returns — only ever inside their own function literal, so they
        // are inert; a bare `return` would abort the real chunk. Fake branches
        // make it read like there is control flow to follow.
        case 6: return `local ${n}=(function() if (${rnum()})>(${rnum()}) then return (${rnum()}) else return (${rnum()}) end end)()`
        case 7: return `local ${n}=(function(${decoy()}) for ${decoy()}=1,0 do return ${rnum()} end return (${rnum()})%${rnum()} end)(${rnum()})`
        default: return `local ${n}=getmetatable(setmetatable({${rnum()}},{__index=function() return ${rnum()} end})) or {${rnum()}}`
    }
}

function junk(): string {
    const lines: string[] = []
    for (let i = crypto.randomInt(3); i > 0; i--) lines.push(junkLine())
    return lines.join("\n")
}

/** A number as decimal or `0x`-hex at random, so the data carries letters too. */
const numLit = (v: number) => (crypto.randomInt(2) ? String(v) : "0x" + v.toString(16))

const DELIMS = "~!@#-._:"
const delim = () => DELIMS[crypto.randomInt(DELIMS.length)]

/**
 * A decoy identity on `x`: peel two low bits to base 2 (÷2, %2) and rebuild them
 * to base 10 (×2). The value is unchanged — it just makes the decode read like a
 * convoluted base conversion back and forth. `b0`/`b1` are fresh names.
 */
function roundtrip(x: string): string {
    const b0 = rand(), b1 = rand()
    return `local ${b0}=${x}%${klit(2)} ${x}=(${x}-${b0})/${klit(2)} local ${b1}=${x}%${klit(2)} ${x}=(${x}-${b1})/${klit(2)} ${x}=${x}*${klit(2)}+${b1} ${x}=${x}*${klit(2)}+${b0}`
}

/** Keystream the bytes; the stub reproduces the same stream from `seed`. */
function keystream(body: Buffer, seed: number): Buffer {
    const out = Buffer.alloc(body.length)
    let state = seed
    for (let i = 0; i < body.length; i++) {
        state = (state * A) % M
        out[i] = (body[i] + (state % 256)) & 255
    }
    return out
}

type Codec = {
    /** top-level `local` lines holding the data (plus junk), ending with a var the body reads */
    decls: string
    /** Lua that declares `local <R>={...}` filled with the byte values */
    fill: (R: string) => string
}

/** Cut `text` into shuffled string chunks and reassemble them into one local. */
function chunkDecls(text: string): { decls: string; d: string } {
    const n = 3 + crypto.randomInt(4)
    const size = Math.ceil(text.length / n)
    const pieces: string[] = []
    for (let i = 0; i < text.length; i += size) pieces.push(text.slice(i, i + size))
    const perm = shuffle(pieces.map((_, i) => i))
    const parts = perm.map((p) => pieces[p])
    const seq = new Array(perm.length)
    perm.forEach((p, k) => (seq[p] = k + 1))

    const P = rand(), SEQ = rand(), TMP = rand(), d = rand(), j = rand()
    return {
        d,
        decls: `${junk()}
local ${P}={${parts.map(luaStr).join(",")}}
${junk()}
local ${SEQ}={${seq.join(",")}}
local ${TMP}={}
for ${j}=1,#${SEQ} do ${TMP}[${j}]=${P}[${SEQ}[${j}]] end
local ${d}=table.concat(${TMP})`,
    }
}

/** base-64 through a per-request shuffled alphabet (not standard base64). */
function codecB64(enc: Buffer): Codec {
    const alphabet = shuffle(B64.split("")).join("")
    const map: Record<string, string> = {}
    for (let v = 0; v < 64; v++) map[B64[v]] = alphabet[v]
    const text = [...enc.toString("base64")].map((ch) => map[ch] ?? ch).join("")
    const { decls, d } = chunkDecls(text)
    const b = rand(), idx = rand(), j = rand(), k = rand(), acc = rand(), ch = rand()
    return {
        decls: `${decls}\nlocal ${b}="${alphabet}"`,
        fill: (R) => `local ${R}={}
local ${idx}={}
for ${j}=1,#${b} do ${idx}[string.sub(${b},${j},${j})]=${j}-1 end
local ${k}=0
local ${acc}=0
for ${j}=1,#${d} do
local ${ch}=${idx}[string.sub(${d},${j},${j})]
if ${ch} then
${acc}=${acc}*${klit(64)}+${ch}
${k}=${k}+${klit(6)}
if ${k}>=${klit(8)} then
${k}=${k}-${klit(8)}
${R}[#${R}+1]=math.floor(${acc}/(${klit(2)}^${k}))%${klit(256)}
${acc}=${acc}%(${klit(2)}^${k})
end
end
end`,
    }
}

/** base-10/16 packed numbers mixed with special-char delimiters, extracted by division. */
function codecDec(enc: Buffer): Codec {
    const packs: number[] = []
    for (let i = 0; i < enc.length; i += 3) packs.push(enc[i] + (enc[i + 1] || 0) * 256 + (enc[i + 2] || 0) * 65536)
    const toks = [String(enc.length), ...packs.map(numLit)]
    const text = toks.reduce((acc, t, i) => acc + (i ? delim() : "") + t, "")
    const { decls, d } = chunkDecls(text)
    const N = rand(), first = rand(), tok = rand(), x = rand(), g = rand(), cnt = rand()
    return {
        decls,
        fill: (R) => `local ${R}={}
local ${N}=0
local ${first}=true
local ${cnt}=0
for ${tok} in string.gmatch(${d},"%w+") do
local ${x}=tonumber(${tok})
if ${first} then ${N}=${x} ${first}=false else
${roundtrip(x)}
for ${g}=${klit(0)},${klit(2)} do if ${cnt}<${N} then ${R}[#${R}+1]=math.floor(${x}/(${klit(256)}^${g}))%${klit(256)} ${cnt}=${cnt}+1 end end
end
end`,
    }
}

/** base-2: every byte as eight bits, rebuilt by doubling. */
function codecBin(enc: Buffer): Codec {
    let bits = ""
    for (const byte of enc) bits += byte.toString(2).padStart(8, "0")
    const { decls, d } = chunkDecls(bits)
    const i = rand(), v = rand(), bb = rand()
    return {
        decls,
        fill: (R) => `local ${R}={}
for ${i}=1,#${d},${klit(8)} do
local ${v}=0
for ${bb}=${klit(0)},${klit(7)} do ${v}=${v}*${klit(2)}+(string.byte(${d},${i}+${bb})-${klit(48)}) end
${R}[#${R}+1]=${v}
end`,
    }
}

/** Numbers in a table with explicit, shuffled keys ([0] holds the byte count). */
function codecTbl(enc: Buffer): Codec {
    const packs: number[] = []
    for (let i = 0; i < enc.length; i += 3) packs.push(enc[i] + (enc[i + 1] || 0) * 256 + (enc[i + 2] || 0) * 65536)
    const entries = shuffle([`[0]=${klit(enc.length)}`, ...packs.map((v, k) => `[${k + 1}]=${klit(v)}`)])
    const T = rand(), idx = rand(), x = rand(), g = rand(), cnt = rand(), N = rand()
    return {
        decls: `${junk()}\nlocal ${T}={${entries.join(",")}}`,
        fill: (R) => `local ${R}={}
local ${N}=${T}[0]
local ${cnt}=0
for ${idx}=1,#${T} do
local ${x}=${T}[${idx}]
${roundtrip(x)}
for ${g}=${klit(0)},${klit(2)} do if ${cnt}<${N} then ${R}[#${R}+1]=math.floor(${x}/(${klit(256)}^${g}))%${klit(256)} ${cnt}=${cnt}+1 end end
end`,
    }
}

function makeCodec(name: string, enc: Buffer): Codec {
    return name === "dec" ? codecDec(enc) : name === "bin" ? codecBin(enc)
        : name === "tbl" ? codecTbl(enc) : codecB64(enc)
}

/** Pick a codec. The outermost layer is never plain base-64, so the top of the
 *  served file does not read like one big base64 blob. */
function pickCodec(enc: Buffer, outer: boolean): Codec {
    const forced = process.env.SCRIPT_WRAP_SCHEME // force one for testing
    if (forced) return makeCodec(forced, enc)
    const big = enc.length > FAT_LIMIT // bits and tables inflate size; keep them to small layers
    const pool = outer
        ? (big ? ["dec"] : ["dec", "tbl"])
        : (big ? ["b64", "dec"] : ["b64", "dec", "bin", "tbl"])
    return makeCodec(pool[crypto.randomInt(pool.length)], enc)
}

/** Pick `n` distinct small integers for opcode numbers / register & constant slots. */
function distinctInts(n: number, max = 250): number[] {
    const seen = new Set<number>()
    while (seen.size < n) seen.add(crypto.randomInt(2, max))
    return [...seen]
}

/**
 * The decode as a tiny register VM instead of an inline loop — the concept from
 * a bytecode-VM obfuscator applied to Luau without recompiling the payload.
 *
 * A flat program `P` of opcodes and operands is walked by a dispatch table `H`
 * of handler closures keyed by randomised opcode numbers; the seed, multiplier
 * and modulus live in constant and register slots, not as literals in the loop.
 * A reader has to recover the opcode numbering, the slot map and the program
 * order before the arithmetic even reads as a keystream. The heavy pass stays
 * one native Lua loop inside the DECODE handler, so there is no per-byte
 * dispatch cost and no size blow-up. Decoy opcodes/handlers are never reached.
 */
function vmTail(codec: Codec, seedExpr: string, R: string, run: string, ch: string): string {
    const [OP_LK, OP_DE, OP_HT, OP_DZ] = distinctInts(4) // load-const, decode, halt, decoy
    const [RG_ST, RG_A, RG_M, RG_OUT] = distinctInts(4)  // register slots
    const [KC_S, KC_A, KC_M, KC_Z] = distinctInts(4)     // constant slots
    const REG = rand(), K = rand(), H = rand(), P = rand(), pc = rand()
    const st = rand(), o = rand(), i = rand()

    // Program: load seed/A/M into registers, decode, halt. One decoy load up top.
    const prog = [
        OP_LK, RG_ST, KC_S,
        OP_LK, RG_A, KC_A,
        OP_LK, RG_M, KC_M,
        OP_DE,
        OP_HT,
    ].map((n) => klit(n)).join(",")

    // Handlers emitted in shuffled order, with a decoy that is never in P.
    const handlers = shuffle([
        `${H}[${klit(OP_LK)}]=function(${pc}) ${REG}[${P}[${pc}+1]]=${K}[${P}[${pc}+2]] return ${pc}+${klit(3)} end`,
        `${H}[${klit(OP_DE)}]=function(${pc}) local ${st}=${REG}[${klit(RG_ST)}] local ${o}={} for ${i}=1,#${R} do ${st}=(${st}*${REG}[${klit(RG_A)}])%${REG}[${klit(RG_M)}] ${o}[${i}]=${ch}((${R}[${i}]-(${st}%${klit(256)}))%${klit(256)}) end ${REG}[${klit(RG_OUT)}]=table.concat(${o}) return ${pc}+${klit(1)} end`,
        `${H}[${klit(OP_HT)}]=function() end`,
        `${H}[${klit(OP_DZ)}]=function(${pc}) ${REG}[${klit(KC_Z)}]=(${rnum()}) return ${pc}+${klit(1)} end`,
    ]).join("\n")

    return `${junk()}
${codec.decls}
${junk()}
${codec.fill(R)}
${junk()}
local ${REG}={}
local ${K}={[${klit(KC_S)}]=${seedExpr},[${klit(KC_A)}]=${splitNum(A)},[${klit(KC_M)}]=${splitNum(M)},[${klit(KC_Z)}]=${rnum()}}
local ${P}={${prog}}
local ${H}={}
${handlers}
${junk()}
local ${pc}=${klit(1)}
while ${pc} do ${pc}=${H}[${P}[${pc}]](${pc}) end
local ${run}=${REG}[${klit(RG_OUT)}]`
}

/** One wrapping layer around an arbitrary Lua chunk. */
function wrapOnce(chunk: string, outer: boolean): string {
    const seed = crypto.randomInt(1, M) // Park–Miller needs 1..M-1
    const codec = pickCodec(keystream(Buffer.from(chunk, "utf8"), seed), outer)

    const q = crypto.randomInt(1, M)
    const p = seed + q // the seed is written as p - q, not as a literal

    const ch = rand(), run = rand()

    // The outer layer (the top of the served file) decodes through the register
    // VM so a reader meets a dispatch table first; inner layers keep the compact
    // inline loop, which is smaller and nests without VM-in-VM overhead.
    if (outer) {
        return compact(`local ${ch}=string.char
${junk()}
${vmTail(codec, `${p}-${q}`, rand(), run, ch)}
${junk()}
local _f=(loadstring or load)(${run}) return _f and _f(...)`)
    }

    const s = rand(), An = rand(), Mn = rand()
    const R = rand(), st = rand(), o = rand(), i = rand(), c = rand()

    // Every layer is compacted, so even a decoded inner layer is still one dense line.
    return compact(`${junk()}
${codec.decls}
local ${s}=${p}-${q}
${junk()}
local ${An}=${splitNum(A)}
local ${Mn}=${splitNum(M)}
local ${ch}=string.char
${junk()}
local ${run}=(function()
${junk()}
${codec.fill(R)}
${junk()}
local ${st}=${s}
local ${o}={}
for ${i}=1,#${R} do
${st}=(${st}*${An})%${Mn}
local ${c}=(${R}[${i}]-(${st}%${klit(256)}))%${klit(256)}
${o}[${i}]=${ch}(${c})
end
${junk()}
return table.concat(${o})
end)()
${junk()}
local _f=(loadstring or load)(${run}) return _f and _f(...)`)
}

/**
 * Collapse the whole stub onto a single line. Every emitted line is a complete
 * statement, so `;` between them is always valid (empty statements are legal in
 * Luau and Lua 5.2+), and no line is a comment, so nothing is swallowed.
 */
function compact(src: string): string {
    // Whole stub on one line. In Luau `;` is only a statement *terminator*, not a
    // standalone empty statement, so it must never follow a block opener. Lines
    // that open a block (end in `do`/`then`/`else`/`(function()`) are joined to
    // the next with a space; everything else with `;`. Then every space Lua does
    // not strictly need (not between two word characters) is removed.
    const lines = src.split("\n").map((l) => l.trim()).filter((l) => l !== "")
    const opensBlock = (line: string) => /(?:\bdo|\bthen|\belse|\(function\(\))$/.test(line)
    let out = lines[0] ?? ""
    for (let i = 1; i < lines.length; i++) out += (opensBlock(lines[i - 1]) ? " " : ";") + lines[i]
    return out.replace(/(?<=\w) (?=\w)/g, "\x00").replace(/ /g, "").replace(/\x00/g, " ")
}

/**
 * `mark` is an optional watermark line put inside the payload before wrapping,
 * so a dumped source still carries it. `layers` nests the wrap that many times
 * (clamped 1..4); each layer is a full decode pass at runtime, so keep it low.
 */
export function wrapScript(source: string, mark?: string, layers = DEFAULT_LAYERS): string {
    const depth = Math.max(1, Math.min(MAX_LAYERS, layers))
    let chunk = mark ? `--${mark}\n${source}` : source
    for (let n = 0; n < depth; n++) chunk = wrapOnce(chunk, n === depth - 1)
    return chunk + "\n" // each layer is already compacted
}
