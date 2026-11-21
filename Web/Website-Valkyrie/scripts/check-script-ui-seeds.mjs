// Read-only deployment check. Run with production Node from application root:
// node --env-file=.env scripts/check-script-ui-seeds.mjs
import { PrismaClient } from "@prisma/client"
import { extractScriptUi, readScriptUi } from "../lib/script-ui.ts"
import { createHash } from "node:crypto"
import { readFileSync } from "node:fs"
const seeds = JSON.parse(
    readFileSync(
        new URL("../lib/script-ui-seeds.json", import.meta.url),
        "utf8",
    ),
)
const compatibility = JSON.parse(
    readFileSync(
        new URL("../lib/script-ui-compat.json", import.meta.url),
        "utf8",
    ),
)
const prisma = new PrismaClient()
try {
    const scripts = await prisma.script.findMany({
        select: { slug: true, content: true, isPublic: true, isActive: true },
    })
    let missing = 0
    for (const script of scripts) {
        const seed = seeds[script.slug]
        if (!seed) continue
        const source = Buffer.from(script.content, "base64").toString("utf8")
        const sourceSha =
            source.match(/^--\[\[vksrc:([a-f0-9]{64})\]\]\n/)?.[1] ||
            createHash("sha256").update(source).digest("hex")
        const hasSnapshot = readScriptUi(source)?.sourceSha === sourceSha
        const matches = sourceSha === seed.sourceSha
        const compatible = compatibility[script.slug]?.includes(sourceSha)
        const raw = !source.startsWith("--[[vksrc:")
        const liveUi = raw && !!extractScriptUi(source, seed.game)
        console.log(
            script.slug,
            hasSnapshot
                ? "embedded-ui"
                : matches
                  ? "seed-matches"
                  : compatible
                    ? "reviewed-legacy-ui"
                    : liveUi
                      ? "live-source-ui"
                      : "SOURCE-MISMATCH",
            sourceSha,
        )
        if (
            !hasSnapshot &&
            !matches &&
            !compatible &&
            !liveUi &&
            script.isActive &&
            script.isPublic
        )
            missing++
    }
    if (missing)
        throw new Error(
            `${missing} live scripts need UI snapshots matching their source`,
        )
} finally {
    await prisma.$disconnect()
}
