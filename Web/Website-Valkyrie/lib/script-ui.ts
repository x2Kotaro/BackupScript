import { createHash } from "node:crypto"
import { lex, parseWithErrors, printChunk } from "../vendor/clyde/dist/index.js"

// This is an abstract reader, not a Lua interpreter. It only collects literal
// presentation data on a known UI object. Source expressions never execute.
export type UiNode = {
    kind: string
    props: Record<string, any>
    children: UiNode[]
}
export type ScriptUi = {
    version: 1
    library: "milenium" | "valkyrie" | "wind" | "native" | "loader"
    routes?: Record<string, string | string[]>
    nativeSource?: string
    game: string
    root: UiNode
    sourceSha: string
}
const UI_KEYS = new Set([
    "Name",
    "Title",
    "Description",
    "Desc",
    "Content",
    "Text",
    "Icon",
    "Columns",
    "Side",
    "Items",
    "Options",
    "Values",
    "Min",
    "Max",
    "Step",
    "Rounding",
    "Suffix",
    "Placeholder",
    "Multi",
    "MultiSelect",
    "Seperator",
    "SubName",
    "Logo",
    "Author",
])
const CONTROLS = new Set([
    "Toggle",
    "Slider",
    "Dropdown",
    "Button",
    "Textbox",
    "Input",
    "Label",
    "Paragraph",
    "Divider",
    "Keybind",
    "Colorpicker",
    "Status",
])
const UI_TAG = /^--\[\[vkui:([A-Za-z0-9+/=]+)\]\]\n/m
const ref = (v: any): v is UiNode =>
    !!v && typeof v.kind === "string" && Array.isArray(v.children)

export function readScriptUi(source: string): ScriptUi | null {
    const match = source.match(UI_TAG)
    if (!match || match[1].length > 2_000_000) return null
    try {
        const ui = JSON.parse(Buffer.from(match[1], "base64").toString("utf8"))
        return ui.version === 1 &&
            ref(ui.root) &&
            typeof ui.sourceSha === "string"
            ? ui
            : null
    } catch {
        return null
    }
}

export function attachScriptUi(source: string, ui: ScriptUi): string {
    const body = source.replace(UI_TAG, "")
    const tag = `--[[vkui:${Buffer.from(JSON.stringify(ui)).toString("base64")}]]\n`
    // Preserve the existing source digest as the first line of embedded builds.
    const start = body.match(/^--\[\[vksrc:[0-9a-f]{64}\]\]\n/)
    return start ? start[0] + tag + body.slice(start[0].length) : tag + body
}

