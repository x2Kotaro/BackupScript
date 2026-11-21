// Run from the website checkout with Node 24:
// node scripts/generate-script-ui-seeds.mjs [/absolute/path/to/Hub]
import { readFileSync, writeFileSync, existsSync } from "node:fs"
import { fileURLToPath } from "node:url"
import { resolve } from "node:path"
import { extractScriptUi } from "../lib/script-ui.ts"
import { SCRIPT_MAPS } from "../lib/script-access.ts"
const hub =
    process.argv[2] || fileURLToPath(new URL("../../../Hub/", import.meta.url))
const targets = JSON.parse(
    readFileSync(resolve(hub, "tools/push-targets.json"), "utf8"),
)
const seeds = {}
for (const { file, slug } of Object.values(targets)) {
    if (seeds[slug] || (!SCRIPT_MAPS[slug] && slug !== "loading")) continue
    const path = resolve(hub, "Scripts", file)
    if (!existsSync(path)) throw new Error("Missing source: " + path)
    const ui = extractScriptUi(
        readFileSync(path, "utf8"),
        SCRIPT_MAPS[slug] || "Valkyrie Hub",
    )
    if (!ui) throw new Error("No UI declarations in " + slug)
    seeds[slug] = ui
}
writeFileSync(
    new URL("../lib/script-ui-seeds.json", import.meta.url),
    JSON.stringify(seeds, null, 2) + "\n",
)
console.log("Generated UI-only seeds:", Object.keys(seeds).join(", "))
