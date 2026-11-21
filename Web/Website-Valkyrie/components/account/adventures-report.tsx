"use client"

import React from "react"
import { Backpack, Gift, Map as MapIcon, Search, SlidersHorizontal, Sparkles, Swords, X } from "lucide-react"
import { AnimatePresence, motion } from "motion/react"
import { EASE_OUT } from "@/lib/motion"
import { ProgressBar, formatUptime } from "@/components/account/bits"
import { GameIcon, fullNumber, gameSlug, shortNumber } from "@/components/account/game-report"
import { HologramEditor, type HologramData } from "@/components/account/hologram-editor"
import { mapImageFallback } from "@/lib/map-image-fallback"
import { aaUnitImage as unitImage } from "@/lib/aa-unit-images"
import { aaItemImage as itemImage } from "@/lib/aa-item-images"

/**
 * Anime Adventures' page, from `state.Adventures`: the picture on top with the
 * balances, then one open page split by tabs (report / map editor). Sections
 * hang off the page's own background instead of sitting in a row of boxes.
 *
 * The hub only names the map. Its picture is /public/games/anime-adventures/
 * map-<slug of the name>.webp; a map with no file is drawn from the hub's own
 * Roblox image (lib/aa-map-images.ts), and one with neither (events) shows the cover.
 */

export interface AdventuresReportData {
    location?: {
        inMatch: boolean
        map?: string
        mode?: string
        difficulty?: string
        event?: boolean
        wave?: number
        waves?: number
        money?: number
        dps?: number
        count?: number
    }
    field?: { name: string; level: number; max: number; dps: number }[]
    currencies?: { icon: string; label: string; value: number; delta: number }[]
    xp?: number
    session?: { runtime: number; matches: number; wins: number; damage: number; kills: number; bestWave: number }
    recent?: {
        won: boolean
        /** the hub left at its Auto Leave wave; the game never sent a result */
        left?: boolean
        map: string
        title?: string
        mode: string
        difficulty?: string
        first?: boolean
        wave: number
        waves: number
        time: number
        damage: number
        kills: number
        at: number
        gems: number
        gold: number
        coins: number
    }[]
    drops?: { label: string; count: number }[]
    units?: { id?: string; name: string; rarity?: string; shiny?: boolean }[]
    inventory?: { id?: string; name: string; rarity?: string; shiny?: boolean; count: number; limited?: boolean; traits?: string[]; level?: number; equipped?: boolean }[]
    items?: { id?: string; name: string; count: number; category?: string; rarity?: string; image?: string }[]
    inventoryCount?: number
    team?: { slot: number; id?: string; name: string; rarity?: string; shiny?: boolean; trait?: string; level?: number; image?: string }[]
    active?: string[]
}

export function hasAdventures(state: Record<string, any> | undefined): boolean {
    return !!state && typeof state.Adventures === "object" && state.Adventures !== null
}

const GAME = "Anime Adventures"
const FILES = `/games/${gameSlug(GAME)}`
const COVER = `${FILES}/cover.webp`

function mapImage(map: string | undefined): string {
    const slug = gameSlug(map)
    return slug ? `${FILES}/map-${slug}.webp` : COVER
}

function clock(seconds: number): string {
    const total = Math.max(0, Math.floor(seconds))
    return `${Math.floor(total / 60)}:${String(total % 60).padStart(2, "0")}`
}

function ago(unix: number): string {
    if (!unix) return "-"

    const sec = Math.max(0, Math.floor(Date.now() / 1000 - unix))
    if (sec < 60) return "เมื่อครู่"

    const min = Math.floor(sec / 60)
    if (min < 60) return `${min} นาทีที่แล้ว`

    const hr = Math.floor(min / 60)
    if (hr < 24) return `${hr} ชม.ที่แล้ว`

    return `${Math.floor(hr / 24)} วันที่แล้ว`
}

function rarityFrame(rarity?: string): React.CSSProperties {
    const key = (rarity ?? "").toLowerCase()
    const color = key.includes("secret") ? "#ef5252" : key.includes("mythic") ? "#f08bc6" : key.includes("legend") ? "#edc53d" : key.includes("epic") ? "#9959ec" : key.includes("uncommon") ? "#54c17e" : key.includes("rare") ? "#489fea" : "#8993a5"
    const edge = key.includes("mythic")
        ? "linear-gradient(135deg, #ef628f, #c981ec 30%, #edc53d 56%, #5bd0aa 80%, #ef628f)"
        : `linear-gradient(${color}, ${color})`
    return { borderColor: "transparent", background: `linear-gradient(160deg, #20212d, #10131b) padding-box, ${edge} border-box`, color }

}

/** The game's 12 traits (Data.Traits.info): id -> the name the game shows. */
const TRAITS: Record<string, string> = {
    culling: "Culling", divine: "Divine", ethereal: "Celestial", godspeed: "Godspeed", golden: "Golden", neuroplasticity: "Adept",
    nimble: "Nimble", range: "Range", reaper: "Reaper", sniper: "Sniper", superior: "Superior", unique: "Unique",
}
const TRAIT_ALIAS: Record<string, string> = { adept: "neuroplasticity", celestial: "ethereal" }

function traitKey(trait: string): string | null {
    const key = gameSlug(trait).replace(/-?[123]$/, "")
    const id = TRAIT_ALIAS[key] ?? key
    return TRAITS[id] ? id : null
}

/** "neuroplasticity 2" -> "Adept II"; anything the game does not have -> null. */
function traitName(trait: string): string | null {
    const id = traitKey(trait)
    if (!id) return null
    const tier = Number(trait.match(/([123])\s*$/)?.[1] ?? 1)
    return TRAITS[id] + (tier > 1 ? ` ${"I".repeat(tier)}` : "")
}

/** A team slot reports its traits as one "a, b" string. */
function traitList(value: string | undefined): string[] {
    return (value ?? "").split(",").map((each) => each.trim()).filter((each) => traitKey(each) !== null)
}

function TraitIcon({ trait, className = "" }: { trait: string; className?: string }) {
    const key = traitKey(trait)
    if (!key) return null
    trait = traitName(trait) ?? trait
    const blue = ["nimble", "range", "superior"].includes(key)
    const gold = ["neuroplasticity", "adept", "culling", "godspeed", "sniper"].includes(key)
    const gradient = blue ? "linear-gradient(90deg, #0059ff, #15adff)" : gold ? "linear-gradient(90deg, #ffaa00, #fff23a)" : "linear-gradient(90deg, #ffe533, #e8ff33, #b7ff33, #86ff33, #55ff33, #33ff42, #33ff73, #33ffa3, #33ffd4, #33f9ff, #33c8ff)"
    const file = `${FILES}/trait-${TRAIT_ALIAS[key] ?? key}.png`
    const mask = `url('${file}') center / contain no-repeat`
    return (
        <span role="img" aria-label={trait} title={trait} className={`${className.includes("absolute") ? "" : "relative "}inline-block shrink-0 isolate ${className}`} style={{ mask, WebkitMask: mask }}>
            <span className="absolute inset-0" style={{ background: gradient }} />
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={file} alt="" draggable={false} className="absolute inset-0 h-full w-full object-contain mix-blend-multiply" />
        </span>
    )
}

