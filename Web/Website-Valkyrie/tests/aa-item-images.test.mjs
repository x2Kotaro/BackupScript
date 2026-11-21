import { test } from "node:test"
import assert from "node:assert/strict"
import { registerHooks } from "node:module"
import { pathToFileURL } from "node:url"
import path from "node:path"
import { aaItemImage } from "../lib/aa-item-images.ts"

const root = path.resolve(import.meta.dirname, "..")
registerHooks({
    resolve(specifier, context, next) {
        if (specifier.startsWith("@/")) return next(pathToFileURL(path.join(root, specifier.slice(2) + ".ts")).href, context)
        return next(specifier, context)
    },
})
const { cleanGenericState } = await import("../lib/kaitan.ts")

test("AA items survive report normalization with their count, group, and identity", () => {
    const item = { id: "summer_charm_2", name: "Summer Charm", count: 3, category: "Charms", rarity: "Mythic" }
    const state = cleanGenericState({ Adventures: { items: [item] } })
    assert.deepEqual(state.Adventures.items[0], { ...item, image: undefined })
    assert.equal(aaItemImage(item.name, item.id), "/games/anime-adventures/item-summer_charm_2.webp")
    assert.notEqual(aaItemImage(item.name, item.id), aaItemImage(item.name, "summer_charm_1"))
})

test("AA items keep legacy name lookup and reject unknown keys or unsafe remote images", () => {
    assert.equal(aaItemImage("Fairy Petals"), "/games/anime-adventures/item-7ds_flower.webp")
    assert.equal(aaItemImage("missing", "../../other"), "")
    assert.equal(aaItemImage("__proto__", "constructor"), "")
    const state = cleanGenericState({ Adventures: { items: [{ name: "x", count: -2, image: "javascript:alert(1)" }] } })
    assert.equal(state.Adventures.items[0].count, 0)
    assert.equal(state.Adventures.items[0].image, undefined)
    assert.deepEqual(cleanGenericState({ Adventures: {} }).Adventures.items, [])
})

test("AA item normalization retains the entire current inventory catalog", () => {
    const items = Array.from({ length: 554 }, (_, index) => ({ id: `item-${index}`, name: "Item", count: 1 }))
    assert.equal(cleanGenericState({ Adventures: { items } }).Adventures.items.length, 554)
})

test("unavailable skin previews use the explicit skin icon instead of another skin", () => {
    assert.equal(aaItemImage("Petal (Academy)", "nezuko_school_skin"), "/games/anime-adventures/item-skin-unavailable.svg")
    assert.equal(aaItemImage("Joyo (Santa)"), "/games/anime-adventures/item-skin-unavailable.svg")
})
