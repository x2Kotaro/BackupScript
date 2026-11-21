import { createHash } from "node:crypto"
import seeds from "@/lib/script-ui-seeds.json" with { type: "json" }
import compatibility from "@/lib/script-ui-compat.json" with { type: "json" }
import { obfuscateLua, pushedSourceSha } from "@/lib/script-obf"
import {
    extractScriptUi,
    readScriptUi,
    type ScriptUi,
    type UiNode,
} from "@/lib/script-ui"
import { SCRIPT_MAPS } from "@/lib/script-access"

// UI literals are serialized as data, never inserted as executable Lua.
function lua(value: unknown): string {
    if (typeof value === "string")
        return (
            '"' +
            [...Buffer.from(value)]
                .map((b) => `\\${String(b).padStart(3, "0")}`)
                .join("") +
            '"'
        )
    if (typeof value === "number" && Number.isFinite(value))
        return String(value)
    if (typeof value === "boolean") return String(value)
    if (Array.isArray(value)) return `{${value.map(lua).join(",")}}`
    if (value && typeof value === "object")
        return `{${Object.entries(value)
            .map(([k, v]) => `[${lua(k)}]=${lua(v)}`)
            .join(",")}}`
    return "nil"
}

export function decoySource(ui: ScriptUi): string {
    if (ui.library === "native") return ui.nativeSource || "return nil"
    if (ui.library === "loader") {
        return `local routes=${lua(ui.routes)}
local slug=routes[tostring(game.PlaceId)]
if type(slug)=="table" then
    local choices=slug
    slug=choices[1]
    local mode=(getgenv and getgenv().Mode) or ""
    if type(mode)=="string" and string.lower(mode)=="kaitan" then
        for _,candidate in ipairs(choices) do if string.find(candidate,"kaitan",1,true) then slug=candidate;break end end
    end
end
if slug then
    local source=game:HttpGet("https://www.valkyriehub.net/api/raw/"..slug.."?ui=1")
    local run=loadstring(source)
    if run then return run() end
end
`
    }
    const url =
        ui.library === "milenium"
            ? "https://www.valkyriehub.net/api/raw/milenium-lib"
            : ui.library === "wind"
              ? "https://raw.githubusercontent.com/x2Kotaro/API/main/test.lua"
              : "https://www.valkyriehub.net/api/raw/ui-lib"
    const preamble = `local L=loadstring(game:HttpGet(${lua(url)}))()
local spec=${lua(ui.root)}
local function noop() end
local function name(p) return p.Name or p.Title or p.Text or "" end
local function number(v,fallback) local n=tonumber(v);if n and n==n and n~=math.huge and n~=-math.huge then return n end return fallback end
local function icon(v)
    if type(v)=="string" and v:match("^%d+$") then return "rbxassetid://"..v end
    return v
end
`
    if (ui.library !== "milenium")
        return (
            preamble +
            `
local window
if ${lua(ui.library)}=="wind" then
    window=L:CreateWindow({Title=name(spec.props),Author=spec.props.Author or "by Phoenix",Size=UDim2.fromOffset(640,480),Theme="Dark",SideBarWidth=200})
else
    window=L:Window({Name=name(spec.props),SubName=spec.props.SubName,Logo=spec.props.Logo})
end
local function add(parent,node)
    local p=node.props
    if node.kind=="Category" then
        if ${lua(ui.library)}=="wind" then
            local group=parent:Section({Title=name(p),Icon=p.Icon,Opened=true})
            for _,child in ipairs(node.children) do add(group,child) end
        else
            parent:Category(name(p))
        end
        return
    end
    local kind=node.kind
    local cfg={Name=name(p),Title=name(p),Description=p.Description or p.Desc,Desc=p.Description or p.Desc,Icon=p.Icon,Side=p.Side,Columns=number(p.Columns,2),Items=p.Items or p.Options or p.Values or {},Values=p.Items or p.Options or p.Values or {},Min=number(p.Min,0),Max=number(p.Max,100),Step=number(p.Step,1),Multi=p.Multi or p.MultiSelect or false,Callback=noop}
    if kind=="Toggle" then cfg.Default=false; cfg.Value=false end
    if kind=="Slider" then cfg.Max=math.max(cfg.Min+1,cfg.Max);cfg.Default=cfg.Min; cfg.Value={Min=cfg.Min,Max=cfg.Max,Default=cfg.Min} end
    if kind=="Textbox" or kind=="Input" then cfg.Default="";cfg.Value="";cfg.Placeholder=p.Placeholder or "" end
    if kind=="Keybind" then cfg.Default=Enum.KeyCode.End;cfg.Value="End" end
    if kind=="Colorpicker" then cfg.Default=Color3.new(1,1,1) end
    if kind=="Label" then
        if ${lua(ui.library)}=="wind" then kind="Paragraph";cfg.Title=name(p);cfg.Desc="" else return parent:Label(name(p),true) end
    end
    if kind=="Status" then kind="Paragraph";cfg.Title=name(p);cfg.Content="" end
    local child
    if kind=="Divider" then if parent.Divider then parent:Divider() end; return end
    if kind=="Page" and ${lua(ui.library)}=="wind" then kind="Tab" end
    if kind=="Textbox" and ${lua(ui.library)}=="wind" then kind="Input" end
    if type(parent[kind])=="function" then child=parent[kind](parent,cfg) end
    if child then for _,c in ipairs(node.children) do add(child,c) end end
end
for _,node in ipairs(spec.children) do add(window,node) end
`
        )
    return (
        preamble +
        `
if L.set_theme then L:set_theme("Valkyrie") end
local W=L:window({name="Valkyrie",suffix=" Hub",gameInfo=${lua(ui.game)},logo="132608178920124",info_text="@velkyriehub",profile={name="Hidden",desc="@velkyriehub"},search_placeholder="Search..."})
local serial=0
local function control(section,node)
    local p=node.props
    serial=serial+1
    local options={name=name(p),info=p.Description or p.Desc,flag="ui"..serial,callback=noop,seperator=p.Seperator~=false}
    local kind=string.lower(node.kind)
    if kind=="toggle" then options.default=false
    elseif kind=="slider" then options.min=number(p.Min,0);options.max=math.max(options.min+1,number(p.Max,100));options.default=options.min;options.interval=number(p.Step,1);options.suffix=p.Suffix or ""
    elseif kind=="dropdown" then options.items=p.Items or p.Options or p.Values or {};options.multi=p.Multi or p.MultiSelect or false;options.default=options.multi and {} or options.items[1]
    elseif kind=="textbox" or kind=="input" then kind="textbox";options.default="";options.placeholder=p.Placeholder or ""
    elseif kind=="keybind" then options.key=Enum.KeyCode.End
    elseif kind=="colorpicker" then options.default=Color3.new(1,1,1)
    elseif kind=="label" then options.text=name(p)
    elseif kind=="status" or kind=="paragraph" then kind="paragraph";options.title=name(p);options.content=""
    elseif kind=="divider" then kind="label";options.name=name(p);options.text=name(p)
    end
    if type(section[kind])=="function" then section[kind](section,options) end
end
local function page(node)
    local tab=W:tab({name=name(node.props),icon=icon(node.props.Icon),lucide=node.props.Icon})
    local count=1
    for _,s in ipairs(node.children) do if s.kind=="Section" then count=math.max(count,math.min(2,number(s.props.Side,1))) end end
    local columns,stacks={},{}
    local function restack(i)
        local stack=stacks[i]
        if #stack==0 then return end
        local ratio=stack[1].items.button.AbsoluteSize.Y/28
        if ratio<=0 then return end
        local full=columns[i].items.column.AbsoluteSize.Y/ratio-10
        local total,needs=0,{}
        for j,box in ipairs(stack) do needs[j]=math.max(math.ceil(box.items.elements.AbsoluteSize.Y/ratio)+45,70);total=total+needs[j] end
        local spare=math.max(full-10*(#stack-1)-total,0)/#stack
        for j,box in ipairs(stack) do box.items.outline.Size=UDim2.new(0,0,0,math.floor(needs[j]+spare)) end
    end
    for i=1,count do
        columns[i]=tab:column({scroll=true});stacks[i]={}
        columns[i].items.column.ScrollBarThickness=0
        columns[i].items.column:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() task.defer(restack,i) end)
    end
    for _,s in ipairs(node.children) do
        if s.kind=="Section" then
            local i=math.clamp(number(s.props.Side,1),1,count)
            local box=columns[i]:section({name=name(s.props),icon=icon(s.props.Icon),default=true,size=1})
            box.items.scrolling.ScrollBarThickness=0
            table.insert(stacks[i],box)
            box.items.elements:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() task.defer(restack,i) end)
            for _,c in ipairs(s.children) do control(box,c) end
            task.defer(restack,i)
        end
    end
end
for _,node in ipairs(spec.children) do
    if node.kind=="Category" then W:seperator({name=name(node.props)}) end
    if node.kind=="Page" or node.kind=="Tab" then page(node) end
end
`
    )
}