const RARITIES = ["Secret", "Mythic", "Legendary", "Epic", "Rare", "Uncommon", "Common"]

function rarityColor(rarity?: string): string {
    return rarityFrame(rarity).color as string
}

function rarityRank(rarity?: string): number {
    const index = RARITIES.findIndex((each) => each.toLowerCase() === (rarity ?? "").toLowerCase())
    return index === -1 ? RARITIES.length : index
}

/** Light from below in the rarity's colour, the way the game lights a unit on its pedestal. */
function rarityGlow(rarity: string | undefined, strength = 0.28): string {
    const color = rarityColor(rarity)
    const alpha = Math.round(strength * 255).toString(16).padStart(2, "0")
    return `radial-gradient(120% 75% at 50% 112%, ${color}${alpha}, transparent 70%), linear-gradient(180deg, #0c101a, #080b13)`
}

/** Unit art is a small portrait crop with its own backdrop, so it melts into the tile from the bottom. */
const PORTRAIT_FADE = "linear-gradient(to bottom, black 50%, transparent 96%)"
const STAGE_FADE = "radial-gradient(70% 80% at 50% 40%, black 55%, transparent 100%)"

type BagUnit =NonNullable<AdventuresReportData["inventory"]>[number]
type BagItem = NonNullable<AdventuresReportData["items"]>[number]
type BagEntry = { kind: "unit"; key: string; unit: BagUnit } | { kind: "item"; key: string; item: BagItem }

function entryRarity(entry: BagEntry) {
    return entry.kind === "unit" ? entry.unit.rarity : entry.item.rarity
}

function entryName(entry: BagEntry) {
    return entry.kind === "unit" ? entry.unit.name : entry.item.name
}

function entryImage(entry: BagEntry) {
    return entry.kind === "unit" ? unitImage(entry.unit.name, entry.unit.id) : itemImage(entry.item.name, entry.item.id) || entry.item.image || ""
}

/** One square in the bag: the art on its pedestal, the name under it. */
function BagTile({ entry, selected = false, onSelect }: { entry: BagEntry; selected?: boolean; onSelect?: () => void }) {
    const rarity = entryRarity(entry)
    const color = rarityColor(rarity)
    const unit = entry.kind === "unit" ? entry.unit : null
    const count = entry.kind === "unit" ? entry.unit.count : entry.item.count
    const [broken, setBroken] = React.useState(false)
    const image = entryImage(entry)
    const Tag = onSelect ? "button" : "div"

    return (
        <li className="min-w-0">
            <Tag
                {...(onSelect ? { type: "button" as const, onClick: onSelect, "aria-pressed": selected } : {})}
                title={`${entryName(entry)} · ${rarity ?? (unit ? "Unit" : "ไอเท็ม")}`}
                className="group block w-full text-left cursor-pointer focus-visible:outline-none"
            >
                <div
                    className={`relative aspect-square rounded-lg border overflow-hidden transition-[border-color,box-shadow,transform] duration-200 group-hover:-translate-y-0.5 ${
                        selected ? "border-[var(--ac-accent)] shadow-[0_0_0_1px_var(--ac-accent),0_8px_24px_-12px_var(--ac-accent)]" : "border-[var(--ac-line)] group-hover:border-white/15 group-focus-visible:border-[var(--ac-accent)]"
                    }`}
                    style={{ background: rarityGlow(rarity, selected ? 0.4 : 0.26) }}
                >
                    <span className="absolute inset-x-3 bottom-0 h-px" style={{ background: `linear-gradient(90deg, transparent, ${color}, transparent)` }} />
                    {image && !broken ? (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img
                            src={image}
                            alt=""
                            loading="lazy"
                            draggable={false}
                            onError={() => setBroken(true)}
                            className={`absolute inset-0 h-full w-full transition-transform duration-300 group-hover:scale-[1.05] ${unit ? "object-cover object-top" : "object-contain p-3"}`}
                            style={unit ? { maskImage: PORTRAIT_FADE, WebkitMaskImage: PORTRAIT_FADE } : { imageRendering: "pixelated" }}
                        />
                    ) : (
                        <span className="absolute inset-0 grid place-items-center text-2xl font-medium text-white/15">{entryName(entry).slice(0, 1)}</span>
                    )}
                    {unit?.shiny && <Sparkles className="absolute top-1.5 left-1.5 h-3.5 w-3.5 text-amber-200 drop-shadow" aria-label="Shiny" />}
                    {unit?.equipped && <span className="absolute top-2 right-2 h-1.5 w-1.5 rounded-full bg-[var(--ac-accent)] shadow-[0_0_0_3px_rgba(35,175,220,.18)]" aria-label="อยู่ในทีม" />}
                    {unit?.level ? <span className="absolute bottom-1 left-1.5 text-[9px] tabular-nums text-white/55">Lv {unit.level}</span> : null}
                    {unit?.traits?.[0] && <TraitIcon trait={unit.traits[0]} className="absolute bottom-1 right-1 h-4 w-4 drop-shadow" />}
                    {count > 1 && <span className="absolute top-1 right-1.5 text-[10px] tabular-nums text-white/80" style={unit?.equipped ? { right: "1.25rem", top: "0.3rem" } : undefined}>×{fullNumber(count)}</span>}
                </div>
                <div className={`mt-1.5 truncate text-[11px] leading-tight transition-colors ${selected ? "text-white" : "text-[var(--ac-dim)] group-hover:text-white/85"}`}>{entryName(entry)}</div>
            </Tag>
        </li>
    )
}

