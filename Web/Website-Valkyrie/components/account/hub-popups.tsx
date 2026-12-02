"use client"

import React from "react"
import { COLORS, Header, PopupFrame, RARITY, Segment } from "@/components/account/dungeon-config"
import type { ControlItem, ControlSection, ControlValue } from "@/components/account/control-script"
import { KL_TIER_COLORS, klItemImage } from "@/lib/kl-item-images"

/**
 * The hub's other separate windows on the site: Macro Config, Steps, Select
 * Unit, Feed Config and Fusion Config. Values and commands go through the
 * Control Script window that opens them. Units have no flat art in the game
 * (3D viewports only), so they are written as text.
 */

export interface MacroData {
    modes: { name: string; hint?: string; use: boolean; maps: string[] }[]
    macros: string[]
    picks: Record<string, string>
}

export interface StepsData {
    macro: string
    total: number
    steps: { type: string; tag?: string; detail: string; wave: number; time: number; money: number }[]
}

export interface PickData {
    sections: ControlSection[]
}

/** A separate hub window (King Legacy: Boss, Sea Event, Halloween, Items, Priority) as tabs of control sections. */
export interface HubWindowData {
    title: string
    subtitle?: string
    tabs: { name: string; sections: ControlSection[] }[]
}

export interface HubPopupsData {
    windows?: Record<string, HubWindowData>
    macro?: MacroData
    steps?: StepsData
    lock?: PickData
    feed?: PickData
    fuse?: PickData
}

type Send = (item: ControlItem, value: ControlValue) => void
type ValueOf = (item: ControlItem) => ControlValue

const STEP_NAMES: Record<string, string> = {
    Place: "Place Unit",
    Upgrade: "Upgrade Unit",
    Priority: "Set Priority",
    Sell: "Sell Unit",
    Ability: "Use Ability",
    Skip: "Skip Wave",
}

function useItem(data: MacroData, modeIndex: number): ControlItem {
    const mode = data.modes[modeIndex]
    return { flag: `PopMacroUse_${modeIndex + 1}`, kind: "toggle", name: mode.name, value: mode.use }
}

/** map 0 = Any Map, then the hub's map list counted from 1 */
function mapItem(data: MacroData, modeIndex: number, mapIndex: number): ControlItem {
    const mode = data.modes[modeIndex]
    const world = mapIndex === 0 ? "*" : mode.maps[mapIndex - 1]
    return { flag: `PopMacroMap_${modeIndex + 1}_${mapIndex}`, kind: "textbox", name: world, value: data.picks[`${mode.name}|${world}`] ?? "" }
}

/** Every value the Macro Config window can be waiting on. */
export function macroItems(data: MacroData | undefined): ControlItem[] {
    if (!data) return []
    return data.modes.flatMap((mode, modeIndex) => [
        useItem(data, modeIndex),
        ...[0, ...mode.maps.map((_, index) => index + 1)].map((mapIndex) => mapItem(data, modeIndex, mapIndex)),
    ])
}

function Switch({ on, disabled, label, onClick }: { on: boolean; disabled: boolean; label: string; onClick: () => void }) {
    return (
        <button
            type="button"
            role="switch"
            aria-checked={on}
            aria-label={label}
            disabled={disabled}
            onClick={onClick}
            className="relative w-8 h-[18px] rounded-full shrink-0 cursor-pointer disabled:cursor-default transition-colors"
            style={{ background: on ? COLORS.text : COLORS.lift }}
        >
            <span className="absolute top-0.5 w-3.5 h-3.5 rounded-full transition-all" style={{ left: on ? 16 : 2, background: on ? COLORS.bg : COLORS.text }} />
        </button>
    )
}

function SmallButton({ children, disabled, onClick }: { children: React.ReactNode; disabled: boolean; onClick: () => void }) {
    return (
        <button
            type="button"
            disabled={disabled}
            onClick={onClick}
            className="shrink-0 w-[72px] h-6 rounded-md text-xs text-[#a1a1aa] hover:text-white border border-white/[0.08] cursor-pointer disabled:cursor-default"
            style={{ background: COLORS.hover }}
        >
            {children}
        </button>
    )
}

