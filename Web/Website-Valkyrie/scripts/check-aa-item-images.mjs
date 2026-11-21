import { readFile } from "node:fs/promises"
import path from "node:path"
import { fileURLToPath } from "node:url"
import sharp from "sharp"
import { aaItemImage } from "../lib/aa-item-images.ts"

const site = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..")
const manifest = JSON.parse(await readFile(path.join(site, "scripts/aa-item-images.json"), "utf8"))
const failures = []
let checked = 0
for (const item of manifest) {
    if (item.kind !== "inventory") continue
    const url = aaItemImage(item.name, item.id)
    if (!url) { failures.push(`${item.id}: no image lookup`); continue }
    try {
        const image = sharp(path.join(site, "public", url))
        const metadata = await image.metadata()
        const stats = await image.stats()
        if (path.basename(url) !== item.file) failures.push(`${item.id}: lookup does not match manifest`)
        if (metadata.format !== (item.fallback ? "svg" : "webp") || metadata.width < 64 || metadata.height < 64 || stats.isOpaque === false && stats.channels.at(-1).max === 0) failures.push(`${item.id}: invalid or empty image`)
        if (!item.source) failures.push(`${item.id}: source is missing`)
        checked++
    } catch (error) {
        failures.push(`${item.id}: ${error.message}`)
    }
}
console.log(`${manifest.filter(item => item.kind === "inventory").length} inventory item IDs; ${checked} readable images; ${manifest.filter(item => item.fallback).length} explicit skin fallbacks; ${failures.length} failures`)
if (failures.length) { console.error(failures.join("\n")); process.exitCode = 1 }
