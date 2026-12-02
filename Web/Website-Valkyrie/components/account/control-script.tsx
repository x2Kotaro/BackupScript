"use client"

import React from "react"
import {
    Activity,
    Anchor,
    Bell,
    Check,
    ChevronDown,
    Circle,
    Coins,
    Compass,
    FlaskConical,
    Globe,
    Info,
    Loader2,
    MapPin,
    Puzzle,
    Search,
    Send,
    Settings,
    Shield,
    Shirt,
    SlidersHorizontal,
    Swords,
    TrendingUp,
    Users,
    WandSparkles,
    X,
} from "lucide-react"
import { swal } from "@/lib/swal"
import { DungeonConfig, PopupFrame, type DungeonConfigData } from "@/components/account/dungeon-config"
import { HologramEditor, type HologramData } from "@/components/account/hologram-editor"
import { HubWindow, MacroWindow, PickWindow, StepsWindow, macroItems, type HubPopupsData } from "@/components/account/hub-popups"

/**
 * The Control Script window: the script's own UI (pages down the side, boxes of
 * toggles beside them) redrawn from what it reports in `state.Controls`, with
 * every switch live. Flipping one queues a command the script collects on its
 * next poll (2 s while this window is open), then the switch settles on
 * whatever the script reports back — so what is shown is always the game's
 * real state, never just what was clicked.
 */

export type ControlValue = boolean | number | string | string[] | null

export interface ControlItem {
    flag: string
    /** missing on reports from before sliders/dropdowns were sent = a toggle */
    kind?: "toggle" | "slider" | "dropdown" | "textbox" | "button"
    name: string
    desc?: string
    value: ControlValue
    min?: number
    max?: number
    step?: number
    suffix?: string
    options?: string[]
    multi?: boolean
    /** multi list whose order is the order the hub works in */
    ordered?: boolean
    /** ordered list that keeps every option (reorder only) */
    keep?: boolean
    placeholder?: string
    /** a button that opens one of the hub's separate windows, which also has a version here */
    popup?: string
    /** option -> price, for the Dungeon Config shop */
    costs?: Record<string, number>
    /** a text box the page can write but the script never reports back */
    transient?: boolean
    maxLength?: number
    /** option -> what the page shows for it, when the option itself is an id */
    details?: Record<string, { name: string; rarity?: string; sub?: string; art?: string }>
}

export interface ControlSection {
    name: string
    icon?: string
    side: number
    items: ControlItem[]
}

export interface ControlPage {
    name: string
    icon?: string
    category?: string
    sections: ControlSection[]
}

/** The script's icon names are lucide's, so the same picture shows on both sides. */
const ICONS: Record<string, React.ComponentType<{ className?: string }>> = {
    activity: Activity,
    anchor: Anchor,
    bell: Bell,
    coins: Coins,
    compass: Compass,
    "flask-conical": FlaskConical,
    globe: Globe,
    info: Info,
    "map-pin": MapPin,
    puzzle: Puzzle,
    send: Send,
    settings: Settings,
    shield: Shield,
    shirt: Shirt,
    swords: Swords,
    "trending-up": TrendingUp,
    users: Users,
    "wand-2": WandSparkles,
}

function Icon({ name, className }: { name?: string; className?: string }) {
    const Component = (name && ICONS[name]) || Circle
    return <Component className={className} />
}

function kindOf(item: ControlItem) {
    return item.kind ?? "toggle"
}

/** Switches that are on, out of all switches (sliders and the rest have no "on"). */
export function countOn(pages: ControlPage[] | undefined): { on: number; total: number } {
    let on = 0
    let total = 0

    for (const page of pages ?? []) {
        for (const section of page.sections) {
            for (const item of section.items) {
                if (kindOf(item) !== "toggle") continue
                total++
                if (item.value === true) on++
            }
        }
    }

    return { on, total }
}

function sameValue(a: ControlValue, b: ControlValue): boolean {
    if (Array.isArray(a) || Array.isArray(b)) {
        if (!Array.isArray(a) || !Array.isArray(b) || a.length !== b.length) return false
        const left = [...a].sort()
        const right = [...b].sort()
        return left.every((value, index) => value === right[index])
    }
    if (typeof a === "number" && typeof b === "number") return Math.abs(a - b) < 1e-6
    return a === b
}

