import { test } from "node:test"
import assert from "node:assert/strict"
import { registerHooks } from "node:module"
const moduleUrl = new URL("../app/api/raw/[slug]/route.ts", import.meta.url)
    .href
const stubs = {
    "@/lib/prisma": `export const prisma={script:{findUnique:async()=>globalThis.fixture.script}}`,
    "next/server": `export class NextResponse extends Response {}`,
    "next-auth/next": `export async function getServerSession(){return globalThis.fixture.session}`,
    "@/lib/auth": `export const authOptions={}`,
    "@/lib/permissions": `export function hasPermission(s,p){return s?.user?.scripts===true}`,
    "@/lib/script-access": `export function scriptAccess(slug){return slug==='loading'?{kind:'open'}:{kind:'licensed',map:'Example'}}`,
    "@/lib/script-ticket": `export const ticketsEnforced=()=>true;export const verifyTicket=(t)=>t==='valid';export const issueLaunch=()=>null;`,
    "@/lib/script-guard": `export const launchGuard=()=>'';`,
    "@/lib/script-seal": `export const sealBody=(s)=>s;`,
    "@/lib/script-obf": `export const obfLaunchGuard=()=>'';export const obfOpenSlugs=()=>new Set();export const obfSealBody=(s)=>s;export const obfStubEnabled=()=>false;export const obfuscateOpen=(slug,s)=>s;`,
    "@/lib/script-decoy": `export async function scriptDecoy(){return 'INERT_UI_OBF'}`,
}
registerHooks({
    resolve(specifier, context, next) {
        if (stubs[specifier])
            return {
                url:
                    "data:text/javascript," +
                    encodeURIComponent(stubs[specifier]),
                shortCircuit: true,
            }
        return next(specifier, context)
    },
})
const { GET } = await import(moduleUrl)
function reset() {
    globalThis.fixture = {
        script: {
            content: Buffer.from("REAL_IMPLEMENTATION").toString("base64"),
            isActive: true,
            isPublic: true,
        },
        session: null,
    }
}
async function get(slug = "anime-zero", query = "", ua = "Mozilla/5.0") {
    return GET(
        new Request("https://example.test/api/raw/" + slug + query, {
            headers: { "user-agent": ua },
        }),
        { params: Promise.resolve({ slug }) },
    )
}
test("unauthorized browser and invalid executor ticket get only inert text, never shared cache", async () => {
    for (const ua of ["Mozilla/5.0", "Roblox/WinInet"]) {
        reset()
        const response = await get("anime-zero", "?ticket=invalid", ua)
        assert.equal(response.status, 200)
        assert.equal(await response.text(), "INERT_UI_OBF")
        assert.equal(
            response.headers.get("Content-Type"),
            "text/plain; charset=utf-8",
        )
        assert.equal(response.headers.get("Cache-Control"), "private, no-store")
    }
})
test("valid ticket retains original implementation response", async () => {
    reset()
    const response = await get("anime-zero", "?ticket=valid", "Roblox")
    assert.equal(await response.text(), "REAL_IMPLEMENTATION")
    assert.equal(response.headers.get("Cache-Control"), "private, no-store")
})
test("verified admin preview retains original implementation", async () => {
    reset()
    fixture.session = { user: { scripts: true, requires2FA: false } }
    assert.equal(await (await get()).text(), "REAL_IMPLEMENTATION")
})
test("unfinished admin 2FA gets only decoy", async () => {
    reset()
    fixture.session = { user: { scripts: true, requires2FA: true } }
    assert.equal(await (await get()).text(), "INERT_UI_OBF")
})
test("explicit UI request never escalates to real body, for valid ticket, admin, or public executor", async () => {
    reset()
    assert.equal(
        await (await get("anime-zero", "?ui=1&ticket=valid", "Roblox")).text(),
        "INERT_UI_OBF",
    )
    reset()
    fixture.session = { user: { scripts: true } }
    assert.equal(
        await (await get("anime-zero", "?ui=1")).text(),
        "INERT_UI_OBF",
    )
    reset()
    assert.equal(
        await (await get("loading", "?ui=1", "Roblox")).text(),
        "INERT_UI_OBF",
    )
})
test("inactive and private bodies never leak to a valid license request", async () => {
    for (const key of ["isActive", "isPublic"]) {
        reset()
        fixture.script[key] = false
        assert.equal(
            await (await get("anime-zero", "?ticket=valid", "Roblox")).text(),
            "INERT_UI_OBF",
        )
    }
})
test("missing script stays 404", async () => {
    reset()
    fixture.script = null
    assert.equal((await get()).status, 404)
})