export function MacroWindow({ data, disabled, valueOf, send, onClose }: { data: MacroData; disabled: boolean; valueOf: ValueOf; send: Send; onClose: () => void }) {
    const [index, setIndex] = React.useState(0)
    const mode = data.modes[index]
    const countOf = (name: string) => Object.keys(data.picks).filter((key) => key.startsWith(`${name}|`)).length

    return (
        <PopupFrame
            title="Macro"
            subtitle="Pick a macro for each map. Maps left on None use the selected macro"
            sideWidth={220}
            onClose={onClose}
            side={
                <ul className="flex-1 min-h-0 overflow-y-auto px-2.5 pb-2.5 space-y-1">
                    {data.modes.map((each, at) => {
                        const on = valueOf(useItem(data, at)) === true
                        const count = countOf(each.name)
                        return (
                            <li key={each.name}>
                                <button
                                    type="button"
                                    onClick={() => setIndex(at)}
                                    className={`w-full h-8 pl-2.5 pr-2.5 rounded-lg flex items-center gap-2 text-xs cursor-pointer ${at === index ? "" : "hover:bg-white/[0.04]"}`}
                                    style={{ background: at === index ? COLORS.raised : undefined, color: at === index ? COLORS.text : "rgba(235,235,235,0.55)" }}
                                >
                                    <span className="w-1.5 h-1.5 rounded-full shrink-0" style={{ background: on ? COLORS.text : "transparent" }} />
                                    <span className="flex-1 text-left truncate">{each.name}</span>
                                    {count > 0 && <span className="tabular-nums text-[11px] text-white/50">{count}</span>}
                                </button>
                            </li>
                        )
                    })}
                </ul>
            }
        >
            {mode && (
                <>
                    <div className="flex items-start justify-between gap-3 mb-3">
                        <div className="min-w-0">
                            <div className="text-[15px]" style={{ color: COLORS.text }}>
                                {mode.name}
                            </div>
                            <div className="text-[11px] text-[#71717a] truncate">{mode.hint ?? "Click a map to pick its macro"}</div>
                        </div>
                        <div className="flex items-center gap-2 shrink-0 text-xs text-[#a1a1aa]">
                            Enabled
                            <Switch
                                on={valueOf(useItem(data, index)) === true}
                                disabled={disabled}
                                label={`เปิดใช้ ${mode.name}`}
                                onClick={() => send(useItem(data, index), valueOf(useItem(data, index)) !== true)}
                            />
                            <SmallButton disabled={disabled} onClick={() => send({ flag: `PopMacroClear_${index + 1}`, kind: "button", name: "Clear", value: null }, true)}>
                                Clear
                            </SmallButton>
                        </div>
                    </div>
                    <ul className="space-y-1.5">
                        {[0, ...mode.maps.map((_, at) => at + 1)].map((mapIndex) => {
                            const item = mapItem(data, index, mapIndex)
                            const value = String(valueOf(item) ?? "")
                            return (
                                <li
                                    key={mapIndex}
                                    className="flex items-center gap-3 h-11 pl-3.5 pr-2.5 rounded-[10px] border"
                                    style={{ background: COLORS.raised, borderColor: value ? "rgba(255,255,255,0.45)" : "rgba(255,255,255,0.08)" }}
                                >
                                    <span className="flex-1 min-w-0 text-[13px] truncate" style={{ color: COLORS.text }}>
                                        {mapIndex === 0 ? "Any Map" : item.name}
                                    </span>
                                    <select
                                        aria-label={`มาโครของ ${mapIndex === 0 ? "Any Map" : item.name}`}
                                        value={value}
                                        disabled={disabled}
                                        onChange={(event) => send(item, event.target.value)}
                                        className="w-[220px] h-7 px-2 rounded-lg text-xs outline-none border border-white/[0.08] cursor-pointer disabled:cursor-default"
                                        style={{ background: COLORS.bg, color: value ? COLORS.text : "#71717a" }}
                                    >
                                        <option value="">None</option>
                                        {value && !data.macros.includes(value) && <option value={value}>{value}</option>}
                                        {data.macros.map((name) => (
                                            <option key={name} value={name}>
                                                {name}
                                            </option>
                                        ))}
                                    </select>
                                </li>
                            )
                        })}
                    </ul>
                </>
            )}
        </PopupFrame>
    )
}