/** The selected unit or item, large, with everything the tile had no room for. */
function BagDetail({ entry }: { entry: BagEntry | null }) {
    if (!entry) {
        return (
            <aside className="ac-card p-6 text-center text-sm text-[var(--ac-muted)]">
                <Backpack className="mx-auto mb-3 h-5 w-5 opacity-60" />
                เลือกช่องในกระเป๋าเพื่อดูรายละเอียด
            </aside>
        )
    }

    const rarity = entryRarity(entry)
    const color = rarityColor(rarity)
    const image = entryImage(entry)
    const rows: [string, React.ReactNode][] =
        entry.kind === "unit"
            ? [
                  ["เลเวล", entry.unit.level ? entry.unit.level : "-"],
                  ["จำนวน", `×${fullNumber(entry.unit.count)}`],
                  ["สถานะ", entry.unit.equipped ? <span className="text-[var(--ac-accent)]">อยู่ในทีม</span> : "ในกระเป๋า"],
                  ...(entry.unit.shiny ? ([["Shiny", <span key="s" className="text-amber-200">ใช่</span>]] as [string, React.ReactNode][]) : []),
                  ...(entry.unit.limited ? ([["Limited", "ใช่"]] as [string, React.ReactNode][]) : []),
              ]
            : [
                  ["ประเภท", entry.item.category ?? "ไอเท็ม"],
                  ["จำนวน", `×${fullNumber(entry.item.count)}`],
              ]
    const traits = entry.kind === "unit" ? (entry.unit.traits ?? []).filter((trait) => traitKey(trait) !== null) : []

    return (
        <aside className="ac-card overflow-hidden lg:sticky lg:top-4">
            <AnimatePresence mode="wait" initial={false}>
                <motion.div key={entry.key} initial={{ opacity: 0, y: 6 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: -4 }} transition={{ duration: 0.2, ease: EASE_OUT }}>
                    <div className="relative h-44 sm:h-48 overflow-hidden" style={{ background: rarityGlow(rarity, 0.42) }}>
                        {image && entry.kind === "unit" && (
                            // eslint-disable-next-line @next/next/no-img-element
                            <img src={image} alt="" aria-hidden draggable={false} className="absolute inset-0 h-full w-full object-cover scale-125 blur-2xl opacity-45 saturate-150" />
                        )}
                        {image && (
                            // eslint-disable-next-line @next/next/no-img-element
                            <img
                                src={image}
                                alt={entryName(entry)}
                                draggable={false}
                                onError={(event) => { event.currentTarget.style.display = "none" }}
                                className={`absolute left-1/2 -translate-x-1/2 ${entry.kind === "unit" ? "bottom-0 w-48 h-auto" : "inset-y-8 h-[calc(100%-4rem)] w-auto object-contain drop-shadow-[0_12px_18px_rgba(0,0,0,.55)]"}`}
                                style={entry.kind === "unit" ? { maskImage: `${PORTRAIT_FADE}, ${STAGE_FADE}`, WebkitMaskImage: `${PORTRAIT_FADE}, ${STAGE_FADE}`, maskComposite: "intersect", WebkitMaskComposite: "source-in" } : { imageRendering: "pixelated" }}
                            />
                        )}
                        <span className="absolute inset-x-8 bottom-0 h-px" style={{ background: `linear-gradient(90deg, transparent, ${color}, transparent)` }} />
                    </div>
                    <div className="p-5">
                        <div className="text-[11px] tracking-tight" style={{ color }}>{rarity ?? (entry.kind === "unit" ? "Unit" : "ไอเท็ม")}</div>
                        <h4 className="mt-0.5 text-lg leading-snug tracking-tight">{entryName(entry)}</h4>
                        <dl className="mt-4 pt-4 border-t border-[var(--ac-line)] space-y-2.5">
                            {rows.map(([label, value]) => (
                                <div key={label} className="flex items-baseline justify-between gap-3">
                                    <dt className="text-[13px] text-[var(--ac-dim)]">{label}</dt>
                                    <dd className="text-[13px] tabular-nums">{value}</dd>
                                </div>
                            ))}
                        </dl>
                        {traits.length > 0 && (
                            <div className="mt-4 pt-4 border-t border-[var(--ac-line)]">
                                <div className="mb-2.5 text-[11px] text-[var(--ac-muted)]">Trait</div>
                                <ul className="space-y-2">
                                    {traits.map((trait) => (
                                        <li key={trait} className="flex items-center gap-2.5 text-[13px]">
                                            <TraitIcon trait={trait} className="h-5 w-5" />
                                            {traitName(trait) ?? trait}
                                        </li>
                                    ))}
                                </ul>
                            </div>
                        )}
                    </div>
                </motion.div>
            </AnimatePresence>
        </aside>
    )
}

/**
 * The bag: units and items as squares on their pedestals, grouped by rarity,
 * with the picked one shown large beside them. The rarity strip on top is both
 * the share of each rarity and the filter.
 */
