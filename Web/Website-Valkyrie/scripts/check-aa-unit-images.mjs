import { readFile } from "node:fs/promises"
import path from "node:path"
import { fileURLToPath } from "node:url"
import sharp from "sharp"
import { aaUnitImage } from "../lib/aa-unit-images.ts"

const site = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..")
const manifest = JSON.parse(await readFile(path.join(site, "scripts/aa-unit-images.json"), "utf8"))
const failures = []
const files = new Set()

for (const unit of manifest) {
    if (!unit.file && unit.kind === "summon") continue
    const expected = path.basename(aaUnitImage(unit.name))
    if (unit.file !== expected) failures.push(`${unit.id}: filename does not match gameSlug()`)
    try {
        const image = sharp(path.join(site, "public/games/anime-adventures", expected))
        const metadata = await image.metadata()
        const stats = await image.stats()
        if (metadata.format !== "webp" || metadata.width < 64 || metadata.height < 64 || stats.isOpaque === false && stats.channels.at(-1).max === 0) {
            failures.push(`${unit.id}: invalid or empty portrait`)
        }
        if (unit.idFile) {
            if (path.basename(aaUnitImage(unit.name, unit.id)) !== unit.idFile) failures.push(`${unit.id}: ID lookup does not match manifest`)
            const variant = await sharp(path.join(site, "public/games/anime-adventures", unit.idFile)).metadata()
            if (variant.format !== "webp" || variant.width < 64 || variant.height < 64) failures.push(`${unit.id}: invalid ID portrait`)
            files.add(unit.idFile)
        }
        if (!unit.source) failures.push(`${unit.id}: source is missing`)
        files.add(expected)
    } catch (error) {
        failures.push(`${unit.id} (${unit.name}): ${error.message}`)
    }
}

console.log(`${manifest.filter(unit => unit.kind === "inventory").length} inventory unit IDs; ${files.size} readable portraits; ${failures.length} failures`)
if (failures.length) {
    console.error(failures.join("\n"))
    process.exitCode = 1
}