export function StepsWindow({ data, disabled, send, onClose }: { data: StepsData; disabled: boolean; send: Send; onClose: () => void }) {
    // indexes shift after a delete: one at a time, until the new list arrives
    const [deleting, setDeleting] = React.useState<number | null>(null)

    React.useEffect(() => {
        setDeleting(null)
    }, [data.steps.length, data.macro])

    React.useEffect(() => {
        if (deleting === null) return
        const timer = setTimeout(() => setDeleting(null), 8000)
        return () => clearTimeout(timer)
    }, [deleting])

    return (
        <PopupFrame title="Steps" subtitle={data.macro || "-"} onClose={onClose}>
            <Header text="X removes a step. Removing a placement also removes the steps of that unit" disabled={disabled} />
            {data.steps.length === 0 ? (
                <p className="text-sm text-[#71717a]">{data.macro ? "Macro is empty" : "No macro selected"}</p>
            ) : (
                <ol className="space-y-1.5">
                    {data.steps.map((step, index) => (
                        <li key={index} className="flex items-center gap-2.5 h-[46px] px-2.5 rounded-[10px] border border-white/[0.08]" style={{ background: COLORS.raised }}>
                            <span
                                className="w-[34px] h-[26px] rounded-md text-xs leading-[26px] text-center tabular-nums shrink-0"
                                style={{ background: step.type === "Place" ? COLORS.text : COLORS.hover, color: step.type === "Place" ? COLORS.bg : "#a1a1aa" }}
                            >
                                {String(index + 1).padStart(2, "0")}
                            </span>
                            <div className="flex-1 min-w-0">
                                <div className="text-[13px] truncate" style={{ color: COLORS.text }}>
                                    {STEP_NAMES[step.type] ?? step.type}
                                </div>
                                <div className="text-[11px] text-[#71717a] truncate">
                                    {step.tag && `#${step.tag}  `}
                                    {step.detail}
                                </div>
                            </div>
                            <div className="text-right shrink-0">
                                <div className="text-xs tabular-nums text-[#a1a1aa]">
                                    Wave {step.wave} · {step.time.toFixed(1)}s
                                </div>
                                <div className="text-[11px] tabular-nums text-[#71717a]">{step.money}¥</div>
                            </div>
                            <button
                                type="button"
                                aria-label={`ลบ step ${index + 1}`}
                                disabled={disabled || deleting !== null}
                                onClick={() => {
                                    setDeleting(index)
                                    send({ flag: `PopStepDel_${index + 1}`, kind: "button", name: "Delete", value: null }, `${data.macro}|${step.type}`)
                                }}
                                className="w-[30px] h-[30px] rounded-lg text-xs text-[#71717a] hover:text-[#fca5a5] cursor-pointer disabled:cursor-default disabled:opacity-50 shrink-0"
                                style={{ background: COLORS.hover }}
                            >
                                {deleting === index ? "..." : "X"}
                            </button>
                        </li>
                    ))}
                </ol>
            )}
            {data.total > data.steps.length && <p className="mt-2 text-[11px] text-[#71717a]">แสดง {data.steps.length} จาก {data.total} step</p>}
        </PopupFrame>
    )
}