export function extractScriptUi(source: string, game: string): ScriptUi | null {
    if (source.length > 12_000_000) throw new Error("UI source too large")
    const tokenized = lex(source)
    if (tokenized.errors.length) throw new Error("UI source does not tokenize")
    const { ast } = parseWithErrors(tokenized.tokens)
    const native = extractNativeUi(ast, source, game)
    if (native) return native
    const env = new Map<string, any>()
    const functions = new Map<string, any>()
    const roots: UiNode[] = []
    let budget = 150_000
    let depth = 0
    let translations: Record<string, string> = {}
    const library = source.includes("milenium-lib")
        ? "milenium"
        : source.includes("WindUI:CreateWindow")
          ? "wind"
          : "valkyrie"
    const clean = (v: any, level = 0): any => {
        if (level > 3 || ref(v)) return undefined
        if (typeof v === "string") return v.length <= 1200 ? v : undefined
        if (typeof v === "number") return Number.isFinite(v) ? v : undefined
        if (typeof v === "boolean") return v
        if (Array.isArray(v))
            return v
                .slice(0, 100)
                .map((x) => clean(x, level + 1))
                .filter((x) => x !== undefined)
        return undefined
    }
    function props(value: any) {
        const out: Record<string, any> = {}
        if (typeof value === "string") return { Name: value }
        if (!value || ref(value)) return out
        for (const [key, v] of Object.entries(value)) {
            if (!UI_KEYS.has(key)) continue
            const c = clean(v)
            if (c !== undefined) out[key] = c
        }
        return out
    }
    function key(n: any): string {
        if (!n) return ""
        if (n.type === "Identifier") return n.name
        if (n.type === "MemberExpression")
            return key(n.object) + "." + (n.property?.name || n.property)
        if (n.type === "IndexExpression")
            return key(n.object) + "." + String(value(n.index) ?? "")
        return ""
    }
    function value(n: any): any {
        if (!n || --budget < 0) return undefined
        switch (n.type) {
            case "StringLiteral":
            case "BooleanLiteral":
                return n.value
            case "NumberLiteral":
                return Number(n.value)
            case "Identifier":
                return env.get(n.name)
            case "MemberExpression":
            case "IndexExpression": {
                const direct = env.get(key(n))
                if (direct !== undefined) return direct
                const o = value(n.object),
                    k =
                        n.type === "MemberExpression"
                            ? n.property?.name || n.property
                            : value(n.index)
                // Lua arrays are indexed from 1; the abstract table uses a
                // JavaScript array. Named fields and numeric dictionary keys
                // keep their original keys.
                if (Array.isArray(o) && typeof k === "number")
                    return Number.isInteger(k) && k >= 1 ? o[k - 1] : undefined
                return o && !ref(o) && Object.hasOwn(o, k) ? o[k] : undefined
            }
            case "ParenthesizedExpression":
                return value(n.expression)
            case "TableConstructor": {
                const array = n.fields.every(
                    (f: any) => f.kind === "array" || f.kind === "value",
                )
                const out: any = array ? [] : Object.create(null)
                let i = 0
                for (const f of n.fields) {
                    const k =
                        f.kind === "named"
                            ? f.name
                            : f.kind === "index"
                              ? value(f.index)
                              : f.kind === "keyed" || f.kind === "indexed"
                                ? value(f.key)
                                : ++i
                    if (typeof k !== "string" && typeof k !== "number") continue
                    const v = value(f.value)
                    if (v !== undefined) {
                        if (array) out.push(v)
                        else out[k] = v
                    }
                }
                return out
            }
            case "BinaryExpression": {
                const l = value(n.left),
                    r = value(n.right)
                if (
                    n.operator === ".." &&
                    [l, r].every(
                        (v) => typeof v === "string" || typeof v === "number",
                    )
                )
                    return String(l) + r
                if (n.operator === "or") return l || r
                if (n.operator === "and") return l && r
                return undefined
            }
            case "UnaryExpression":
                return n.operator === "-" &&
                    typeof value(n.argument || n.operand) === "number"
                    ? -value(n.argument || n.operand)
                    : undefined
            case "MethodCallExpression": {
                const method = n.method
                const parent = value(n.object)
                if (method === "Tr" && key(n.object) === "Library")
                    return value(n.args[0])
                if (method === "format" && typeof parent === "string") {
                    const args = n.args.map(value)
                    let i = 0
                    return parent.replace(/%[sd]/g, () =>
                        String(args[i++] ?? ""),
                    )
                }
                if (
                    ["Window", "CreateWindow"].includes(method) &&
                    ["Library", "WindUI"].includes(key(n.object))
                ) {
                    const node: UiNode = {
                        kind: "Window",
                        props: props(value(n.args[0])),
                        children: [],
                    }
                    roots.push(node)
                    return node
                }
                if (method === "Localization" && key(n.object) === "WindUI") {
                    const dictionaries = value(n.args[0])?.Translations || {}
                    translations =
                        dictionaries["English (US)"] ||
                        dictionaries.English ||
                        {}
                    return undefined
                }
                if (!ref(parent)) return undefined
                if (
                    ![
                        "Page",
                        "Tab",
                        "Section",
                        "Category",
                        ...CONTROLS,
                    ].includes(method)
                )
                    return undefined
                const node: UiNode = {
                    kind: method,
                    props: props(value(n.args[0])),
                    children: [],
                }
                parent.children.push(node)
                return node
            }
            case "CallExpression": {
                const name = key(n.callee)
                const args = n.args.map(value)
                if (
                    name === "tostring" &&
                    ["string", "number", "boolean"].includes(typeof args[0])
                )
                    return String(args[0])
                if (
                    name === "MakeTabGroup" &&
                    roots[0] &&
                    typeof args[0] === "string"
                ) {
                    const node: UiNode = {
                        kind: "Category",
                        props: { Name: args[1], Icon: args[2] },
                        children: [],
                    }
                    roots[0].children.push(node)
                    env.set("TabGroups." + args[0], node)
                    return node
                }
                // Only inspect helper bodies reached from a UI object. Nothing
                // from the source (including callbacks) is ever executed.
                if (functions.has(name) && args.some(ref) && depth < 8) {
                    const fn = functions.get(name)
                    const saved = new Map(env)
                    fn.params.forEach((p: any, i: number) =>
                        env.set(p.name, args[i]),
                    )
                    depth++
                    const result = statements(fn.body)
                    depth--
                    env.clear()
                    for (const pair of saved) env.set(...pair)
                    return result
                }
                if (name === "OnUi") {
                    const fn = n.args.find(
                        (a: any) => a.type === "FunctionExpression",
                    )
                    if (fn) statements(fn.body)
                }
                if (name === "Icon" || name === "IconOf")
                    return args[1] || args[0]
                return undefined
            }
        }
    }
    function assign(n: any, v: any) {
        const k = key(n)
        if (k && v !== undefined) env.set(k, v)
    }
    function statements(body: any[]): any {
        for (const s of body || []) {
            if (--budget < 0) throw new Error("UI extraction budget exceeded")
            switch (s.type) {
                case "LocalFunctionStatement":
                    functions.set(s.name, s)
                    break
                case "FunctionStatement":
                    if (!s.name?.method) functions.set(key(s.name?.base), s)
                    break
                case "LocalStatement":
                    s.vars.forEach((v: any, i: number) => {
                        const x = value(s.values?.[i])
                        if (x !== undefined) env.set(v.name, x)
                    })
                    break
                case "AssignmentStatement":
                    ;(s.targets || s.vars || []).forEach((v: any, i: number) =>
                        assign(v, value(s.values?.[i])),
                    )
                    break
                case "FunctionCallStatement":
                    value(s.call)
                    break
                case "DoStatement":
                    statements(s.body)
                    break
                case "IfStatement":
                    // Game-dependent branches become UI-only snapshots of both
                    // layouts; no game condition or branch logic is shipped.
                    statements(s.thenBody)
                    for (const b of s.elseifClauses || []) statements(b.body)
                    statements(s.elseBody)
                    break
                case "ForNumericStatement": {
                    const from = value(s.start),
                        to = value(s.end),
                        step = s.step ? value(s.step) : 1
                    if (
                        [from, to, step].every(
                            (v) => typeof v === "number" && Number.isFinite(v),
                        ) &&
                        step !== 0 &&
                        Math.abs((to - from) / step) <= 100
                    ) {
                        for (
                            let i = from, count = 0;
                            step > 0 ? i <= to : i >= to;
                            i += step
                        ) {
                            if (++count > 100) break
                            env.set(s.var.name, i)
                            statements(s.body)
                        }
                    }
                    break
                }
                case "ForInStatement": {
                    const iterator = s.iter?.[0]
                    const list =
                        iterator?.type === "CallExpression"
                            ? value(iterator.args?.[0])
                            : undefined
                    if (Array.isArray(list) && list.length <= 100) {
                        for (let i = 0; i < list.length; i++) {
                            s.vars.forEach((v: any, j: number) =>
                                env.set(v.name, j === 0 ? i + 1 : list[i]),
                            )
                            statements(s.body)
                        }
                    }
                    break
                }
                case "ReturnStatement":
                    return value(s.values?.[0])
            }
        }
    }
    statements(ast.body)
    const root = roots.find((r) => r.children.length)
    if (!root) {
        const place = env.get("Place"),
            products = env.get("Products")
        if (place && products) {
            const routes: Record<string, string | string[]> = {}
            for (const [id, product] of Object.entries(place)) {
                const names = Array.isArray(product) ? product : [product]
                const slugs = names
                    .map((name) => {
                        const url = products[String(name)]?.script
                        return typeof url === "string"
                            ? url.match(/\/api\/raw\/([a-z0-9-]+)$/)?.[1]
                            : undefined
                    })
                    .filter((slug): slug is string => !!slug)
                if (/^\d+$/.test(id) && slugs.length)
                    routes[id] = slugs.length === 1 ? slugs[0] : slugs
            }
            if (Object.keys(routes).length)
                return {
                    version: 1,
                    library: "loader",
                    routes,
                    game,
                    root: { kind: "Window", props: {}, children: [] },
                    sourceSha: createHash("sha256")
                        .update(source)
                        .digest("hex"),
                }
        }
        return null
    }
    function translate(node: UiNode) {
        for (const [key, v] of Object.entries(node.props)) {
            if (typeof v === "string" && v.startsWith("tr:"))
                node.props[key] = translations[v.slice(3)] || v.slice(3)
        }
        node.children.forEach(translate)
    }
    translate(root)
    return {
        version: 1,
        library,
        game,
        root,
        sourceSha: createHash("sha256").update(source).digest("hex"),
    }
}