function Bag({ report }: { report: AdventuresReportData }) {
    const [kind, setKind] = React.useState<"units" | "items">("units")
    const [rarity, setRarity] = React.useState<string | null>(null)
    const [query, setQuery] = React.useState("")
    const [picked, setPicked] = React.useState<string | null>(null)

    const units = report.inventory ?? []
    const items = report.items ?? []
    const all: BagEntry[] = React.useMemo(
        () =>
            kind === "units"
                ? units.map((unit, index) => ({ kind: "unit" as const, key: `u${index}-${unit.name}`, unit }))
                : items.map((item, index) => ({ kind: "item" as const, key: `i${index}-${item.name}`, item })),
        [kind, units, items],
    )
    const sorted = React.useMemo(
        () => [...all].sort((a, b) => rarityRank(entryRarity(a)) - rarityRank(entryRarity(b)) || (b.kind === "unit" && a.kind === "unit" ? (b.unit.level ?? 0) - (a.unit.level ?? 0) : 0)),
        [all],
    )
    const needle = query.trim().toLowerCase()
    const shown = sorted.filter((entry) => (!rarity || (entryRarity(entry) ?? "อื่นๆ") === rarity) && (!needle || entryName(entry).toLowerCase().includes(needle)))

    const shares = RARITIES.concat("อื่นๆ")
        .map((name) => ({ name, count: all.filter((entry) => (name === "อื่นๆ" ? rarityRank(entryRarity(entry)) === RARITIES.length : rarityRank(entryRarity(entry)) === RARITIES.indexOf(name))).length }))
        .filter((share) => share.count > 0)
    const groups = rarity || needle ? [{ name: rarity ?? "ผลการค้นหา", list: shown }] : shares.map((share) => ({ name: share.name, list: shown.filter((entry) => (rarityRank(entryRarity(entry)) === RARITIES.length ? "อื่นๆ" : RARITIES[rarityRank(entryRarity(entry))]) === share.name) }))
    const selected = shown.find((entry) => entry.key === picked) ?? shown[0] ?? null

    const copies = units.reduce((sum, unit) => sum + unit.count, 0)
    const summary =
        kind === "units"
            ? [
                  `${fullNumber(report.inventoryCount || copies)} ตัว`,
                  `${units.length} แบบ`,
                  `ในทีม ${units.filter((unit) => unit.equipped).length}`,
                  units.some((unit) => unit.shiny) ? `Shiny ${units.filter((unit) => unit.shiny).length}` : null,
              ]
            : [`${items.length} รายการ`, `${fullNumber(items.reduce((sum, item) => sum + item.count, 0))} ชิ้น`]

    const switchKind = (next: "units" | "items") => {
        setKind(next)
        setRarity(null)
        setQuery("")
        setPicked(null)
    }

    return (
        <div className="space-y-5">
            <div className="flex flex-wrap items-end justify-between gap-x-6 gap-y-3">
                <div className="min-w-0">
                    <div className="flex items-center gap-1" role="tablist" aria-label="ประเภทในกระเป๋า">
                        {([
                            { id: "units" as const, label: "ยูนิต", count: report.inventoryCount || units.length },
                            { id: "items" as const, label: "ไอเท็ม", count: items.length },
                        ]).map((each) => (
                            <button
                                key={each.id}
                                type="button"
                                role="tab"
                                aria-selected={kind === each.id}
                                onClick={() => switchKind(each.id)}
                                className={`relative px-3 py-1.5 rounded-md text-sm cursor-pointer transition-colors ${kind === each.id ? "text-white" : "text-[var(--ac-dim)] hover:text-white hover:bg-[var(--ac-hover)]"}`}
                            >
                                {kind === each.id && <motion.span layoutId="aa-bag-kind" className="absolute inset-0 rounded-md bg-[var(--ac-active)] shadow-[inset_2px_0_0_var(--ac-accent)]" transition={{ type: "spring", stiffness: 520, damping: 40 }} />}
                                <span className="relative">{each.label}</span>
                                <span className="relative ml-2 text-[11px] tabular-nums text-[var(--ac-muted)]">{each.count}</span>
                            </button>
                        ))}
                    </div>
                    <p className="mt-2 pl-3 text-[11px] text-[var(--ac-muted)] tabular-nums">{summary.filter(Boolean).join(" · ")}</p>
                </div>
                <label className="flex w-full sm:w-60 items-center gap-2 rounded-md border border-[var(--ac-line)] bg-white/[0.02] px-3 py-2 transition-colors focus-within:border-[var(--ac-accent)]/60">
                    <Search className="h-3.5 w-3.5 shrink-0 text-[var(--ac-muted)]" />
                    <input
                        aria-label={kind === "units" ? "ค้นหายูนิต" : "ค้นหาไอเท็ม"}
                        value={query}
                        onChange={(event) => setQuery(event.target.value)}
                        placeholder={kind === "units" ? "ค้นหายูนิต" : "ค้นหาไอเท็ม"}
                        className="w-full bg-transparent text-[13px] outline-none placeholder:text-[var(--ac-muted)]"
                    />
                    {query && (
                        <button type="button" onClick={() => setQuery("")} aria-label="ล้างคำค้นหา" className="text-[var(--ac-muted)] hover:text-white cursor-pointer">
                            <X className="h-3.5 w-3.5" />
                        </button>
                    )}
                </label>
            </div>

            {all.length === 0 ? (
                <div className="ac-card py-14 text-center text-sm text-[var(--ac-muted)]">
                    <Backpack className="mx-auto mb-3 h-5 w-5 opacity-60" />
                    {kind === "units" ? "ยังไม่มีข้อมูลกระเป๋า อัปเดต AA.luau แล้วเปิด Website Report" : "ยังไม่มีข้อมูลไอเท็มจากสคริปต์"}
                </div>
            ) : (
                <>
                    <div>
                        <div className="flex h-1.5 overflow-hidden rounded-full bg-white/[0.04]" aria-hidden>
                            {shares.map((share) => (
                                <span
                                    key={share.name}
                                    className="h-full transition-opacity duration-300 first:rounded-l-full last:rounded-r-full [&+span]:ml-[2px]"
                                    style={{ width: `${(share.count / all.length) * 100}%`, background: rarityFrame(share.name === "อื่นๆ" ? undefined : share.name).color, opacity: !rarity || rarity === share.name ? 1 : 0.2 }}
                                />
                            ))}
                        </div>
                        <div className="mt-3 flex flex-wrap items-center gap-x-1 gap-y-1">
                            {[{ name: null as string | null, count: all.length }, ...shares].map((share) => {
                                const active = rarity === share.name
                                return (
                                    <button
                                        key={share.name ?? "all"}
                                        type="button"
                                        aria-pressed={active}
                                        onClick={() => { setRarity(share.name); setPicked(null) }}
                                        className={`inline-flex items-center gap-1.5 rounded-md px-2.5 py-1 text-xs cursor-pointer transition-colors ${active ? "bg-white/[0.06] text-white" : "text-[var(--ac-dim)] hover:text-white hover:bg-white/[0.03]"}`}
                                    >
                                        {share.name && <span className="h-1.5 w-1.5 rounded-full" style={{ background: rarityFrame(share.name === "อื่นๆ" ? undefined : share.name).color }} />}
                                        {share.name ?? "ทั้งหมด"}
                                        <span className="tabular-nums text-[var(--ac-muted)]">{share.count}</span>
                                    </button>
                                )
                            })}
                        </div>
                    </div>

                    <div className="grid lg:grid-cols-[minmax(0,1fr)_18rem] gap-6 items-start">
                        <div className="min-w-0 space-y-6">
                            {shown.length === 0 ? (
                                <p className="py-12 text-center text-sm text-[var(--ac-muted)]">ไม่พบ{kind === "units" ? "ยูนิต" : "ไอเท็ม"}ที่ตรงกับ “{query || rarity}”</p>
                            ) : (
                                groups
                                    .filter((group) => group.list.length > 0)
                                    .map((group) => (
                                        <section key={group.name}>
                                            <div className="mb-3 flex items-center gap-3">
                                                <h4 className="text-xs" style={{ color: RARITIES.includes(group.name) ? rarityColor(group.name) : undefined }}>{group.name}</h4>
                                                <span className="text-[11px] tabular-nums text-[var(--ac-muted)]">{group.list.length}</span>
                                                <span className="h-px flex-1 bg-gradient-to-r from-[var(--ac-line)] to-transparent" />
                                            </div>
                                            <ul className="grid grid-cols-[repeat(auto-fill,minmax(92px,1fr))] gap-x-2.5 gap-y-3">
                                                {group.list.map((entry) => (
                                                    <BagTile key={entry.key} entry={entry} selected={selected?.key === entry.key} onSelect={() => setPicked(entry.key)} />
                                                ))}
                                            </ul>
                                        </section>
                                    ))
                            )}
                        </div>
                        <div className="order-first lg:order-none">
                            <BagDetail entry={selected} />
                        </div>
                    </div>
                </>
            )}
        </div>
    )
}

/** What the page around the report knows about the account, shown down the profile rail. */
export interface AdventuresProfile {
    name: string
    /** "@name", or a note when Hide Name is on */
    handle?: React.ReactNode
    avatarUrl: string | null
    online: boolean
    isKaitan: boolean
    progress: number
    done: boolean
    phase: string | null
    action: string | null
    parts: { key: string; label: string; percent: number; done: boolean }[]
    samples: { time: string; progress: number }[]
    /** label/value pairs for the run details fold */
    run: [string, React.ReactNode][]
    /** start/stop farm, rendered by the page because it owns the request */
    farm?: React.ReactNode
}