/** One pickable list: a row per option, click to toggle. */
function PickList({ item, valueOf, send, disabled }: { item: ControlItem; valueOf: ValueOf; send: Send; disabled: boolean }) {
    const value = (valueOf(item) as string[]) ?? []
    const options = item.options ?? []

    return (
        <div>
            <div className="flex items-center justify-between gap-3 mb-1.5">
                <span className="text-xs text-[#a1a1aa]">
                    {item.name}
                    <span className="ml-1.5 tabular-nums text-[#71717a]">
                        {value.length}/{options.length}
                    </span>
                </span>
                <SmallButton disabled={disabled} onClick={() => send(item, [])}>
                    Clear
                </SmallButton>
            </div>
            {item.desc && <p className="mb-1.5 text-[11px] text-[#71717a]">{item.desc}</p>}
            {options.length === 0 ? (
                <p className="py-1 text-[13px] text-[#71717a]">ไม่มีรายการ</p>
            ) : (
                <ul className="space-y-1">
                    {options.map((option) => {
                        const detail = item.details?.[option]
                        const on = value.includes(option)
                        return (
                            <li key={option}>
                                <button
                                    type="button"
                                    aria-pressed={on}
                                    disabled={disabled}
                                    onClick={() => send(item, on ? value.filter((each) => each !== option) : [...value, option])}
                                    className="w-full flex items-center gap-2.5 h-9 px-2.5 rounded-lg border text-left cursor-pointer disabled:cursor-default"
                                    style={{ background: on ? COLORS.lift : COLORS.raised, borderColor: on ? "rgba(255,255,255,0.45)" : "rgba(255,255,255,0.06)" }}
                                >
                                    <span className="w-1.5 h-1.5 rounded-full shrink-0" style={{ background: on ? COLORS.text : "transparent" }} />
                                    <span className="flex-1 min-w-0 text-[13px] truncate" style={{ color: COLORS.text }}>
                                        {detail?.name ?? option}
                                    </span>
                                    {detail?.rarity && detail.rarity !== detail.name && (
                                        <span className="text-[11px] shrink-0" style={{ color: RARITY[detail.rarity] ?? "#a1a1aa" }}>
                                            {detail.rarity}
                                        </span>
                                    )}
                                    {detail?.sub && <span className="text-[11px] tabular-nums text-[#71717a] shrink-0">{detail.sub}</span>}
                                </button>
                            </li>
                        )
                    })}
                </ul>
            )}
        </div>
    )
}

const PICK_TEXT = {
    lock: { title: "Lock", subtitle: "Picked units get locked so nothing can sell or use them" },
    feed: { title: "Feed", subtitle: "Left = what gets eaten. Right = who eats. Locked and team units are never eaten" },
    fuse: { title: "Fusion", subtitle: "Left = units used up as material. Right = who gets limit broken. Locked and team units are never used" },
}

export function PickWindow({
    kind,
    data,
    disabled,
    valueOf,
    send,
    onClose,
}: {
    kind: keyof typeof PICK_TEXT
    data: PickData
    disabled: boolean
    valueOf: ValueOf
    send: Send
    onClose: () => void
}) {
    const items = data.sections.flatMap((section) => section.items)
    const modeItem = items.find((item) => item.flag.endsWith("Mode"))
    const byRarity = modeItem ? valueOf(modeItem) === "Rarity" : false
    const shown = items.filter((item) => {
        if (item === modeItem) return false
        if (item.flag.endsWith("Rarities")) return byRarity
        if (item.flag === "AAFeedUnits" || item.flag === "AAFuseUnits") return !byRarity
        return true
    })
    const targets = shown.filter((item) => item.flag.endsWith("Targets"))
    const left = shown.filter((item) => !item.flag.endsWith("Targets"))

    return (
        <PopupFrame title={PICK_TEXT[kind].title} subtitle={PICK_TEXT[kind].subtitle} onClose={onClose}>
            <div className={targets.length > 0 ? "grid md:grid-cols-2 gap-4" : ""}>
                <div className="space-y-4 min-w-0">
                    {modeItem && (
                        <Segment
                            options={["Manual", "Auto rarity"]}
                            value={byRarity ? "Auto rarity" : "Manual"}
                            disabled={disabled}
                            width={220}
                            onPick={(option) => send(modeItem, option === "Manual" ? "Manual" : "Rarity")}
                        />
                    )}
                    {left.map((item) => (
                        <PickList key={item.flag} item={item} valueOf={valueOf} send={send} disabled={disabled} />
                    ))}
                </div>
                {targets.length > 0 && (
                    <div className="min-w-0">
                        {targets.map((item) => (
                            <PickList key={item.flag} item={item} valueOf={valueOf} send={send} disabled={disabled} />
                        ))}
                    </div>
                )}
            </div>
        </PopupFrame>
    )
}

