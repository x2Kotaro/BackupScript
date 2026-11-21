import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync, writeFileSync, mkdtempSync, existsSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { execFileSync } from "node:child_process"
import { registerHooks } from "node:module"
const root = new URL("../", import.meta.url)
registerHooks({
    resolve(specifier, context, next) {
        if (specifier.startsWith("@/")) {
            const base = new URL(specifier.slice(2), root)
            return next(
                (existsSync(base) ? base : new URL(base.href + ".ts")).href,
                context,
            )
        }
        return next(specifier, context)
    },
})
const { extractScriptUi, attachScriptUi, readScriptUi } =
    await import("../lib/script-ui.ts")
const { decoySource, scriptDecoy } = await import("../lib/script-decoy.ts")
const { obfuscateLua, embedStoredContent, pushedSourceSha } =
    await import("../lib/script-obf.ts")
const seeds = JSON.parse(
    readFileSync(new URL("../lib/script-ui-seeds.json", import.meta.url)),
)
const runtime = readFileSync(
    new URL("./fixtures/script-ui-runtime.luau", import.meta.url),
    "utf8",
)
const directory = mkdtempSync(join(tmpdir(), "vk-decoy-"))
function run(source, tail = "") {
    const file = join(directory, Math.random() + ".luau")
    writeFileSync(
        file,
        runtime +
            "\nlocal run=(function()\n" +
            source +
            "\nend)\nrun()\nfor _,callback in ipairs(callbacks) do callback(true);callback(false) end\n" +
            tail +
            "\nprint('ok')",
    )
    return execFileSync("luau", [file], {
        encoding: "utf8",
        timeout: 30000,
    }).trim()
}

test("UI extraction drops every callback, arbitrary expression, remote, and webhook", () => {
    const source = `
local Secret='do-not-leak'
local Window=Library:Window({Name='Valkyrie'})
local Page=Window:Page({Name='Auto Farm'})
local Section=Page:Section({Name='Farm',Side=2})
Section:Toggle({Name='Auto Farm',Default=Danger(),Callback=function() game:GetService('ReplicatedStorage').Remote:FireServer(Secret) end})
Section:Dropdown({Name='Mode',Items={'Story','Raid'},Callback=SendWebhook})
`
    const ui = extractScriptUi(source, "Example")
    const json = JSON.stringify(ui)
    for (const forbidden of [
        "Secret",
        "do-not-leak",
        "Danger",
        "Callback",
        "FireServer",
        "ReplicatedStorage",
        "SendWebhook",
    ])
        assert.ok(!json.includes(forbidden), forbidden)
    assert.deepEqual(ui.root.children[0].children[0].children[1].props.Items, [
        "Story",
        "Raid",
    ])
    assert.equal(run(decoySource(ui)), "ok")
})

test("UI text is data and cannot inject executable Lua", () => {
    const ui = extractScriptUi(
        `local Window=Library:Window({Name='hello'}) local P=Window:Page({Name='x'})`,
        "Test",
    )
    ui.root.props.Name = '\"); error("injected") -- ไทย\n'
    assert.equal(run(decoySource(ui)), "ok")
})

test("UI metadata preserves vksrc, round-trips, and is replaced rather than stacked", () => {
    const ui = seeds["anime-zero"]
    const original = "--[[vksrc:" + ui.sourceSha + "]]\nreturn 42"
    const attached = attachScriptUi(original, ui)
    assert.equal(pushedSourceSha(attached), ui.sourceSha)
    assert.deepEqual(readScriptUi(attached), ui)
    assert.equal(attachScriptUi(attached, ui), attached)
    assert.equal(attached.replace(/^--\[\[vkui:[^\n]+\]\]\n/m, ""), original)
})

test("native UI rejects gameplay calls even when placed in a selected panel constructor", () => {
    const source = `local function BuildPanel() game:GetService('ReplicatedStorage'):FireServer() end`
    assert.throws(() => extractScriptUi(source, "Test"), /Non-UI/)
})

for (const [slug, ui] of Object.entries(seeds)) {
    if (ui.library === "loader") continue
    test(
        "plain and VM UI create controls with inert callbacks: " + slug,
        async () => {
            const source = decoySource(ui)
            for (const forbidden of [
                "FireServer",
                "InvokeServer",
                "api/whitelist",
                "api/kaitan",
                "request(",
                "http_request",
                "setclipboard",
                "readfile",
                "writefile",
            ])
                assert.ok(!source.includes(forbidden), slug + ": " + forbidden)
            const tail =
                ui.library === "native"
                    ? "assert(table.find(calls,'ScreenGui'))"
                    : "assert(#callbacks>0,'no controls built')"
            assert.equal(run(source, tail), "ok")
            assert.equal(run(await obfuscateLua(source), tail), "ok")
        },
    )
}

test("loader routes can only request explicit UI responses", () => {
    const source = decoySource(seeds.loading)
    assert.match(source, /\?ui=1/)
    assert.ok(!source.includes("ticket"))
    const file = join(directory, "loader.luau")
    writeFileSync(
        file,
        `local called=false\ngame={PlaceId=114574503491412,HttpGet=function(_,url) assert(url=='https://www.valkyriehub.net/api/raw/anime-zero?ui=1');called=true;return 'empty' end}\nloadstring=function()return function()return 'ui' end end\nlocal result=(function()\n${source}\nend)()\nassert(called and result=='ui')\nprint('ok')`,
    )
    assert.equal(
        execFileSync("luau", [file], { encoding: "utf8" }).trim(),
        "ok",
    )
})