// The two Kaitan scripts use native Roblox panels rather than a menu library.
// Select their UI constructor only, remove every event connection, and reject
// any call outside GUI constructors and the selected local presentation helpers.
function extractNativeUi(
    ast: any,
    source: string,
    game: string,
): ScriptUi | null {
    const panel = ast.body.find(
        (n: any) =>
            n.type === "LocalFunctionStatement" && n.name === "BuildPanel",
    )
    const chicken = ast.body.find(
        (n: any) =>
            n.type === "DoStatement" &&
            source
                .slice(n.loc.start.offset, n.loc.end.offset)
                .includes("UI.Ink = Ink"),
    )
    if (!panel && !chicken) return null
    const helpers = new Set([
        "Family",
        "Heading",
        "Body",
        "New",
        "Corner",
        "Pad",
        "Label",
        "CardFrame",
        "BuildPanel",
    ])
    const nodes = chicken
        ? [chicken]
        : ast.body.filter(
              (n: any) =>
                  (n.type === "LocalFunctionStatement" &&
                      helpers.has(n.name)) ||
                  (n.type === "LocalStatement" &&
                      n.vars.some((v: any) => v.name === "Theme")),
          )
    function containsConnection(node: any): boolean {
        if (!node || typeof node !== "object") return false
        if (node.type === "MethodCallExpression" && node.method === "Connect")
            return true
        return Object.entries(node).some(
            ([k, v]) =>
                k !== "loc" &&
                (Array.isArray(v)
                    ? v.some(containsConnection)
                    : containsConnection(v)),
        )
    }
    function strip(node: any): any {
        if (Array.isArray(node))
            return node
                .filter(
                    (n) =>
                        !(
                            n.type === "FunctionCallStatement" &&
                            containsConnection(n)
                        ),
                )
                .map(strip)
        if (!node || typeof node !== "object") return node
        const out: any = {}
        for (const [k, v] of Object.entries(node))
            if (k !== "loc") out[k] = strip(v)
        return out
    }
    const sanitized = strip(nodes)
    const allowed = new Set([
        "Color3.fromRGB",
        "Font.fromEnum",
        "Instance.new",
        "UDim.new",
        "UDim2.new",
        "UDim2.fromScale",
        "UDim2.fromOffset",
        "Vector2.new",
        "utf8.char",
        "math.min",
        "pairs",
        "ipairs",
        "pcall",
        "gethui",
    ])
    function dotted(n: any): string {
        return n?.type === "Identifier"
            ? n.name
            : n?.type === "MemberExpression"
              ? dotted(n.object) + "." + n.property
              : ""
    }
    function inspect(node: any) {
        if (!node || typeof node !== "object") return
        if (node.type === "LocalFunctionStatement") allowed.add(node.name)
        if (
            node.type === "CallExpression" &&
            dotted(node.callee) === "pcall" &&
            dotted(node.args[0]) !== "Font.new"
        )
            throw new Error("Non-UI protected call")
        if (node.type === "CallExpression" && !allowed.has(dotted(node.callee)))
            throw new Error(
                "Non-UI call in native panel: " + dotted(node.callee),
            )
        if (node.type === "MethodCallExpression") {
            if (!["GetService", "format"].includes(node.method))
                throw new Error("Non-UI method in native panel")
            if (
                node.method === "GetService" &&
                !["CoreGui", "UserInputService"].includes(node.args[0]?.value)
            )
                throw new Error("Non-UI service in native panel")
        }
        for (const v of Object.values(node))
            if (Array.isArray(v)) v.forEach(inspect)
            else if (v && typeof v === "object") inspect(v)
    }
    sanitized.forEach(inspect)
    const prefix =
        'local LocalPlayer = game:GetService("Players").LocalPlayer\nlocal Config = {}\nlocal Panel = {}\nlocal UI = {Log={},Rows={},Jobs={}}\nlocal IconAsset = "132608178920124"\n'
    const nativeSource =
        prefix +
        printChunk({ type: "Chunk", body: sanitized }) +
        (panel ? "\nBuildPanel()" : "")
    return {
        version: 1,
        library: "native",
        nativeSource,
        game,
        root: { kind: "Window", props: {}, children: [] },
        sourceSha: createHash("sha256").update(source).digest("hex"),
    }
}