function ArtThumb({ art }: { art?: string }) {
    const [broken, setBroken] = React.useState(false)
    if (!art) return null
    const [cat, ...rest] = art.split("|")
    const src = klItemImage(cat, rest.join("|"))
    if (!src || broken) return null
    // eslint-disable-next-line @next/next/no-img-element
    return <img src={src} alt="" loading="lazy" draggable={false} onError={() => setBroken(true)} className="w-6 h-6 object-contain shrink-0" />
}

function rarityTint(rarity?: string): string {
    return (rarity && (RARITY[rarity] ?? KL_TIER_COLORS[rarity])) || "#a1a1aa"
}

/**
 * A pick list whose order matters: the picked ones on top, numbered, with up / down (and remove unless `keep`),
 * then everything not picked yet to add at the end. Filtered by a search box once the list is long.
 */
function OrderedList({ item, valueOf, send, disabled }: { item: ControlItem; valueOf: ValueOf; send: Send; disabled: boolean }) {
    const value = ((valueOf(item) as string[]) ?? []).filter((option) => (item.options ?? []).includes(option))
    const rest = (item.options ?? []).filter((option) => !value.includes(option))
    const [query, setQuery] = React.useState("")
    const needle = query.trim().toLowerCase()
    const label = (option: string) => item.details?.[option]?.name ?? option
    const shownRest = rest.filter((option) => !needle || label(option).toLowerCase().includes(needle))
    const move = (at: number, step: number) => {
        const to = at + step
        if (to < 0 || to >= value.length) return
        const next = [...value]
        ;[next[at], next[to]] = [next[to], next[at]]
        send(item, next)
    }
    const row = (option: string, children: React.ReactNode, on: boolean) => {
        const detail = item.details?.[option]
        return (
            <div
                className="flex items-center gap-2.5 h-10 px-2.5 rounded-lg border"
                style={{ background: on ? COLORS.lift : COLORS.raised, borderColor: on ? "rgba(255,255,255,0.3)" : "rgba(255,255,255,0.06)" }}
            >
                {children}
                <ArtThumb art={detail?.art} />
                <span className="flex-1 min-w-0 text-[13px] truncate" style={{ color: COLORS.text }}>{label(option)}</span>
                {detail?.rarity && (
                    <span className="text-[11px] shrink-0" style={{ color: rarityTint(detail.rarity) }}>{detail.rarity}</span>
                )}
                {detail?.sub && <span className="text-[11px] tabular-nums text-[#71717a] shrink-0 max-w-[40%] truncate">{detail.sub}</span>}
            </div>
        )
    }
    const iconButton = (text: string, title: string, onClick: () => void, off = false) => (
        <button
            type="button"
            title={title}
            aria-label={title}
            disabled={disabled || off}
            onClick={onClick}
            className="w-6 h-6 rounded-md text-xs text-[#a1a1aa] hover:text-white cursor-pointer disabled:cursor-default disabled:opacity-30"
            style={{ background: COLORS.hover }}
        >
            {text}
        </button>
    )

    return (
        <div>
            <div className="flex items-center justify-between gap-3 mb-1.5">
                <span className="text-xs text-[#a1a1aa]">
                    {item.name}
                    {!item.keep && <span className="ml-1.5 tabular-nums text-[#71717a]">{value.length}/{(item.options ?? []).length}</span>}
                </span>
                {!item.keep && (
                    <SmallButton disabled={disabled || value.length === 0} onClick={() => send(item, [])}>
                        Clear
                    </SmallButton>
                )}
            </div>
            {item.desc && <p className="mb-2 text-[11px] text-[#71717a]">{item.desc}</p>}
            {value.length > 0 && (
                <ol className="space-y-1 mb-3">
                    {value.map((option, at) => (
                        <li key={option}>
                            {row(
                                option,
                                <>
                                    <span className="w-5 h-5 rounded-full grid place-items-center text-[11px] tabular-nums shrink-0" style={{ background: COLORS.text, color: COLORS.bg }}>{at + 1}</span>
                                    <span className="flex gap-1 order-last shrink-0">
                                        {iconButton("▲", "เลื่อนขึ้น", () => move(at, -1), at === 0)}
                                        {iconButton("▼", "เลื่อนลง", () => move(at, 1), at === value.length - 1)}
                                        {!item.keep && iconButton("✕", "เอาออก", () => send(item, value.filter((each) => each !== option)))}
                                    </span>
                                </>,
                                true,
                            )}
                        </li>
                    ))}
                </ol>
            )}
            {!item.keep && rest.length > 0 && (
                <>
                    {rest.length > 10 && (
                        <input
                            value={query}
                            onChange={(event) => setQuery(event.target.value)}
                            placeholder="ค้นหา"
                            aria-label="ค้นหา"
                            className="mb-1.5 w-full h-8 px-2.5 rounded-lg border border-white/[0.08] bg-transparent text-[13px] outline-none placeholder:text-[#71717a] focus:border-white/25"
                        />
                    )}
                    <ul className="space-y-1">
                        {shownRest.map((option) => (
                            <li key={option}>
                                <button type="button" disabled={disabled} onClick={() => send(item, [...value, option])} className="w-full text-left cursor-pointer disabled:cursor-default">
                                    {row(option, <span className="w-5 h-5 grid place-items-center text-sm text-[#71717a] shrink-0">+</span>, false)}
                                </button>
                            </li>
                        ))}
                    </ul>
                </>
            )}
        </div>
    )
}