function decimalsOf(step: number | undefined): number {
    const part = String(step ?? 1).split(".")[1]
    return part ? Math.min(part.length, 4) : 0
}

/** How long to wait for the script to report a change before giving up on the spinner. */
const WAIT_MS = 25_000
/** How long the page keeps repeating a command (the site drops it after 2 minutes anyway). */
const OUTBOX_MS = 110_000

interface Command {
    id: string
    flag: string
    value: ControlValue
    at: number
}

type Send = (item: ControlItem, value: ControlValue) => void

function Switch({ on, waiting, disabled, onClick }: { on: boolean; waiting: boolean; disabled: boolean; onClick: () => void }) {
    return (
        <button
            type="button"
            role="switch"
            aria-checked={on}
            disabled={disabled}
            onClick={onClick}
            className={`relative shrink-0 w-10 h-[22px] rounded-full border transition-colors cursor-pointer disabled:cursor-not-allowed ${
                on ? "bg-[#23afdc] border-[#23afdc]" : "bg-white/[0.06] border-white/15"
            } ${waiting ? "opacity-60" : ""}`}
        >
            <span
                className={`absolute top-[2px] w-4 h-4 rounded-full transition-all ${
                    on ? "left-[20px] bg-white" : "left-[2px] bg-white/70"
                }`}
            />
            {waiting && <Loader2 className="absolute -left-5 top-[3px] w-3.5 h-3.5 animate-spin text-[var(--ac-muted)]" />}
        </button>
    )
}

function Spinner({ show }: { show: boolean }) {
    return show ? <Loader2 className="w-3.5 h-3.5 shrink-0 animate-spin text-[var(--ac-muted)]" /> : null
}

function Label({ item, value, waiting, children }: { item: ControlItem; value?: React.ReactNode; waiting: boolean; children?: React.ReactNode }) {
    return (
        <div className="flex items-start gap-3">
            <div className="flex-1 min-w-0">
                <div className="text-[13px] text-white/85">{item.name}</div>
                {item.desc && <div className="text-[11px] text-[var(--ac-muted)] leading-snug mt-0.5">{item.desc}</div>}
            </div>
            <Spinner show={waiting} />
            {value !== undefined && <div className="shrink-0 text-[12px] tabular-nums text-white/70">{value}</div>}
            {children}
        </div>
    )
}

function SliderRow({ item, value, waiting, disabled, send }: { item: ControlItem; value: number; waiting: boolean; disabled: boolean; send: Send }) {
    const min = item.min ?? 0
    const max = item.max ?? 100
    const step = item.step && item.step > 0 ? item.step : 1
    const decimals = decimalsOf(step)
    const [draft, setDraft] = React.useState<number | null>(null)
    const [typing, setTyping] = React.useState<string | null>(null)
    const shown = draft ?? value

    const commit = (next: number | null) => {
        setDraft(null)
        setTyping(null)
        if (next === null || !Number.isFinite(next)) return
        const snapped = Math.min(max, Math.max(min, Math.round((next - min) / step) * step + min))
        const clean = Number(snapped.toFixed(decimals))
        if (!sameValue(clean, value)) send(item, clean)
    }

    return (
        <div className="space-y-2">
            <Label item={item} waiting={waiting}>
                <input
                    value={typing ?? `${shown.toFixed(decimals)}`}
                    disabled={disabled}
                    inputMode="decimal"
                    onFocus={() => setTyping(shown.toFixed(decimals))}
                    onChange={(event) => setTyping(event.target.value)}
                    onBlur={() => commit(typing === null ? null : Number(typing))}
                    onKeyDown={(event) => event.key === "Enter" && (event.target as HTMLInputElement).blur()}
                    className="w-16 shrink-0 text-right text-[12px] tabular-nums bg-white/5 border border-white/10 rounded px-1.5 py-0.5 outline-none focus:border-white/30 disabled:opacity-50"
                />
                {item.suffix && <span className="shrink-0 pt-1 text-[11px] text-[var(--ac-muted)] -ml-1.5">{item.suffix}</span>}
            </Label>
            <input
                type="range"
                min={min}
                max={max}
                step={step}
                value={shown}
                disabled={disabled}
                onChange={(event) => setDraft(Number(event.target.value))}
                onPointerUp={() => commit(draft)}
                onKeyUp={() => commit(draft)}
                onBlur={() => draft !== null && commit(draft)}
                className="w-full h-1.5 accent-white cursor-pointer disabled:cursor-not-allowed disabled:opacity-50"
            />
        </div>
    )
}