const builds = new Map<string, Promise<string>>()
export async function scriptDecoy(
    slug: string,
    stored: string,
): Promise<string> {
    const key = slug + ":" + createHash("sha256").update(stored).digest("hex")
    const cached = builds.get(key)
    if (cached) return cached
    const job = (async () => {
        const digest =
            pushedSourceSha(stored) ||
            createHash("sha256").update(stored).digest("hex")
        const seed = (seeds as Record<string, ScriptUi>)[slug]
        const snapshot = readScriptUi(stored)
        // These two pre-snapshot releases are still deployed. Their reviewed
        // presentation comes from the same game's current seed. Keep the UI's
        // actual source digest intact; never replace or execute the old body.
        const compatible = (compatibility as Record<string, string[]>)[
            slug
        ]?.includes(digest)
        const ui =
            (snapshot?.sourceSha === digest ? snapshot : null) ||
            (seed && (seed.sourceSha === digest || compatible) ? seed : null) ||
            (pushedSourceSha(stored)
                ? null
                : extractScriptUi(stored, SCRIPT_MAPS[slug] || slug))
        // A library has no window of its own. Its inert counterpart returns
        // an empty table, never the implementation of a missing snapshot.
        if (!ui && !(slug in SCRIPT_MAPS)) return obfuscateLua("return {}")
        if (!ui) throw new Error(`No UI snapshot for ${slug}`)
        return obfuscateLua(decoySource(ui))
    })()
    // Bound resident builds, including old versions and arbitrary invalid slugs.
    if (builds.size >= 32) builds.delete(builds.keys().next().value!)
    builds.set(key, job)
    job.catch(() => {
        if (builds.get(key) === job) builds.delete(key)
    })
    return job
}