/** Any separate hub window: its tabs down the side, each tab's controls on the right. */
export function HubWindow({
    data,
    disabled,
    valueOf,
    send,
    renderItem,
    onClose,
}: {
    data: HubWindowData
    disabled: boolean
    valueOf: ValueOf
    send: Send
    renderItem: (item: ControlItem) => React.ReactNode
    onClose: () => void
}) {
    const [index, setIndex] = React.useState(0)
    const tab = data.tabs[Math.min(index, data.tabs.length - 1)]
    const picked = (each: HubWindowData["tabs"][number]) =>
        each.sections.reduce((sum, section) => sum + section.items.filter((item) => item.multi && !item.keep).reduce((n, item) => n + ((valueOf(item) as string[]) ?? []).length, 0), 0)
    const switchOn = (each: HubWindowData["tabs"][number]) =>
        each.sections.some((section) => section.items.some((item) => (item.kind ?? "toggle") === "toggle" && valueOf(item) === true))

    return (
        <PopupFrame
            title={data.title}
            subtitle={data.subtitle}
            sideWidth={190}
            wide
            onClose={onClose}
            side={
                data.tabs.length > 1 ? (
                    <ul className="flex-1 min-h-0 overflow-y-auto px-2.5 pb-2.5 space-y-1">
                        {data.tabs.map((each, at) => {
                            const count = picked(each)
                            return (
                                <li key={each.name + at}>
                                    <button
                                        type="button"
                                        onClick={() => setIndex(at)}
                                        className={`w-full h-8 px-2.5 rounded-lg flex items-center gap-2 text-xs cursor-pointer ${at === index ? "" : "hover:bg-white/[0.04]"}`}
                                        style={{ background: at === index ? COLORS.raised : undefined, color: at === index ? COLORS.text : "rgba(235,235,235,0.55)" }}
                                    >
                                        <span className="w-1.5 h-1.5 rounded-full shrink-0" style={{ background: switchOn(each) ? COLORS.text : "transparent" }} />
                                        <span className="flex-1 text-left truncate">{each.name}</span>
                                        {count > 0 && <span className="tabular-nums text-[11px] text-white/50">{count}</span>}
                                    </button>
                                </li>
                            )
                        })}
                    </ul>
                ) : undefined
            }
        >
            {tab && (
                <div className="space-y-5">
                    {tab.sections.map((section) => (
                        <section key={section.name} className="space-y-3">
                            {section.items.map((item) => (
                                <div key={item.flag}>
                                    {item.kind === "dropdown" && item.multi ? (
                                        <OrderedList item={item} valueOf={valueOf} send={send} disabled={disabled} />
                                    ) : (
                                        <div className="rounded-lg border border-white/[0.06] px-3 py-2.5" style={{ background: COLORS.raised }}>{renderItem(item)}</div>
                                    )}
                                </div>
                            ))}
                        </section>
                    ))}
                </div>
            )}
        </PopupFrame>
    )
}