function DropdownRow({ item, value, waiting, disabled, send }: { item: ControlItem; value: ControlValue; waiting: boolean; disabled: boolean; send: Send }) {
    const [open, setOpen] = React.useState(false)
    const [filter, setFilter] = React.useState("")
    const box = React.useRef<HTMLDivElement>(null)
    const options = item.options ?? []
    const selected = item.multi ? (Array.isArray(value) ? value : []) : typeof value === "string" ? [value] : []
    const label = selected.length === 0 ? "..." : selected.join(", ")
    const needle = filter.trim().toLowerCase()
    const shown = needle ? options.filter((option) => option.toLowerCase().includes(needle)) : options

    React.useEffect(() => {
        if (!open) return
        const onDown = (event: MouseEvent) => {
            if (box.current && !box.current.contains(event.target as Node)) setOpen(false)
        }
        document.addEventListener("mousedown", onDown)
        return () => document.removeEventListener("mousedown", onDown)
    }, [open])

    const pick = (option: string) => {
        if (item.multi) {
            const next = selected.includes(option) ? selected.filter((o) => o !== option) : [...selected, option]
            send(item, next)
        } else {
            setOpen(false)
            if (option !== value) send(item, option)
        }
    }

    return (
        <div className="space-y-2" ref={box}>
            <Label item={item} waiting={waiting} />
            <div className="relative">
                <button
                    type="button"
                    disabled={disabled}
                    onClick={() => {
                        setOpen((v) => !v)
                        setFilter("")
                    }}
                    className="w-full flex items-center gap-2 bg-white/5 border border-white/10 rounded-md px-2.5 py-1.5 text-left text-[12px] cursor-pointer hover:border-white/25 disabled:cursor-not-allowed disabled:opacity-50"
                >
                    <span className={`flex-1 truncate ${selected.length ? "text-white/85" : "text-[var(--ac-muted)]"}`}>{label}</span>
                    {item.multi && selected.length > 0 && (
                        <span className="text-[10px] tabular-nums px-1.5 rounded bg-white/10">{selected.length}</span>
                    )}
                    <ChevronDown className={`w-3.5 h-3.5 shrink-0 text-white/50 transition-transform ${open ? "rotate-180" : ""}`} />
                </button>
                {open && (
                    <div className="absolute z-20 left-0 right-0 mt-1 rounded-md border border-white/15 bg-[#121317] shadow-xl overflow-hidden">
                        {options.length > 8 && (
                            <div className="p-1.5 border-b border-white/10">
                                <input
                                    autoFocus
                                    value={filter}
                                    onChange={(event) => setFilter(event.target.value)}
                                    placeholder="ค้นหา..."
                                    className="w-full bg-white/5 border border-white/10 rounded text-[12px] px-2 py-1 outline-none focus:border-white/30"
                                />
                            </div>
                        )}
                        <ul className="max-h-56 overflow-y-auto py-1">
                            {shown.length === 0 && <li className="px-3 py-2 text-[12px] text-[var(--ac-muted)]">ไม่มีตัวเลือก</li>}
                            {shown.map((option) => {
                                const on = selected.includes(option)
                                return (
                                    <li key={option}>
                                        <button
                                            type="button"
                                            onClick={() => pick(option)}
                                            className={`w-full flex items-center gap-2 px-3 py-1.5 text-left text-[12px] cursor-pointer hover:bg-white/5 ${
                                                on ? "text-white" : "text-white/65"
                                            }`}
                                        >
                                            <span className="flex-1 truncate">{option}</span>
                                            {on && <Check className="w-3.5 h-3.5 shrink-0" />}
                                        </button>
                                    </li>
                                )
                            })}
                        </ul>
                    </div>
                )}
            </div>
        </div>
    )
}