function Sparkline({ points }: { points: number[] }) {
    if (points.length < 2) return null

    const width = 100
    const height = 28
    const step = width / (points.length - 1)
    const y = (value: number) => height - (Math.max(0, Math.min(100, value)) / 100) * (height - 2) - 1
    const line = points.map((value, index) => `${index === 0 ? "M" : "L"}${(index * step).toFixed(2)},${y(value).toFixed(2)}`).join(" ")

    return (
        <svg viewBox={`0 0 ${width} ${height}`} preserveAspectRatio="none" className="h-7 w-full overflow-visible" aria-hidden>
            <defs>
                <linearGradient id="aa-spark" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="0%" stopColor="#23afdc" stopOpacity={0.28} />
                    <stop offset="100%" stopColor="#23afdc" stopOpacity={0} />
                </linearGradient>
            </defs>
            <path d={`${line} L${width},${height} L0,${height} Z`} fill="url(#aa-spark)" />
            <path d={line} fill="none" stroke="#23afdc" strokeWidth={1.5} vectorEffect="non-scaling-stroke" strokeLinejoin="round" />
        </svg>
    )
}

/**
 * First thing on the page: whose account, whether it runs, the two buttons
 * the owner comes to press, and the balances it is earning.
 */
function AccountBar({
    report,
    profile,
    controls,
    online,
    onOpenControl,
}: {
    report: AdventuresReportData
    profile: AdventuresProfile
    controls?: { on: number; total: number }
    online: boolean
    onOpenControl: () => void
}) {
    const status = !profile.online ? "ออฟไลน์" : profile.isKaitan && profile.done ? "ครบเป้าแล้ว" : "ออนไลน์"
    const tone = !profile.online ? "bg-white/30" : profile.isKaitan && profile.done ? "bg-[var(--ac-accent)]" : "bg-emerald-400"
    const currencies = (report.currencies ?? []).filter((currency) => currency.value !== 0 || currency.delta !== 0 || ["Gems", "Gold", "Rerolls"].includes(currency.icon))

    return (
        <section className="ac-card overflow-hidden">
            <div className="flex flex-col gap-4 p-5 sm:p-6 lg:flex-row lg:items-center">
                <div className="flex min-w-0 flex-1 items-center gap-4">
                    {profile.avatarUrl ? (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img src={profile.avatarUrl} alt="" className="h-14 w-14 shrink-0 rounded-xl bg-white/5 ring-1 ring-white/10" />
                    ) : (
                        <div className="grid h-14 w-14 shrink-0 place-items-center rounded-xl bg-white/[0.06] ring-1 ring-white/10 text-lg text-white/40">{profile.name.slice(0, 1)}</div>
                    )}
                    <div className="min-w-0">
                        <h2 className="truncate text-xl tracking-tight">{profile.name}</h2>
                        <div className="mt-1 flex flex-wrap items-center gap-x-2 gap-y-0.5 text-xs text-[var(--ac-dim)]">
                            <span className="inline-flex items-center gap-1.5">
                                <span className={`h-1.5 w-1.5 rounded-full ${tone} ${profile.online ? "animate-pulse" : ""}`} />
                                {status}
                            </span>
                            <span className="text-white/15">/</span>
                            <span>{profile.isKaitan ? "ไก่ตัน" : "แบบธรรมดา"}</span>
                            {profile.handle && (
                                <>
                                    <span className="text-white/15">/</span>
                                    <span className="truncate text-[var(--ac-muted)]">{profile.handle}</span>
                                </>
                            )}
                        </div>
                    </div>
                </div>

                <div className="flex flex-col gap-2 sm:flex-row sm:items-stretch lg:shrink-0">
                    {profile.farm}
                    {controls && controls.total > 0 && (
                        <button
                            type="button"
                            onClick={onOpenControl}
                            title={online ? "ตั้งค่าสคริปต์ในเกมจากเว็บ" : "สคริปต์ออฟไลน์อยู่ ดูได้อย่างเดียว"}
                            className="flex items-center justify-center gap-2.5 rounded-lg bg-white px-4 py-2.5 text-sm font-medium text-[#070a12] transition-colors hover:bg-white/85 cursor-pointer"
                        >
                            <SlidersHorizontal className="h-4 w-4" />
                            Scripts Control
                            <span className="border-l border-black/15 pl-2.5 text-[11px] font-normal tabular-nums text-black/55">{online ? `เปิดอยู่ ${controls.on}` : "ดูอย่างเดียว"}</span>
                        </button>
                    )}
                </div>
            </div>

            {currencies.length > 0 && (
                <dl className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-4 border-t border-[var(--ac-line)] bg-white/[0.012]">
                    {currencies.map((currency) => (
                        <div key={currency.icon} className="flex min-w-0 items-center gap-3 px-4 sm:px-6 py-4 sm:[&:not(:last-child)]:border-r border-[var(--ac-line)]">
                            <GameIcon game={GAME} icon={currency.icon} label={currency.label} size={28} />
                            <div className="min-w-0">
                                <dt className="truncate text-[11px] text-[var(--ac-muted)]">{currency.label}</dt>
                                <dd className="flex flex-wrap items-baseline gap-x-2">
                                    <span className="text-base sm:text-lg tabular-nums tracking-tight">{fullNumber(currency.value)}</span>
                                    {currency.delta !== 0 && (
                                        <span className={`text-[11px] tabular-nums ${currency.delta > 0 ? "text-emerald-300/85" : "text-rose-300/85"}`}>
                                            {currency.delta > 0 ? "+" : "-"}
                                            {shortNumber(Math.abs(currency.delta))}
                                        </span>
                                    )}
                                </dd>
                            </div>
                        </div>
                    ))}
                </dl>
            )}
        </section>
    )
}

function InfoBlock({ title, note, bare = false, className = "", children }: { title: string; note?: React.ReactNode; bare?: boolean; className?: string; children: React.ReactNode }) {
    return (
        <section className={`${bare ? "" : "ac-card "}p-5 sm:p-6 ${className}`}>
            <div className="mb-3.5 flex items-baseline justify-between gap-3">
                <h3 className="text-[13px]">{title}</h3>
                {note && <span className="text-[11px] tabular-nums text-[var(--ac-muted)]">{note}</span>}
            </div>
            {children}
        </section>
    )
}

