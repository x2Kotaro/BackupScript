import { test } from "node:test"
import assert from "node:assert/strict"
import { registerHooks } from "node:module"
import { pathToFileURL } from "node:url"
import path from "node:path"
import { aaUnitImage } from "../lib/aa-unit-images.ts"

const root = path.resolve(import.meta.dirname, "..")
registerHooks({
    resolve(specifier, context, next) {
        if (specifier.startsWith("@/")) return next(pathToFileURL(path.join(root, specifier.slice(2) + ".ts")).href, context)
        return next(specifier, context)
    },
})
const { cleanGenericState } = await import("../lib/kaitan.ts")

test("unit art: same-name units retain separate portraits after report normalization", () => {
    const units = [{ id: "hoshino", name: "Idol" }, { id: "hoshino_2", name: "Idol" }]
    const state = cleanGenericState({ Adventures: { units, inventory: units, team: units } })
    for (const section of ["units", "inventory", "team"]) {
        const rows = state.Adventures[section]
        assert.deepEqual(rows.map(unit => unit.id), ["hoshino", "hoshino_2"])
        assert.notEqual(aaUnitImage(rows[0].name, rows[0].id), aaUnitImage(rows[1].name, rows[1].id))
    }
})

test("unit art: legacy reports and punctuation-only unit names resolve", () => {
    assert.equal(aaUnitImage("Idol"), "/games/anime-adventures/unit-idol.webp")
    assert.equal(aaUnitImage("Faker (Hero's Soul)"), "/games/anime-adventures/unit-faker-hero-s-soul.webp")
    assert.equal(aaUnitImage("???"), "/games/anime-adventures/unit-unknown.webp")
    assert.equal(aaUnitImage(""), "")
    assert.equal(aaUnitImage("Idol", "../../other"), "/games/anime-adventures/unit-idol.webp")
})