function TextboxRow({ item, value, waiting, disabled, send }: { item: ControlItem; value: string; waiting: boolean; disabled: boolean; send: Send }) {
    const [draft, setDraft] = React.useState<string | null>(null)
    const [sent, setSent] = React.useState(0)
    const changed = draft !== null && draft !== value

    const save = () => {
        if (changed) {
            send(item, draft)
            if (item.transient) setSent(draft.length)
        }
        setDraft(null)
    }

    return (
        <div className="space-y-2">
            <Label item={item} waiting={waiting} />
            <div className="flex gap-2">
                <input
                    value={draft ?? value}
                    disabled={disabled}
                    placeholder={item.placeholder}
                    onChange={(event) => setDraft(event.target.value)}
                    onKeyDown={(event) => {
                        if (event.key === "Enter") save()
                        if (event.key === "Escape") {
                            event.stopPropagation()
                            setDraft(null)
                        }
                    }}
                    onBlur={() => item.transient && save()}
                    maxLength={item.maxLength ?? 500}
                    className="flex-1 min-w-0 bg-white/5 border border-white/10 rounded-md text-[12px] px-2.5 py-1.5 outline-none focus:border-white/30 disabled:opacity-50"
                />
                {changed && (
                    <button
                        type="button"
                        onClick={save}
                        className="shrink-0 text-[12px] px-3 rounded-md btn-brand cursor-pointer"
                    >
                        บันทึก
                    </button>
                )}
            </div>
            {item.transient && sent > 0 && <div className="text-[11px] text-[var(--ac-muted)]">ส่งเข้าเกมแล้ว ({sent.toLocaleString("en-US")} ตัวอักษร)</div>}
        </div>
    )
}

function ButtonRow({ item, state, disabled, send }: { item: ControlItem; state: "idle" | "sending" | "done"; disabled: boolean; send: Send }) {
    return (
        <button
            type="button"
            disabled={disabled || state === "sending"}
            onClick={() => send(item, null)}
            className="w-full flex items-center justify-center gap-2 rounded-md border border-white/15 bg-white/[0.04] px-3 py-2 text-[12px] cursor-pointer transition-colors hover:bg-white/10 disabled:cursor-not-allowed disabled:opacity-60"
        >
            {state === "sending" ? (
                <Loader2 className="w-3.5 h-3.5 animate-spin" />
            ) : state === "done" ? (
                <Check className="w-3.5 h-3.5 text-emerald-400" />
            ) : null}
            <span className="truncate">{item.name}</span>
        </button>
    )
}