/** Below the fold: the order's progress, how the session went, and the run's plumbing. */
function MoreInfo({ report, profile }: { report: AdventuresReportData; profile: AdventuresProfile }) {
    const session = report.session
    const hours = Math.max((session?.runtime ?? 0) / 3600, 1 / 60)
    const rate = session && session.matches > 0 ? Math.round((session.wins / session.matches) * 100) : null
    const earning = (report.currencies ?? []).filter((currency) => currency.delta > 0)
    const stats: [string, React.ReactNode, React.ReactNode?][] = [
        ["อัตราชนะ", rate === null ? "-" : `${rate}%`, session && session.matches > 0 ? `${session.wins}/${session.matches}` : undefined],
        ["เวลาเล่น", formatUptime(session?.runtime ?? 0)],
        ["เวฟไกลสุด", session?.bestWave ?? 0],
        ["ดาเมจรวม", shortNumber(session?.damage)],
    ]

    return (
        <div className="grid gap-5 lg:grid-cols-[minmax(0,1fr)_20rem]">
            <div className={`ac-card grid divide-y divide-[var(--ac-line)] ${profile.isKaitan ? "md:grid-cols-2 md:divide-y-0 md:divide-x" : ""}`}>
            {profile.isKaitan && (
                <InfoBlock bare title="ความคืบหน้าออเดอร์" note={profile.done ? "ครบแล้ว" : undefined}>
                    <div className="flex items-end justify-between gap-3">
                        <div className="text-3xl leading-none tabular-nums tracking-tight">
                            {Math.round(profile.progress)}
                            <span className="text-base text-[var(--ac-muted)]">%</span>
                        </div>
                        <div className="w-28 pb-0.5">
                            <Sparkline points={profile.samples.map((sample) => sample.progress)} />
                        </div>
                    </div>
                    <div className="mt-3">
                        <ProgressBar value={profile.progress} height={4} />
                    </div>
                    {profile.parts.length > 1 && (
                        <ul className="mt-3 space-y-1.5">
                            {profile.parts.map((part) => (
                                <li key={part.key} className="flex items-baseline justify-between gap-3 text-[12px]">
                                    <span className={`truncate ${part.done ? "text-[var(--ac-muted)] line-through" : "text-[var(--ac-dim)]"}`}>{part.label}</span>
                                    <span className="tabular-nums">{part.percent}%</span>
                                </li>
                            ))}
                        </ul>
                    )}
                    {(profile.phase || profile.action) && (
                        <p className="mt-3 text-[12px] leading-relaxed text-[var(--ac-dim)]">
                            <span className="text-white">{profile.phase ?? "-"}</span>
                            {profile.action && <span className="text-[var(--ac-muted)]"> · {profile.action}</span>}
                        </p>
                    )}
                </InfoBlock>
            )}

            <InfoBlock bare title="เซสชันนี้">
                <dl className={`grid grid-cols-2 gap-x-4 gap-y-3.5 ${profile.isKaitan ? "" : "sm:grid-cols-4"}`}>
                    {stats.map(([label, value, note]) => (
                        <div key={label} className="min-w-0">
                            <dt className="text-[11px] text-[var(--ac-muted)]">{label}</dt>
                            <dd className="mt-0.5 text-[15px] tabular-nums tracking-tight">
                                {value}
                                {note && <span className="ml-1.5 text-[11px] text-[var(--ac-muted)]">{note}</span>}
                            </dd>
                        </div>
                    ))}
                </dl>
                {earning.length > 0 && (
                    <div className="mt-3.5 flex flex-wrap gap-x-4 gap-y-1 border-t border-[var(--ac-line)] pt-3 text-[11px] text-[var(--ac-muted)] tabular-nums">
                        {earning.map((currency) => (
                            <span key={currency.icon}>
                                {currency.label} <span className="text-white/80">{shortNumber(currency.delta / hours)}</span>/ชม.
                            </span>
                        ))}
                    </div>
                )}
                {(report.active ?? []).length > 0 && (
                    <ul className="mt-3.5 space-y-1.5 border-t border-[var(--ac-line)] pt-3">
                        {(report.active ?? []).map((each) => (
                            <li key={each} className="flex items-center gap-2 text-[12px] text-[var(--ac-dim)]">
                                <span className="h-1 w-1 rounded-full bg-[var(--ac-accent)]" />
                                {each}
                            </li>
                        ))}
                    </ul>
                )}
            </InfoBlock>
            </div>

            {profile.run.length > 0 && (
                <InfoBlock title="รายละเอียดการรัน" className="h-full">
                    <dl className="space-y-2">
                        {profile.run.map(([label, value]) => (
                            <div key={label} className="flex items-baseline justify-between gap-3 text-[12px]">
                                <dt className="text-[var(--ac-muted)]">{label}</dt>
                                <dd className="min-w-0 truncate text-right tabular-nums text-[var(--ac-dim)]">{value}</dd>
                            </div>
                        ))}
                    </dl>
                </InfoBlock>
            )}
        </div>
    )
}