test("current paid source gets metadata without replacing the running embedded body", async () => {
    const source = `local Window=Library:Window({Name='Test'}) local P=Window:Page({Name='Main'})`
    const crypto = await import("node:crypto")
    const digest = crypto.createHash("sha256").update(source).digest("hex")
    const current = "--[[vksrc:" + digest + "]]\nreturn 42"
    const b64 = (s) => Buffer.from(s).toString("base64")
    const result = await embedStoredContent(
        "anime-zero",
        b64(source),
        b64(current),
    )
    assert.equal(result.embedded, true)
    assert.equal(result.changed, true)
    const updated = Buffer.from(result.content, "base64").toString("utf8")
    assert.equal(updated.replace(/^--\[\[vkui:[^\n]+\]\]\n/m, ""), current)
    assert.ok(readScriptUi(updated))
    assert.equal(
        (await embedStoredContent("anime-zero", b64(source), result.content))
            .changed,
        false,
    )
})

test("a mismatched seed fails closed and never returns the stored implementation", async () => {
    await assert.rejects(
        scriptDecoy(
            "anime-zero",
            "--[[vksrc:" + "a".repeat(64) + ']]\nreturn "secret body"',
        ),
        /No UI snapshot/,
    )
})

test("matching seed serves only UI, is cached, and ignores stored gameplay bytes", async () => {
    const stored =
        "--[[vksrc:" +
        seeds["anime-zero"].sourceSha +
        ']]\nreturn "REAL_PRIVATE_IMPLEMENTATION"'
    const result = await scriptDecoy("anime-zero", stored)
    assert.ok(!result.includes("REAL_PRIVATE_IMPLEMENTATION"))
    assert.equal(await scriptDecoy("anime-zero", stored), result)
    assert.equal(run(result, "assert(#callbacks > 0)"), "ok")
})

test("library with no window receives an inert table rather than real module code", async () => {
    const result = await scriptDecoy(
        "ui-lib",
        "local privateImplementation = 42 return {}",
    )
    assert.ok(!result.includes("privateImplementation"))
    const file = join(directory, "library.luau")
    writeFileSync(
        file,
        `local result=(function()\n${result}\nend)()\nassert(type(result)=='table' and next(result)==nil)\nprint('ok')`,
    )
    assert.equal(
        execFileSync("luau", [file], { encoding: "utf8" }).trim(),
        "ok",
    )
})

test("loader Kaitan mode resolves to the Kaitan UI with ui=1", () => {
    const source = decoySource(seeds.loading)
    const file = join(directory, "loader-kaitan.luau")
    writeFileSync(
        file,
        `local called=false\ngetgenv=function()return {Mode='Kaitan'}end\ngame={PlaceId=114574503491412,HttpGet=function(_,url) assert(url=='https://www.valkyriehub.net/api/raw/anime-zero-kaitan?ui=1');called=true;return 'empty' end}\nloadstring=function()return function()return 'ui' end end\nlocal result=(function()\n${source}\nend)()\nassert(called and result=='ui')\nprint('ok')`,
    )
    assert.equal(
        execFileSync("luau", [file], { encoding: "utf8" }).trim(),
        "ok",
    )
})

test("Lua positional table fields keep 1-based indexes in UI declarations", () => {
    const source = `local Window=Library:Window({Name='Test'}) local P=Window:Page({Name='Main'}) local S=P:Section({Name='Bounds'})
for _,Each in ipairs({{'BossHP','Boss HP Below %',1,100,'%'},{'Enemies','Enemies In Range',1,20,''}}) do
 S:Slider({Name=Each[2],Min=Each[3],Max=Each[4],Suffix=Each[5]})
end`
    const ui = extractScriptUi(source, "Test")
    const items = ui.root.children[0].children[0].children
    assert.deepEqual(items[0].props, {
        Name: "Boss HP Below %",
        Min: 1,
        Max: 100,
        Suffix: "%",
    })
    assert.deepEqual(items[1].props, {
        Name: "Enemies In Range",
        Min: 1,
        Max: 20,
        Suffix: "",
    })
    assert.equal(run(decoySource(ui)), "ok")
})

test("reviewed pre-snapshot game releases get only their same-game UI", async () => {
    const versions = JSON.parse(
        readFileSync(new URL("../lib/script-ui-compat.json", import.meta.url)),
    )
    for (const [slug, hashes] of Object.entries(versions)) {
        const result = await scriptDecoy(
            slug,
            "--[[vksrc:" + hashes[0] + ']]\nreturn "PRIVATE_GAME_BODY"',
        )
        assert.ok(!result.includes("PRIVATE_GAME_BODY"))
        assert.equal(run(result, "assert(#callbacks>0)"), "ok")
    }
    await assert.rejects(
        scriptDecoy(
            "aa",
            "--[[vksrc:" +
                versions["anime-zero"][0] +
                ']]\nreturn "PRIVATE_GAME_BODY"',
        ),
        /No UI snapshot/,
    )
})

test("malformed slider bounds in an old UI snapshot cannot crash the renderer", () => {
    const ui = extractScriptUi(
        `local Window=Library:Window({Name='Test'}) local P=Window:Page({Name='Main'}) local S=P:Section({Name='S'}) S:Slider({Name='Old',Min=100,Max='%'})`,
        "Test",
    )
    assert.equal(run(decoySource(ui)), "ok")
})

test("Wind UI resolves the original English (US) dictionary", () => {
    const ui = extractScriptUi(
        `WindUI:Localization({Translations={['English (US)']={GroupMain='General',Farm='Auto Farm'}}}) local Window=WindUI:CreateWindow({Title='Valkyrie'}) local P=Window:Tab({Title='tr:Farm'}) P:Section({Title='tr:GroupMain'})`,
        "Test",
    )
    assert.equal(ui.root.children[0].props.Title, "Auto Farm")
    assert.equal(ui.root.children[0].children[0].props.Title, "General")
})
