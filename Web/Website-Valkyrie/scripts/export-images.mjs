/**
 * One-off migration: base64 data URLs in the database -> files in public/images/db.
 *
 * Three steps, in this order, so no row ever points at a file the server lacks:
 *
 *   node scripts/export-images.mjs                 # 1. write the files (database untouched)
 *   git add public/images/db scripts/image-manifest.json && commit, push, deploy
 *                                                  # 2. the files are now on the server
 *   node scripts/export-images.mjs --apply [site]  # 3. point the rows at the files
 *
 * Step 1 shrinks big images with macOS `sips` (longest side 1600px; an opaque
 * PNG over 400 KB becomes a JPEG) and records every row in image-manifest.json
 * together with a hash of the value it replaces. Step 3 refuses a row unless
 * its file answers 200 on the live site and the row still holds that same
 * value, so an image edited in the admin between the steps is left alone.
 *
 * Columns handled:
 *   Product.image                     single data URL
 *   ProductCategory.image             single data URL
 *   Transaction.purchasedReviewImages JSON array of data URLs
 */

import { PrismaClient } from "@prisma/client"
import { execFileSync } from "child_process"
import { createHash } from "crypto"
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from "fs"
import { tmpdir } from "os"
import path from "path"

// .env is not loaded automatically outside Next.
for (const line of readFileSync(".env", "utf-8").split(/\r?\n/)) {
    const match = /^\s*([A-Z0-9_]+)\s*=\s*(.*)\s*$/.exec(line)
    if (match && !process.env[match[1]]) {
        process.env[match[1]] = match[2].replace(/^["']|["']$/g, "")
    }
}

const APPLY = process.argv.includes("--apply")
const SITE = (process.argv.slice(2).find((a) => a.startsWith("http")) || "https://www.valkyriehub.net").replace(/\/$/, "")
const OUT_DIR = path.join("public", "images", "db")
const MANIFEST = path.join("scripts", "image-manifest.json")
const MAX_SIDE = 1600
const JPEG_OVER_BYTES = 400 * 1024

const EXT_BY_TYPE = {
    "image/jpeg": "jpg",
    "image/jpg": "jpg",
    "image/png": "png",
    "image/gif": "gif",
    "image/webp": "webp",
    "image/svg+xml": "svg",
}

const prisma = new PrismaClient()
const isDataUrl = (value) => typeof value === "string" && value.startsWith("data:")
const sha = (value) => createHash("sha256").update(value).digest("hex")
const kb = (bytes) => `${(bytes / 1024).toFixed(0)} KB`

/** Shrink with sips when it is a format sips rewrites safely; otherwise keep the bytes. */
function shrink(buffer, ext) {
    if (!["jpg", "png"].includes(ext) || process.platform !== "darwin") return { buffer, ext }

    const dir = mkdtempSync(path.join(tmpdir(), "img-"))
    try {
        const src = path.join(dir, `in.${ext}`)
        writeFileSync(src, buffer)
        const sips = (...args) => execFileSync("sips", args, { stdio: ["ignore", "pipe", "ignore"] }).toString()

        const opaque = ext === "png" && /hasAlpha: no/.test(sips("-g", "hasAlpha", src))
        const toJpeg = ext === "jpg" || (opaque && buffer.length > JPEG_OVER_BYTES)
        const outExt = toJpeg ? "jpg" : "png"
        const out = path.join(dir, `out.${outExt}`)

        const args = ["-Z", String(MAX_SIDE)]
        if (toJpeg) args.push("-s", "format", "jpeg", "-s", "formatOptions", "82")
        sips(...args, src, "--out", out)

        const smaller = readFileSync(out)
        return smaller.length < buffer.length ? { buffer: smaller, ext: outExt } : { buffer, ext }
    } catch {
        return { buffer, ext }
    } finally {
        rmSync(dir, { recursive: true, force: true })
    }
}

/** Decode one data URL into a file under OUT_DIR, return its public path. */
function exportDataUrl(dataUrl, name) {
    const match = /^data:([^;,]+)(;base64)?,(.*)$/s.exec(dataUrl)
    if (!match) throw new Error("value is not a parseable data URL")
    const ext = EXT_BY_TYPE[match[1]]
    if (!ext) throw new Error(`unsupported content type: ${match[1]}`)

    const raw = match[2] ? Buffer.from(match[3], "base64") : Buffer.from(decodeURIComponent(match[3]), "utf-8")
    const out = shrink(raw, ext)
    // content hash in the name: the file never changes, so it can be cached forever
    const file = `${name}-${sha(out.buffer).slice(0, 10)}.${out.ext}`
    writeFileSync(path.join(OUT_DIR, file), out.buffer)
    console.log(`  ${name}: ${kb(dataUrl.length)} in database -> ${kb(out.buffer.length)} file /images/db/${file}`)
    return `/images/db/${file}`
}

async function rows() {
    const products = await prisma.product.findMany({ select: { id: true, image: true } })
    const categories = await prisma.productCategory.findMany({ select: { id: true, image: true } })
    const transactions = await prisma.transaction.findMany({
        where: { purchasedReviewImages: { not: null } },
        select: { id: true, purchasedReviewImages: true },
    })
    return { products, categories, transactions }
}

async function exportAll() {
    mkdirSync(OUT_DIR, { recursive: true })
    const { products, categories, transactions } = await rows()
    const manifest = []
    let before = 0

    for (const [table, list] of [["product", products], ["category", categories]]) {
        for (const row of list) {
            if (!isDataUrl(row.image)) continue
            before += row.image.length
            manifest.push({ table, id: row.id, was: sha(row.image), value: exportDataUrl(row.image, `${table}-${row.id}`) })
        }
    }

    for (const tx of transactions) {
        let images
        try {
            images = JSON.parse(tx.purchasedReviewImages)
        } catch {
            continue
        }
        if (!Array.isArray(images) || !images.some(isDataUrl)) continue
        const value = images.map((image, i) => {
            if (!isDataUrl(image)) return image
            before += image.length
            return exportDataUrl(image, `review-${tx.id}-${i}`)
        })
        manifest.push({ table: "transaction", id: tx.id, was: sha(tx.purchasedReviewImages), value: JSON.stringify(value) })
    }

    writeFileSync(MANIFEST, JSON.stringify(manifest, null, 2) + "\n")
    const after = manifest
        .flatMap((m) => (m.table === "transaction" ? JSON.parse(m.value) : [m.value]))
        .filter((p) => p.startsWith("/images/db/"))
        .reduce((sum, p) => sum + statSync(path.join("public", p)).size, 0)

    console.log(`\n${manifest.length} row(s) exported: ${kb(before)} of base64 -> ${kb(after)} of files`)
    console.log("The database is unchanged. Next: commit public/images/db and scripts/image-manifest.json,")
    console.log("push, deploy, then run: node scripts/export-images.mjs --apply")
}

async function applyAll() {
    if (!existsSync(MANIFEST)) throw new Error(`${MANIFEST} not found: run the export step first`)
    const manifest = JSON.parse(readFileSync(MANIFEST, "utf-8"))
    const { products, categories, transactions } = await rows()
    const current = {
        product: new Map(products.map((r) => [r.id, r.image])),
        category: new Map(categories.map((r) => [r.id, r.image])),
        transaction: new Map(transactions.map((r) => [r.id, r.purchasedReviewImages])),
    }
    let done = 0
    let refused = 0

    console.log(`Checking files on ${SITE} before touching the database.\n`)
    for (const entry of manifest) {
        const label = `${entry.table} ${entry.id}`
        const now = current[entry.table].get(entry.id)
        if (now === entry.value) {
            console.log(`  ${label}: already done`)
            continue
        }
        if (now == null || sha(now) !== entry.was) {
            refused++
            console.log(`  ${label}: SKIPPED - changed since the export, left as it is`)
            continue
        }

        const paths = (entry.table === "transaction" ? JSON.parse(entry.value) : [entry.value]).filter((p) => p.startsWith("/images/db/"))
        const missing = []
        for (const p of paths) {
            const res = await fetch(SITE + p, { method: "HEAD" }).catch(() => null)
            if (!res || res.status !== 200 || !(res.headers.get("content-type") || "").startsWith("image/")) missing.push(p)
        }
        if (missing.length) {
            refused++
            console.log(`  ${label}: SKIPPED - not on the site yet (${missing.join(", ")}). Deploy first.`)
            continue
        }

        if (entry.table === "product") await prisma.product.update({ where: { id: entry.id }, data: { image: entry.value } })
        else if (entry.table === "category") await prisma.productCategory.update({ where: { id: entry.id }, data: { image: entry.value } })
        else await prisma.$executeRawUnsafe("UPDATE Transaction SET purchasedReviewImages = ? WHERE id = ?", entry.value, entry.id)
        done++
        console.log(`  ${label}: -> ${paths.join(", ")}`)
    }

    console.log(`\n${done} row(s) updated, ${refused} skipped`)
    if (refused) process.exitCode = 1
}

;(APPLY ? applyAll() : exportAll())
    .catch((err) => {
        console.error(err.message || err)
        process.exitCode = 1
    })
    .finally(() => prisma.$disconnect())