/** Where the account is right now: the map, the wave, the team, and in a match what the field is doing. */
function LiveMatch({ report }: { report: AdventuresReportData }) {
    const where = report.location
    const inMatch = where?.inMatch === true
    const wave = where?.wave ?? 0
    const waves = where?.waves ?? 0
    const detail = [where?.mode, where?.difficulty, where?.event ? "Event" : null].filter(Boolean).join(" · ")
    const team = report.team ?? []

    const field: (NonNullable<AdventuresReportData["field"]>[number] & { copies: number })[] = []
    for (const unit of report.field ?? []) {
        const same = field.find((row) => row.name === unit.name && row.level === unit.level && row.dps === unit.dps)
        if (same) same.copies++
        else field.push({ ...unit, copies: 1 })
    }
    const top = Math.max(1, ...field.map((unit) => unit.dps))

    return (
        <section className="ac-card overflow-hidden">
            <div className="relative min-h-[13rem] sm:min-h-[14.5rem]">
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img
                    key={where?.map ?? "lobby"}
                    src={inMatch ? mapImage(where?.map) : COVER}
                    alt=""
                    draggable={false}
                    className="absolute inset-0 h-full w-full object-cover opacity-70"
                    onError={inMatch ? mapImageFallback(gameSlug(where?.map), COVER) : mapImageFallback("")}
                />
                <div className="absolute inset-0 bg-[linear-gradient(90deg,rgba(7,10,18,.92),rgba(7,10,18,.55)_55%,rgba(7,10,18,.2))]" />
                <div className="absolute inset-x-0 bottom-0 h-24 bg-gradient-to-t from-[#070a12] to-transparent" />

                <div className="relative flex h-full min-h-[13rem] sm:min-h-[14.5rem] flex-col justify-between gap-5 p-5 sm:p-6">
                    <div className="flex items-start justify-between gap-4">
                        <div className="min-w-0">
                            <div className="flex items-center gap-2 text-[11px] text-white/70">
                                <span className={`h-1.5 w-1.5 rounded-full ${inMatch ? "bg-emerald-400 animate-pulse" : "bg-white/40"}`} />
                                {inMatch ? "อยู่ในแมตช์" : "อยู่ใน Lobby"}
                            </div>
                            <h2 className="mt-1.5 truncate text-2xl sm:text-[28px] leading-tight tracking-tight">{inMatch ? where?.map : GAME}</h2>
                            {inMatch && detail && <div className="mt-0.5 text-[13px] text-white/65">{detail}</div>}
                        </div>
                        {inMatch && (
                            <div className="shrink-0 text-right">
                                <div className="text-[11px] text-white/60">เวฟ</div>
                                <div className="text-4xl leading-none tabular-nums tracking-tight">
                                    {wave}
                                    {waves > 0 && <span className="text-lg text-white/45">/{waves}</span>}
                                </div>
                            </div>
                        )}
                    </div>

                    {team.length > 0 && (
                        <ul className="flex flex-wrap gap-2" aria-label="ทีมที่ใช้">
                            {team.map((unit) => (
                                <li
                                    key={unit.slot}
                                    title={[unit.name, unit.rarity ?? "Unit", ...traitList(unit.trait).map((trait) => traitName(trait))].join(" · ")}
                                    className="relative h-14 w-14 sm:h-[60px] sm:w-[60px] overflow-hidden rounded-lg border bg-black/40"
                                    style={{ borderColor: `${rarityColor(unit.rarity)}aa`, background: rarityGlow(unit.rarity, 0.35) }}
                                >
                                    {/* eslint-disable-next-line @next/next/no-img-element */}
                                    <img src={unitImage(unit.name, unit.id) || unit.image} alt={unit.name} className="h-full w-full object-cover object-top" style={{ maskImage: PORTRAIT_FADE, WebkitMaskImage: PORTRAIT_FADE }} onError={(event) => { if (unit.image && event.currentTarget.getAttribute("src") !== unit.image) event.currentTarget.src = unit.image; else event.currentTarget.style.display = "none" }} />
                                    {traitList(unit.trait)[0] && <TraitIcon trait={traitList(unit.trait)[0]} className="absolute top-1 left-1 h-3.5 w-3.5 drop-shadow" />}
                                    <span className="absolute bottom-0.5 left-1 text-[9px] tabular-nums text-white/80">{unit.level ? `Lv ${unit.level}` : ""}</span>
                                </li>
                            ))}
                        </ul>
                    )}
                </div>
            </div>
            {inMatch && waves > 0 && <ProgressBar value={(wave / waves) * 100} height={2} />}

            {inMatch && (
                <div className="grid gap-5 p-5 sm:p-6 md:grid-cols-[11rem_minmax(0,1fr)]">
                    <dl className="grid grid-cols-3 md:grid-cols-1 gap-4 md:border-r md:border-[var(--ac-line)] md:pr-5">
                        <div>
                            <dt className="text-[11px] text-[var(--ac-muted)]">DPS รวม</dt>
                            <dd className="mt-0.5 text-2xl leading-tight tabular-nums tracking-tight">{shortNumber(where?.dps)}</dd>
                        </div>
                        <div>
                            <dt className="text-[11px] text-[var(--ac-muted)]">ตัวในสนาม</dt>
                            <dd className="mt-0.5 text-[15px] tabular-nums">{where?.count ?? 0}</dd>
                        </div>
                        <div>
                            <dt className="text-[11px] text-[var(--ac-muted)]">เงินในแมตช์</dt>
                            <dd className="mt-0.5 text-[15px] tabular-nums">{fullNumber(where?.money)}</dd>
                        </div>
                    </dl>
                    {field.length === 0 ? (
                        <p className="self-center text-sm text-[var(--ac-muted)]">ยังไม่มีตัวในสนาม</p>
                    ) : (
                        <ul className="space-y-2.5 self-center">
                            {field.map((unit, index) => (
                                <li key={index} className="grid grid-cols-[minmax(0,10rem)_minmax(0,1fr)_3.5rem] items-center gap-3">
                                    <span className="truncate text-[13px]">
                                        {unit.name}
                                        {unit.copies > 1 && <span className="text-[var(--ac-muted)]"> ×{unit.copies}</span>}
                                    </span>
                                    <ProgressBar value={(unit.dps / top) * 100} height={3} />
                                    <span className="text-right text-[13px] tabular-nums" title={`${fullNumber(unit.dps)} DPS · Lv ${unit.level}/${unit.max}`}>
                                        {unit.dps > 0 ? shortNumber(unit.dps) : "-"}
                                    </span>
                                </li>
                            ))}
                        </ul>
                    )}
                </div>
            )}
        </section>
    )
}

/** The finished matches: a strip of results to read the streak at once, then each match on its map. */
function Matches({ report }: { report: AdventuresReportData }) {
    const recent = report.recent ?? []

    if (recent.length === 0) {
        return <Empty icon={Swords} text="ยังไม่จบแมตช์ในรอบนี้" />
    }

    const wins = recent.filter((match) => match.won).length
    const average = recent.reduce((sum, match) => sum + match.time, 0) / recent.length

    return (
        <section className="ac-card">
            <div className="flex flex-wrap items-center justify-between gap-x-6 gap-y-3 px-5 sm:px-6 py-4 border-b border-[var(--ac-line)]">
                <div className="flex items-center gap-1" aria-label="ผลแมตช์ล่าสุด เก่าไปใหม่">
                    {[...recent].reverse().map((match, index) => (
                        <span key={index} title={`${match.left ? `ออกที่เวฟ ${match.wave}` : match.won ? "ชนะ" : "แพ้"} · ${match.map}`} className={`h-4 w-1.5 rounded-full ${match.left ? "bg-sky-400/80" : match.won ? "bg-emerald-400/80" : "bg-rose-400/80"}`} />
                    ))}
                </div>
                <div className="text-[12px] text-[var(--ac-dim)] tabular-nums">
                    ชนะ <span className="text-white">{wins}</span> จาก {recent.length}
                    <span className="mx-2 text-white/15">/</span>
                    เฉลี่ย <span className="text-white">{clock(average)}</span> ต่อแมตช์
                </div>
            </div>
            <ol className="divide-y divide-[var(--ac-line)]">
                {recent.map((match, index) => (
                    <li key={`${index}-${match.map}-${match.at}`} className="flex gap-4 px-5 sm:px-6 py-4 transition-colors hover:bg-white/[0.015]">
                        <div className="relative h-16 w-24 sm:w-28 shrink-0 overflow-hidden rounded-md bg-white/5">
                            {/* eslint-disable-next-line @next/next/no-img-element */}
                            <img src={mapImage(match.map)} alt="" loading="lazy" draggable={false} className="h-full w-full object-cover" onError={mapImageFallback(gameSlug(match.map), COVER)} />
                            <span className={`absolute inset-y-0 left-0 w-0.5 ${match.left ? "bg-sky-400" : match.won ? "bg-emerald-400" : "bg-rose-400"}`} />
                        </div>
                        <div className="min-w-0 flex-1">
                            <div className="flex items-baseline justify-between gap-3">
                                <div className="min-w-0 truncate text-sm">
                                    <span className={match.left ? "text-sky-300" : match.won ? "text-emerald-300" : "text-rose-300"}>{match.left ? `ออกที่เวฟ ${match.wave}` : match.won ? "ชนะ" : "แพ้"}</span>
                                    <span className="mx-1.5 text-white/20">·</span>
                                    {match.map}
                                    {match.first && <span className="ml-2 text-[11px] text-amber-200/90">ครั้งแรก</span>}
                                </div>
                                <span className="shrink-0 text-[11px] text-[var(--ac-muted)]">{ago(match.at)}</span>
                            </div>
                            <div className="mt-0.5 truncate text-[12px] text-[var(--ac-muted)]">
                                {[match.mode, match.title, match.difficulty].filter(Boolean).join(" · ")} · เวฟ {match.wave}
                                {match.waves > 0 ? `/${match.waves}` : ""} · {clock(match.time)}
                            </div>
                            <div className="mt-2 flex flex-wrap items-center gap-x-4 gap-y-1 text-[12px] tabular-nums">
                                {match.gems > 0 && <Reward icon="Gems" value={match.gems} />}
                                {match.gold > 0 && <Reward icon="Gold" value={match.gold} />}
                                {match.coins > 0 && <span className="text-[var(--ac-dim)]">{fullNumber(match.coins)} coins</span>}
                                {match.damage > 0 && <span className="text-[var(--ac-muted)]">DMG {shortNumber(match.damage)}</span>}
                                {match.kills > 0 && <span className="text-[var(--ac-muted)]">{fullNumber(match.kills)} kills</span>}
                            </div>
                        </div>
                    </li>
                ))}
            </ol>
        </section>
    )
}