export function ControlScript({
    robloxId,
    name = "Control Script",
    dungeon,
    hologram,
    popups,
    title,
    pages,
    online,
    onClose,
    onRefresh,
}: {
    robloxId: string
    name?: string
    dungeon?: DungeonConfigData
    hologram?: HologramData
    popups?: HubPopupsData
    title: string
    pages: ControlPage[]
    online: boolean
    onClose: () => void
    onRefresh: () => void
}) {
    const [pageIndex, setPageIndex] = React.useState(0)
    const [onlyOn, setOnlyOn] = React.useState(false)
    const [query, setQuery] = React.useState("")
    // flag -> value we asked for and have not seen the script report yet
    const [wanted, setWanted] = React.useState<Record<string, { value: ControlValue; at: number }>>({})
    // button flag -> command id still waiting for the script / "done" for a moment after
    const [pressed, setPressed] = React.useState<Record<string, string>>({})
    const [error, setError] = React.useState<string | null>(null)
    const [popup, setPopup] = React.useState<string | null>(null)

    // every command sent and not yet known to be applied, repeated on each watch ping:
    // the site keeps its queue in memory, and with several server instances the
    // one the script asks may not be the one that took the click
    const outbox = React.useRef<Map<string, Command>>(new Map())

    const call = React.useCallback(
        async (body: Record<string, unknown>) => {
            const res = await fetch(`/api/kaitan/accounts/${robloxId}/control`, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify(body),
            })
            const data = await res.json().catch(() => ({}))
            if (!res.ok) throw new Error(data?.error ?? `HTTP ${res.status}`)
            return data as { command?: Command; pending?: Command[] }
        },
        [robloxId],
    )

    // a repeated command missing from the answer = the script has applied it
    const settle = React.useCallback((repeated: Command[], pending: Command[] | undefined) => {
        if (!pending) return
        const waiting = new Set(pending.map((command) => command.id))
        const done = new Set<string>()
        for (const command of repeated) {
            if (!waiting.has(command.id)) {
                done.add(command.id)
                outbox.current.delete(command.id)
            }
        }
        for (const [id, command] of outbox.current) {
            if (Date.now() - command.at > OUTBOX_MS) outbox.current.delete(id)
        }
        if (done.size === 0) return
        setPressed((current) => {
            let changed = false
            const next = { ...current }
            for (const [flag, id] of Object.entries(current)) {
                if (done.has(id)) {
                    next[flag] = "done"
                    changed = true
                    setTimeout(() => {
                        setPressed((later) => {
                            if (later[flag] !== "done") return later
                            const copy = { ...later }
                            delete copy[flag]
                            return copy
                        })
                    }, 2000)
                }
            }
            return changed ? next : current
        })
    }, [])

    // while open: tell the site someone is watching (script polls every 2 s), repeat what is still on its way, re-read the state
    React.useEffect(() => {
        let alive = true
        const tick = () => {
            const repeat = [...outbox.current.values()]
            call({ action: "watch", repeat })
                .then((data) => alive && settle(repeat, data.pending))
                .catch(() => {})
            if (alive) onRefresh()
        }
        tick()
        // hidden tab = nobody is watching: stop telling the script otherwise
        const timer = setInterval(() => !document.hidden && tick(), 2500)
        return () => {
            alive = false
            clearInterval(timer)
        }
    }, [call, onRefresh, settle])

    // the script reported the value we asked for = done waiting; too long = give up
    React.useEffect(() => {
        const reported = new Map<string, ControlValue>()
        for (const page of pages) for (const section of page.sections) for (const item of section.items) reported.set(item.flag, item.value)
        for (const section of dungeon?.sections ?? []) for (const item of section.items) reported.set(item.flag, item.value)
        for (const key of ["lock", "feed", "fuse"] as const) {
            for (const section of popups?.[key]?.sections ?? []) for (const item of section.items) reported.set(item.flag, item.value)
        }
        for (const item of macroItems(popups?.macro)) reported.set(item.flag, item.value)
        // ordered lists: a new order of the same picks is a change, so they compare in order
        const ordered = new Set<string>()
        for (const window of Object.values(popups?.windows ?? {})) {
            for (const tab of window.tabs) {
                for (const section of tab.sections) {
                    for (const item of section.items) {
                        reported.set(item.flag, item.value)
                        if (item.ordered) ordered.add(item.flag)
                    }
                }
            }
        }

        setWanted((current) => {
            const next = { ...current }
            let changed = false
            let late = false
            for (const [flag, want] of Object.entries(current)) {
                const now = reported.get(flag) as ControlValue
                const done = reported.has(flag) && (ordered.has(flag) ? JSON.stringify(now) === JSON.stringify(want.value) : sameValue(now, want.value))
                const stale = Date.now() - want.at > WAIT_MS
                if (done || stale) {
                    delete next[flag]
                    changed = true
                    if (!done) late = true
                }
            }
            if (late) setError("สคริปต์ยังไม่เปลี่ยนค่าตามที่สั่ง ค่าที่เห็นตอนนี้คือค่าจริงในเกม")
            return changed ? next : current
        })
    }, [pages, dungeon, popups])

    React.useEffect(() => {
        const onKey = (event: KeyboardEvent) => {
            if (event.key !== "Escape" || swal.isVisible()) return
            if (popup) setPopup(null)
            else onClose()
        }
        window.addEventListener("keydown", onKey)
        return () => window.removeEventListener("keydown", onKey)
    }, [onClose, popup])

    const send: Send = async (item, value) => {
        setError(null)
        const isButton = kindOf(item) === "button"
        // a write-only box never reports back, so there is nothing to wait for
        const tracked = !isButton && !item.transient
        if (tracked) setWanted((prev) => ({ ...prev, [item.flag]: { value, at: Date.now() } }))
        try {
            const data = await call({ action: "set", flag: item.flag, value })
            const command = data.command
            if (command) {
                // an older change to this control must not be repeated after the new one
                if (!isButton) {
                    for (const [id, old] of outbox.current) if (old.flag === command.flag) outbox.current.delete(id)
                }
                outbox.current.set(command.id, command)
                if (isButton) setPressed((prev) => ({ ...prev, [item.flag]: command.id }))
            }
        } catch (err: any) {
            if (tracked) {
                setWanted((prev) => {
                    const next = { ...prev }
                    delete next[item.flag]
                    return next
                })
            }
            setError(err?.message ?? "สั่งไม่สำเร็จ")
        }
    }

    const valueOf = (item: ControlItem): ControlValue => (item.flag in wanted ? wanted[item.flag].value : item.value)

    const hasWeb = (name: string) =>
        name === "dungeon" ? !!dungeon : name === "hologram" ? !!hologram : !!popups?.windows?.[name] || (name !== "windows" && !!popups?.[name as keyof HubPopupsData])

    // a button that opens one of the hub's windows: ask which side it should open on
    const askWhere = async (item: ControlItem) => {
        const answer = await swal.fire({
            title: item.name,
            text: online ? "จะเปิดหน้าต่างนี้ที่ไหน" : "สคริปต์ออฟไลน์อยู่ เปิดดูในเว็บได้อย่างเดียว",
            showDenyButton: online,
            showCancelButton: true,
            confirmButtonText: "เปิดในเว็บนี้",
            denyButtonText: "เปิดบน Roblox",
            cancelButtonText: "ยกเลิก",
            customClass: {
                popup: "rounded-3xl border border-white/10 shadow-2xl shadow-black/60",
                title: "text-white text-xl font-medium",
                htmlContainer: "text-gray-400 text-sm",
                actions: "gap-2",
                confirmButton: "btn-bubble text-sm px-5 py-2.5",
                denyButton: "btn-bubble-soft text-sm px-5 py-2.5",
                cancelButton: "btn-bubble-soft text-sm px-5 py-2.5",
            },
        })
        if (answer.isConfirmed) setPopup(item.popup ?? null)
        else if (answer.isDenied) send(item, null)
    }

    const searching = query.trim().length > 0
    const needle = query.trim().toLowerCase()
    const page = pages[Math.min(pageIndex, pages.length - 1)]

    // search / "only on" look across every page; otherwise just the chosen one
    const shown: { page: ControlPage; section: ControlSection; items: ControlItem[] }[] = []
    for (const p of searching || onlyOn ? pages : page ? [page] : []) {
        for (const section of p.sections) {
            const items = section.items.filter((item) => {
                if (onlyOn && !(kindOf(item) === "toggle" && valueOf(item) === true)) return false
                if (searching && !`${item.name} ${item.desc ?? ""} ${section.name}`.toLowerCase().includes(needle)) return false
                return true
            })
            if (items.length > 0) shown.push({ page: p, section, items })
        }
    }
    const columns = searching || onlyOn ? [shown] : [shown.filter((s) => s.section.side !== 2), shown.filter((s) => s.section.side === 2)]

    let lastCategory: string | undefined
    const { on } = countOn(pages)

    const renderItem = (item: ControlItem) => {
        const waiting = item.flag in wanted
        const value = valueOf(item)
        const disabled = !online

        switch (kindOf(item)) {
            case "slider":
                return <SliderRow item={item} value={typeof value === "number" ? value : 0} waiting={waiting} disabled={disabled} send={send} />
            case "dropdown":
                return <DropdownRow item={item} value={value} waiting={waiting} disabled={disabled} send={send} />
            case "textbox":
                return <TextboxRow item={item} value={typeof value === "string" ? value : ""} waiting={waiting} disabled={disabled} send={send} />
            case "button": {
                const state = pressed[item.flag] === "done" ? "done" : pressed[item.flag] ? "sending" : "idle"
                if (item.popup && hasWeb(item.popup)) {
                    return <ButtonRow item={item} state={state} disabled={false} send={() => askWhere(item)} />
                }
                return <ButtonRow item={item} state={state} disabled={disabled} send={send} />
            }
            default:
                return (
                    <div className="flex items-center gap-4">
                        <div className="flex-1 min-w-0">
                            <div className={`text-[13px] ${value === true ? "text-white" : "text-white/75"}`}>{item.name}</div>
                            {item.desc && <div className="text-[11px] text-[var(--ac-muted)] leading-snug mt-0.5">{item.desc}</div>}
                        </div>
                        <Switch on={value === true} waiting={waiting} disabled={disabled} onClick={() => send(item, !(value === true))} />
                    </div>
                )
        }
    }

    return (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-3 sm:p-6" role="dialog" aria-modal="true">
            <div className="absolute inset-0 bg-black/70 backdrop-blur-sm" onClick={onClose} />

            <div className="relative w-full max-w-5xl h-[min(86vh,720px)] rounded-xl border border-white/10 bg-[#0c0d10] shadow-2xl flex flex-col overflow-hidden">
                {/* title bar, like the in-game window */}
                <div className="flex items-center gap-3 px-4 h-12 border-b border-white/10 shrink-0">
                    <SlidersHorizontal className="w-4 h-4 text-white/70" />
                    <div className="min-w-0 flex-1">
                        <div className="text-sm truncate">{name} · {title}</div>
                        <div className="text-[10px] text-[var(--ac-muted)] truncate">
                            เปิดอยู่ {on} ฟังก์ชัน · {online ? "เปลี่ยนค่าแล้วมีผลในเกมภายในไม่กี่วินาที" : "สคริปต์ออฟไลน์ สั่งไม่ได้"}
                        </div>
                    </div>
                    <button
                        onClick={onClose}
                        className="p-1.5 rounded-md hover:bg-white/10 transition-colors cursor-pointer"
                        aria-label="ปิด"
                    >
                        <X className="w-4 h-4" />
                    </button>
                </div>

                <div className="flex flex-1 min-h-0">
                    {/* sidebar: categories and pages */}
                    <nav className="w-44 sm:w-52 shrink-0 border-r border-white/10 overflow-y-auto py-3 hidden sm:block">
                        {pages.map((p, index) => {
                            const header = p.category && p.category !== lastCategory ? p.category : null
                            lastCategory = p.category
                            const active = !searching && !onlyOn && index === pageIndex
                            const pageOn = p.sections.reduce(
                                (n, s) => n + s.items.filter((i) => kindOf(i) === "toggle" && i.value === true).length,
                                0,
                            )
                            return (
                                <React.Fragment key={p.name + index}>
                                    {header && (
                                        <div className="px-4 pt-3 pb-1 text-[10px] uppercase tracking-tight text-[var(--ac-muted)]">
                                            {header}
                                        </div>
                                    )}
                                    <button
                                        onClick={() => {
                                            setPageIndex(index)
                                            setOnlyOn(false)
                                            setQuery("")
                                        }}
                                        className={`w-full flex items-center gap-2.5 px-4 py-2 text-left text-[13px] transition-colors cursor-pointer ${
                                            active ? "bg-white/10 text-white" : "text-white/60 hover:text-white hover:bg-white/5"
                                        }`}
                                    >
                                        <Icon name={p.icon} className="w-4 h-4 shrink-0" />
                                        <span className="flex-1 truncate">{p.name}</span>
                                        {pageOn > 0 && (
                                            <span className="text-[10px] tabular-nums px-1.5 rounded bg-white/10">{pageOn}</span>
                                        )}
                                    </button>
                                </React.Fragment>
                            )
                        })}
                    </nav>

                    <div className="flex-1 min-w-0 flex flex-col">
                        {/* tools: search, only-on, page picker on small screens */}
                        <div className="flex items-center gap-2 px-4 py-2.5 border-b border-white/10 shrink-0">
                            <select
                                value={pageIndex}
                                onChange={(event) => {
                                    setPageIndex(Number(event.target.value))
                                    setOnlyOn(false)
                                    setQuery("")
                                }}
                                className="sm:hidden bg-white/5 border border-white/10 rounded-md text-xs px-2 py-1.5"
                            >
                                {pages.map((p, index) => (
                                    <option key={index} value={index}>
                                        {p.name}
                                    </option>
                                ))}
                            </select>
                            <div className="relative flex-1 min-w-0">
                                <Search className="absolute left-2.5 top-1/2 -translate-y-1/2 w-3.5 h-3.5 text-[var(--ac-muted)]" />
                                <input
                                    value={query}
                                    onChange={(event) => setQuery(event.target.value)}
                                    placeholder="ค้นหาฟังก์ชัน..."
                                    className="w-full bg-white/5 border border-white/10 rounded-md text-xs pl-8 pr-2 py-1.5 outline-none focus:border-white/30"
                                />
                            </div>
                            <button
                                onClick={() => setOnlyOn((v) => !v)}
                                className={`shrink-0 text-xs px-2.5 py-1.5 rounded-md border transition-colors cursor-pointer ${
                                    onlyOn ? "bg-[#23afdc] text-white border-[#23afdc]" : "border-white/10 hover:bg-white/5"
                                }`}
                            >
                                ที่เปิดอยู่ ({on})
                            </button>
                        </div>

                        {error && (
                            <div className="mx-4 mt-3 flex items-start gap-2 text-xs px-3 py-2 rounded-md border border-rose-400/30 bg-rose-400/10 text-rose-300">
                                <span className="flex-1">{error}</span>
                                <button onClick={() => setError(null)} className="cursor-pointer" aria-label="ปิด">
                                    <X className="w-3.5 h-3.5" />
                                </button>
                            </div>
                        )}

                        <div className="flex-1 overflow-y-auto p-4">
                            {shown.length === 0 ? (
                                <p className="py-10 text-center text-sm text-[var(--ac-muted)]">
                                    {onlyOn ? "ยังไม่ได้เปิดฟังก์ชันไหนเลย" : "ไม่พบฟังก์ชัน"}
                                </p>
                            ) : (
                                <div className={`grid gap-4 ${columns.length > 1 ? "lg:grid-cols-2" : ""}`}>
                                    {columns.map((column, columnIndex) => (
                                        <div key={columnIndex} className="space-y-4 min-w-0">
                                            {column.map(({ page: p, section, items }) => (
                                                <section key={p.name + section.name} className="rounded-lg border border-white/10 bg-white/[0.02]">
                                                    <header className="flex items-center gap-2 px-3.5 py-2.5 border-b border-white/10">
                                                        <Icon name={section.icon} className="w-3.5 h-3.5 text-white/60" />
                                                        <span className="text-[13px]">{section.name}</span>
                                                        {(searching || onlyOn) && (
                                                            <span className="ml-auto text-[10px] text-[var(--ac-muted)]">{p.name}</span>
                                                        )}
                                                    </header>
                                                    <ul className="divide-y divide-white/[0.06]">
                                                        {items.map((item) => (
                                                            <li key={item.flag} className="px-3.5 py-2.5">
                                                                {renderItem(item)}
                                                            </li>
                                                        ))}
                                                    </ul>
                                                </section>
                                            ))}
                                        </div>
                                    ))}
                                </div>
                            )}
                        </div>
                    </div>
                </div>
            </div>

            {popup === "dungeon" && dungeon && (
                <DungeonConfig
                    data={dungeon}
                    disabled={!online}
                    valueOf={valueOf}
                    send={send}
                    onClose={() => setPopup(null)}
                />
            )}
            {popup === "hologram" && hologram && (
                <PopupFrame title="Hologram" subtitle="Slot spots on the map" wide onClose={() => setPopup(null)}>
                    <HologramEditor data={hologram} robloxId={robloxId} online={online} onRefresh={onRefresh} />
                </PopupFrame>
            )}
            {popup === "macro" && popups?.macro && (
                <MacroWindow data={popups.macro} disabled={!online} valueOf={valueOf} send={send} onClose={() => setPopup(null)} />
            )}
            {popup && popups?.windows?.[popup] && (
                <HubWindow data={popups.windows[popup]} disabled={!online} valueOf={valueOf} send={send} renderItem={renderItem} onClose={() => setPopup(null)} />
            )}
            {popup === "steps" && popups?.steps && <StepsWindow data={popups.steps} disabled={!online} send={send} onClose={() => setPopup(null)} />}
            {(popup === "lock" || popup === "feed" || popup === "fuse") && popups?.[popup] && (
                <PickWindow kind={popup} data={popups[popup]} disabled={!online} valueOf={valueOf} send={send} onClose={() => setPopup(null)} />
            )}
        </div>
    )
}