function Reward({ icon, value }: { icon: string; value: number }) {
    return (
        <span className="inline-flex items-center gap-1.5 text-white/90">
            <GameIcon game={GAME} icon={icon} label={icon} size={16} />+{fullNumber(value)}
        </span>
    )
}

function Empty({ icon: Icon, text }: { icon: React.ComponentType<{ className?: string }>; text: string }) {
    return (
        <div className="ac-card py-14 text-center text-sm text-[var(--ac-muted)]">
            <Icon className="mx-auto mb-3 h-5 w-5 opacity-60" />
            {text}
        </div>
    )
}

/** Everything the session has picked up, drawn the same way as the bag. */
function Loot({ report }: { report: AdventuresReportData }) {
    const units = report.units ?? []
    const drops = report.drops ?? []

    if (units.length === 0 && drops.length === 0) {
        return <Empty icon={Gift} text="ยังไม่มีของดรอปในเซสชันนี้" />
    }

    const entries: BagEntry[] = [
        ...units.map((unit, index) => ({ kind: "unit" as const, key: `lu${index}`, unit: { ...unit, count: 1 } })),
        ...drops.map((drop, index) => ({ kind: "item" as const, key: `ld${index}`, item: { name: drop.label, count: drop.count } })),
    ]

    return (
        <section className="ac-card p-5 sm:p-6">
            <div className="mb-4 flex items-baseline justify-between gap-3">
                <h3 className="text-sm">ของที่ได้ในเซสชันนี้</h3>
                <span className="text-[11px] tabular-nums text-[var(--ac-muted)]">
                    {units.length > 0 && `ยูนิต ${units.length} · `}ไอเท็ม {drops.length}
                </span>
            </div>
            <ul className="grid grid-cols-[repeat(auto-fill,minmax(92px,1fr))] gap-x-2.5 gap-y-3">
                {entries.map((entry) => (
                    <BagTile key={entry.key} entry={entry} />
                ))}
            </ul>
        </section>
    )
}

type AdventuresTab = "matches" | "loot" | "bag" | "hologram"

export function AdventuresReport({
    report,
    profile,
    hologram,
    controls,
    robloxId,
    online,
    onOpenControl,
    onRefresh,
    footer,
}: {
    report: AdventuresReportData
    profile: AdventuresProfile
    hologram?: HologramData
    controls?: { on: number; total: number }
    robloxId: string
    online: boolean
    onOpenControl: () => void
    onRefresh: () => void
    footer?: React.ReactNode
}) {
    const [tab, setTab] = React.useState<AdventuresTab>("matches")
    const tabs: { id: AdventuresTab; label: string; icon: React.ComponentType<{ className?: string }>; count?: number }[] = [
        { id: "matches", label: "แมตช์", icon: Swords, count: report.recent?.length ?? 0 },
        { id: "loot", label: "ของที่ได้", icon: Gift, count: (report.drops?.length ?? 0) + (report.units?.length ?? 0) },
        { id: "bag", label: "กระเป๋า", icon: Backpack, count: report.inventoryCount || report.inventory?.length || 0 },
        ...(hologram ? [{ id: "hologram" as const, label: "Hologram", icon: MapIcon }] : []),
    ]

    return (
        <div className="space-y-5">
            <AccountBar report={report} profile={profile} controls={controls} online={online} onOpenControl={onOpenControl} />

            <div className="min-w-0 space-y-5">
                <LiveMatch report={report} />

                <div className="flex items-center gap-1 overflow-x-auto border-b border-[var(--ac-line)]" role="tablist">
                    {tabs.map((each) => {
                        const active = tab === each.id
                        return (
                            <button
                                key={each.id}
                                type="button"
                                role="tab"
                                aria-selected={active}
                                onClick={() => setTab(each.id)}
                                className={`relative inline-flex shrink-0 items-center gap-2 px-3.5 py-3 text-sm cursor-pointer transition-colors ${active ? "text-white" : "text-[var(--ac-dim)] hover:text-white"}`}
                            >
                                <each.icon className={`h-4 w-4 ${active ? "text-[var(--ac-accent)]" : ""}`} />
                                {each.label}
                                {each.count !== undefined && <span className="text-[11px] tabular-nums text-[var(--ac-muted)]">{fullNumber(each.count)}</span>}
                                {active && <motion.span layoutId="aa-tab" className="absolute inset-x-2 -bottom-px h-0.5 rounded-full bg-[var(--ac-accent)]" transition={{ type: "spring", stiffness: 520, damping: 40 }} />}
                            </button>
                        )
                    })}
                </div>

                {tab === "hologram" && hologram ? (
                    <HologramEditor data={hologram} robloxId={robloxId} online={online} onRefresh={onRefresh} />
                ) : tab === "bag" ? (
                    <Bag report={report} />
                ) : tab === "loot" ? (
                    <Loot report={report} />
                ) : (
                    <Matches report={report} />
                )}
            </div>

            <MoreInfo report={report} profile={profile} />
            {footer && <div className="flex justify-end">{footer}</div>}
        </div>
    )
}
