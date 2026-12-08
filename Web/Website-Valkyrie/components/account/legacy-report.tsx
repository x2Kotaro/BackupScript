"use client"

import React from "react"
import { Backpack, CalendarDays, Crosshair, Gift, ListOrdered, Search, Skull, SlidersHorizontal, Swords, X } from "lucide-react"
import { AnimatePresence, motion } from "motion/react"
import { EASE_OUT } from "@/lib/motion"
import { ProgressBar, formatUptime } from "@/components/account/bits"
import { fullNumber, shortNumber } from "@/components/account/game-report"
import type { AdventuresProfile } from "@/components/account/adventures-report"
import { KL_TIER_COLORS, klItemImage } from "@/lib/kl-item-images"

/**
 * King Legacy's page, from `state.Legacy` (Hub/Scripts/KingLegacy.lua Site block): what the hub is doing right now
 * on the sea's picture, then tabs for the loot of each day and the whole bag. Same look as the Anime Adventures page.
 * Item art: /public/games/king-legacy/i-<asset id>.webp, picked by lib/kl-item-images.ts.
 */

type Category = "Sword" | "Fruit" | "Accessory" | "Material" | "Fish" | "Collectible"

interface BagRow {
    cat: Category
    id: string
    name: string
    tier?: string
    count: number
    equipped?: boolean
    stored?: boolean
    upgrade?: number
    enchant?: string
}

/** Auto Get Items: the item being hunted right now (Site.ItemNow in the hub). */
export interface LegacyItemNow {
    name: string
    group?: string
    status?: string
    step?: string
    /** nothing the hub can do for it right now (step by hand, blocked) */
    idle?: boolean
    needs: { name: string; have: number; need: number }[]
    missing: { name: string; auto: boolean }[]
    next: string[]
    art?: { cat: "Sword" | "Accessory"; id: string }
}

export interface LegacyReportData {
    now?: {
        key?: string
        running: boolean
        name: string
        info?: string
        page?: string
        target?: string
        hp?: number
        quest?: string
        questDone?: number
        questNeed?: number
        questMob?: string
        queue?: { name: string; on: boolean; now: boolean }[]
        item?: LegacyItemNow
    }
    player?: {
        level: number
        exp: number
        need: number
        sea: number
        seaName?: string
        race?: string
        fruit?: string
        fruitId?: string
        style?: string
        sword?: string
        accessory?: string
        title?: string
        crew?: string
        stats?: { melee: number; defense: number; sword: number; fruit: number; points: number }
        pvp?: boolean
        armament?: boolean
        conqueror?: boolean
    }
    currencies?: { icon: string; label: string; value: number; delta: number }[]
    days?: { date: string; beli: number; gems: number; levels: number; bounty: number; chests: number; items: Omit<BagRow, "equipped" | "stored" | "upgrade" | "enchant">[] }[]
    bag?: BagRow[]
    session?: { runtime: number }
}

export function hasLegacy(state: Record<string, any> | undefined): boolean {
    return !!state && typeof state.Legacy === "object" && state.Legacy !== null
}

const FILES = "/games/king-legacy"
const TIERS = ["Divine", "Limited", "Exclusive", "Exotic", "Mythical", "Legendary", "Epic", "Rare", "Uncommon", "Common", "Collectible"]
const CATEGORIES: { id: Category | "all"; label: string }[] = [
    { id: "all", label: "ทั้งหมด" },
    { id: "Sword", label: "ดาบ" },
    { id: "Fruit", label: "ผลปีศาจ" },
    { id: "Accessory", label: "Accessory" },
    { id: "Material", label: "วัตถุดิบ" },
    { id: "Fish", label: "ปลา" },
    { id: "Collectible", label: "Collectible" },
]
const CATEGORY_NAME: Record<Category, string> = { Sword: "ดาบ", Fruit: "ผลปีศาจ", Accessory: "Accessory", Material: "วัตถุดิบ", Fish: "ปลา", Collectible: "Collectible" }

function tierColor(tier?: string): string {
    return (tier && KL_TIER_COLORS[tier]) || "#8993a5"
}

function tierRank(tier?: string): number {
    const index = TIERS.indexOf(tier ?? "")
    return index === -1 ? TIERS.length : index
}

/** Light from below in the tier's colour, the way the game backs an item slot. */
function tierGlow(tier: string | undefined, strength = 0.26): string {
    const alpha = Math.round(strength * 255).toString(16).padStart(2, "0")
    return `radial-gradient(120% 75% at 50% 112%, ${tierColor(tier)}${alpha}, transparent 70%), linear-gradient(180deg, #0c101a, #080b13)`
}

function dayLabel(date: string): string {
    const today = new Date()
    const key = (d: Date) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`
    if (date === key(today)) return "วันนี้"
    const yesterday = new Date(today)
    yesterday.setDate(today.getDate() - 1)
    if (date === key(yesterday)) return "เมื่อวาน"
    const parsed = new Date(`${date}T00:00:00`)
    return Number.isNaN(parsed.getTime()) ? date : parsed.toLocaleDateString("th-TH", { day: "numeric", month: "short" })
}

function CurrencyIcon({ icon, size = 28 }: { icon: string; size?: number }) {
    const [broken, setBroken] = React.useState(false)
    if (icon === "Bounty" || broken) {
        return (
            <span className="grid shrink-0 place-items-center rounded-md bg-rose-400/10 text-rose-300" style={{ width: size, height: size }} aria-hidden>
                <Skull style={{ width: size * 0.58, height: size * 0.58 }} />
            </span>
        )
    }
    // eslint-disable-next-line @next/next/no-img-element
    return <img src={`${FILES}/${icon}.png`} alt="" width={size} height={size} className="shrink-0 object-contain" onError={() => setBroken(true)} />
}

function ItemArt({ row, className = "" }: { row: Pick<BagRow, "cat" | "id" | "name">; className?: string }) {
    const [broken, setBroken] = React.useState(false)
    const src = klItemImage(row.cat, row.id)
    if (!src || broken) {
        return <span className={`grid place-items-center text-2xl font-medium text-white/15 ${className}`}>{row.name.slice(0, 1)}</span>
    }
    // eslint-disable-next-line @next/next/no-img-element
    return <img src={src} alt="" loading="lazy" draggable={false} onError={() => setBroken(true)} className={`object-contain ${className}`} />
}

function Tile({ row, selected = false, onSelect }: { row: BagRow; selected?: boolean; onSelect?: () => void }) {
    const color = tierColor(row.tier)
    const Tag = onSelect ? "button" : "div"
    return (
        <li className="min-w-0">
            <Tag
                {...(onSelect ? { type: "button" as const, onClick: onSelect, "aria-pressed": selected } : {})}
                title={`${row.name} · ${row.tier ?? CATEGORY_NAME[row.cat]}`}
                className="group block w-full text-left cursor-pointer focus-visible:outline-none"
            >
                <div
                    className={`relative aspect-square rounded-lg border overflow-hidden transition-[border-color,box-shadow,transform] duration-200 group-hover:-translate-y-0.5 ${
                        selected ? "border-[var(--ac-accent)] shadow-[0_0_0_1px_var(--ac-accent),0_8px_24px_-12px_var(--ac-accent)]" : "border-[var(--ac-line)] group-hover:border-white/15"
                    }`}
                    style={{ background: tierGlow(row.tier, selected ? 0.4 : 0.26) }}
                >
                    <span className="absolute inset-x-3 bottom-0 h-px" style={{ background: `linear-gradient(90deg, transparent, ${color}, transparent)` }} />
                    <ItemArt row={row} className="absolute inset-0 h-full w-full p-2.5 transition-transform duration-300 group-hover:scale-[1.06]" />
                    {row.equipped && <span className="absolute top-2 left-2 h-1.5 w-1.5 rounded-full bg-[var(--ac-accent)] shadow-[0_0_0_3px_rgba(35,175,220,.18)]" aria-label="ใส่อยู่" />}
                    {row.upgrade ? <span className="absolute bottom-1 left-1.5 text-[9px] tabular-nums text-white/60">+{row.upgrade}</span> : null}
                    {row.count > 1 && <span className="absolute top-1 right-1.5 text-[10px] tabular-nums text-white/85">×{shortNumber(row.count)}</span>}
                </div>
                <div className={`mt-1.5 truncate text-[11px] leading-tight transition-colors ${selected ? "text-white" : "text-[var(--ac-dim)] group-hover:text-white/85"}`}>{row.name}</div>
            </Tag>
        </li>
    )
}

function Detail({ row }: { row: BagRow | null }) {
    if (!row) {
        return (
            <aside className="ac-card p-6 text-center text-sm text-[var(--ac-muted)]">
                <Backpack className="mx-auto mb-3 h-5 w-5 opacity-60" />
                เลือกช่องในกระเป๋าเพื่อดูรายละเอียด
            </aside>
        )
    }
    const color = tierColor(row.tier)
    const rows: [string, React.ReactNode][] = [
        ["ประเภท", CATEGORY_NAME[row.cat]],
        ["จำนวน", `×${fullNumber(row.count)}`],
        ...(row.equipped ? ([["สถานะ", <span key="e" className="text-[var(--ac-accent)]">ใส่อยู่</span>]] as [string, React.ReactNode][]) : []),
        ...(row.stored ? ([["ที่เก็บ", "คลังผลปีศาจ"]] as [string, React.ReactNode][]) : []),
        ...(row.upgrade ? ([["อัปเกรด", `ขั้น ${row.upgrade}`]] as [string, React.ReactNode][]) : []),
        ...(row.enchant ? ([["Enchant", row.enchant]] as [string, React.ReactNode][]) : []),
    ]
    return (
        <aside className="ac-card overflow-hidden lg:sticky lg:top-4">
            <AnimatePresence mode="wait" initial={false}>
                <motion.div key={`${row.cat}|${row.id}`} initial={{ opacity: 0, y: 6 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: -4 }} transition={{ duration: 0.2, ease: EASE_OUT }}>
                    <div className="relative h-44 overflow-hidden" style={{ background: tierGlow(row.tier, 0.42) }}>
                        <ItemArt row={row} className="absolute inset-0 m-auto h-32 w-32 drop-shadow-[0_12px_18px_rgba(0,0,0,.55)]" />
                        <span className="absolute inset-x-8 bottom-0 h-px" style={{ background: `linear-gradient(90deg, transparent, ${color}, transparent)` }} />
                    </div>
                    <div className="p-5">
                        <div className="text-[11px] tracking-tight" style={{ color }}>{row.tier ?? CATEGORY_NAME[row.cat]}</div>
                        <h4 className="mt-0.5 text-lg leading-snug tracking-tight">{row.name}</h4>
                        <dl className="mt-4 pt-4 border-t border-[var(--ac-line)] space-y-2.5">
                            {rows.map(([label, value]) => (
                                <div key={label} className="flex items-baseline justify-between gap-3">
                                    <dt className="text-[13px] text-[var(--ac-dim)]">{label}</dt>
                                    <dd className="text-[13px] tabular-nums text-right">{value}</dd>
                                </div>
                            ))}
                        </dl>
                    </div>
                </motion.div>
            </AnimatePresence>
        </aside>
    )
}

function SearchBox({ value, onChange, placeholder }: { value: string; onChange: (value: string) => void; placeholder: string }) {
    return (
        <label className="flex w-full sm:w-60 items-center gap-2 rounded-md border border-[var(--ac-line)] bg-white/[0.02] px-3 py-2 transition-colors focus-within:border-[var(--ac-accent)]/60">
            <Search className="h-3.5 w-3.5 shrink-0 text-[var(--ac-muted)]" />
            <input aria-label={placeholder} value={value} onChange={(event) => onChange(event.target.value)} placeholder={placeholder} className="w-full bg-transparent text-[13px] outline-none placeholder:text-[var(--ac-muted)]" />
            {value && (
                <button type="button" onClick={() => onChange("")} aria-label="ล้างคำค้นหา" className="text-[var(--ac-muted)] hover:text-white cursor-pointer">
                    <X className="h-3.5 w-3.5" />
                </button>
            )}
        </label>
    )
}

/** The bag: every sword, fruit, accessory, material, fish and collectible, by category then tier. */
function Bag({ report }: { report: LegacyReportData }) {
    const [category, setCategory] = React.useState<Category | "all">("all")
    const [query, setQuery] = React.useState("")
    const [picked, setPicked] = React.useState<string | null>(null)
    const bag = React.useMemo(() => report.bag ?? [], [report.bag])
    const needle = query.trim().toLowerCase()
    const shown = bag
        .filter((row) => (category === "all" || row.cat === category) && (!needle || row.name.toLowerCase().includes(needle)))
        .sort((a, b) => tierRank(a.tier) - tierRank(b.tier) || Number(!!b.equipped) - Number(!!a.equipped) || a.name.localeCompare(b.name))
    const counts = Object.fromEntries(CATEGORIES.map((each) => [each.id, each.id === "all" ? bag.length : bag.filter((row) => row.cat === each.id).length]))
    const groups = category === "all" && !needle
        ? (Object.keys(CATEGORY_NAME) as Category[]).map((cat) => ({ name: CATEGORY_NAME[cat], list: shown.filter((row) => row.cat === cat) }))
        : [{ name: needle ? "ผลการค้นหา" : CATEGORY_NAME[category as Category], list: shown }]
    const selected = shown.find((row) => `${row.cat}|${row.id}` === picked) ?? shown[0] ?? null

    if (bag.length === 0) return <Empty icon={Backpack} text="ยังไม่มีข้อมูลกระเป๋า อัปเดต KingLegacy.lua แล้วเปิด Show on Website" />

    return (
        <div className="space-y-5">
            <div className="flex flex-wrap items-end justify-between gap-x-6 gap-y-3">
                <div className="flex flex-wrap items-center gap-1" role="tablist" aria-label="ประเภทในกระเป๋า">
                    {CATEGORIES.filter((each) => counts[each.id] > 0).map((each) => (
                        <button
                            key={each.id}
                            type="button"
                            role="tab"
                            aria-selected={category === each.id}
                            onClick={() => { setCategory(each.id); setPicked(null) }}
                            className={`relative px-3 py-1.5 rounded-md text-sm cursor-pointer transition-colors ${category === each.id ? "text-white" : "text-[var(--ac-dim)] hover:text-white hover:bg-[var(--ac-hover)]"}`}
                        >
                            {category === each.id && <motion.span layoutId="kl-bag-kind" className="absolute inset-0 rounded-md bg-[var(--ac-active)] shadow-[inset_2px_0_0_var(--ac-accent)]" transition={{ type: "spring", stiffness: 520, damping: 40 }} />}
                            <span className="relative">{each.label}</span>
                            <span className="relative ml-2 text-[11px] tabular-nums text-[var(--ac-muted)]">{counts[each.id]}</span>
                        </button>
                    ))}
                </div>
                <SearchBox value={query} onChange={setQuery} placeholder="ค้นหาของ" />
            </div>
            <div className="grid lg:grid-cols-[minmax(0,1fr)_18rem] gap-6 items-start">
                <div className="min-w-0 space-y-6">
                    {shown.length === 0 ? (
                        <p className="py-12 text-center text-sm text-[var(--ac-muted)]">ไม่พบของที่ตรงกับ “{query}”</p>
                    ) : (
                        groups.filter((group) => group.list.length > 0).map((group) => (
                            <section key={group.name}>
                                <div className="mb-3 flex items-center gap-3">
                                    <h4 className="text-xs">{group.name}</h4>
                                    <span className="text-[11px] tabular-nums text-[var(--ac-muted)]">{group.list.length}</span>
                                    <span className="h-px flex-1 bg-gradient-to-r from-[var(--ac-line)] to-transparent" />
                                </div>
                                <ul className="grid grid-cols-[repeat(auto-fill,minmax(88px,1fr))] gap-x-2.5 gap-y-3">
                                    {group.list.map((row) => (
                                        <Tile key={`${row.cat}|${row.id}`} row={row} selected={selected === row} onSelect={() => setPicked(`${row.cat}|${row.id}`)} />
                                    ))}
                                </ul>
                            </section>
                        ))
                    )}
                </div>
                <div className="order-first lg:order-none">
                    <Detail row={selected} />
                </div>
            </div>
        </div>
    )
}

/** Loot per day: the day strip on top, what that day earned, then every item that came in. */
function Loot({ report }: { report: LegacyReportData }) {
    const days = report.days ?? []
    const [picked, setPicked] = React.useState<string | null>(null)
    const day = days.find((each) => each.date === picked) ?? days[0]

    if (!day) return <Empty icon={Gift} text="ยังไม่มีของที่ได้ เปิด Show on Website ทิ้งไว้แล้วของจะขึ้นแยกตามวัน" />

    const earned: [string, React.ReactNode][] = [
        ["Beli", <span key="b" className="inline-flex items-center gap-1.5"><CurrencyIcon icon="Beli" size={16} />+{fullNumber(day.beli)}</span>],
        ["Gems", <span key="g" className="inline-flex items-center gap-1.5"><CurrencyIcon icon="Gems" size={16} />+{fullNumber(day.gems)}</span>],
        ["เลเวล", `+${fullNumber(day.levels)}`],
        ["Bounty", `+${fullNumber(day.bounty)}`],
        ["หีบที่เปิด", fullNumber(day.chests)],
    ]
    const pieces = day.items.reduce((sum, item) => sum + item.count, 0)

    return (
        <section className="ac-card">
            <div className="flex flex-wrap items-center gap-1 border-b border-[var(--ac-line)] px-3 sm:px-4 py-2.5" role="tablist" aria-label="เลือกวัน">
                {days.map((each) => {
                    const active = each.date === day.date
                    return (
                        <button
                            key={each.date}
                            type="button"
                            role="tab"
                            aria-selected={active}
                            onClick={() => setPicked(each.date)}
                            className={`relative px-3 py-1.5 rounded-md text-[13px] cursor-pointer transition-colors ${active ? "text-white" : "text-[var(--ac-dim)] hover:text-white hover:bg-[var(--ac-hover)]"}`}
                        >
                            {active && <motion.span layoutId="kl-day" className="absolute inset-0 rounded-md bg-[var(--ac-active)] shadow-[inset_2px_0_0_var(--ac-accent)]" transition={{ type: "spring", stiffness: 520, damping: 40 }} />}
                            <span className="relative">{dayLabel(each.date)}</span>
                            <span className="relative ml-2 text-[11px] tabular-nums text-[var(--ac-muted)]">{each.items.length}</span>
                        </button>
                    )
                })}
            </div>
            <dl className="grid grid-cols-2 sm:grid-cols-5 gap-x-4 gap-y-3 px-5 sm:px-6 py-4 border-b border-[var(--ac-line)]">
                {earned.map(([label, value]) => (
                    <div key={label} className="min-w-0">
                        <dt className="text-[11px] text-[var(--ac-muted)]">{label}</dt>
                        <dd className="mt-0.5 text-[15px] tabular-nums tracking-tight">{value}</dd>
                    </div>
                ))}
            </dl>
            <div className="p-5 sm:p-6">
                <div className="mb-4 flex items-baseline justify-between gap-3">
                    <h3 className="text-sm">ไอเท็มที่ได้</h3>
                    <span className="text-[11px] tabular-nums text-[var(--ac-muted)]">{day.items.length} แบบ · {fullNumber(pieces)} ชิ้น</span>
                </div>
                {day.items.length === 0 ? (
                    <p className="py-6 text-center text-sm text-[var(--ac-muted)]">วันนี้ยังไม่ได้ไอเท็ม</p>
                ) : (
                    <ul className="grid grid-cols-[repeat(auto-fill,minmax(88px,1fr))] gap-x-2.5 gap-y-3">
                        {[...day.items].sort((a, b) => tierRank(a.tier) - tierRank(b.tier) || b.count - a.count).map((item) => (
                            <Tile key={`${item.cat}|${item.id}`} row={item} />
                        ))}
                    </ul>
                )}
            </div>
        </section>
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

function AccountBar({ report, profile, controls, online, onOpenControl }: { report: LegacyReportData; profile: AdventuresProfile; controls?: { on: number; total: number }; online: boolean; onOpenControl: () => void }) {
    const tone = profile.online ? "bg-emerald-400" : "bg-white/30"
    const currencies = report.currencies ?? []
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
                                {profile.online ? "ออนไลน์" : "ออฟไลน์"}
                            </span>
                            {report.player?.seaName && (
                                <>
                                    <span className="text-white/15">/</span>
                                    <span>{report.player.seaName}</span>
                                </>
                            )}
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
                <dl className="grid grid-cols-2 lg:grid-cols-4 border-t border-[var(--ac-line)] bg-white/[0.012]">
                    {currencies.map((currency) => (
                        <div key={currency.icon} className="flex min-w-0 items-center gap-3 px-4 sm:px-6 py-4 lg:[&:not(:last-child)]:border-r border-[var(--ac-line)]">
                            <CurrencyIcon icon={currency.icon} />
                            <div className="min-w-0">
                                <dt className="truncate text-[11px] text-[var(--ac-muted)]">{currency.label}</dt>
                                <dd className="flex flex-wrap items-baseline gap-x-2">
                                    <span className="text-base sm:text-lg tabular-nums tracking-tight" title={fullNumber(currency.value)}>{currency.value >= 1e7 ? shortNumber(currency.value) : fullNumber(currency.value)}</span>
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

/** Auto Get Items: which item, what it is doing, and what it still lacks (parts x/y, quest step, items needed first). */
function ItemHunt({ item }: { item: LegacyItemNow }) {
    const rows = item.needs.filter((r) => r.need > 0)
    const short = rows.filter((r) => r.have < r.need)
    return (
        <div className="border-t border-[var(--ac-line)] p-5 sm:p-6">
            <div className="flex items-start gap-3">
                {item.art && (
                    <span className="relative h-11 w-11 shrink-0 overflow-hidden rounded-md border border-[var(--ac-line)] bg-white/[0.03]">
                        <ItemArt row={{ cat: item.art.cat, id: item.art.id, name: item.name }} className="absolute inset-0 h-full w-full p-1" />
                    </span>
                )}
                <div className="min-w-0 flex-1">
                    <div className="flex flex-wrap items-center gap-x-2 gap-y-1 text-[11px] text-[var(--ac-muted)]">
                        <Search className="h-3.5 w-3.5" /> {item.idle ? "ต้องทำเอง" : "กำลังหา"}
                        {item.group && <span className="rounded border border-[var(--ac-line)] px-1.5 py-px">{item.group}</span>}
                        {item.step && <span className="rounded border border-[var(--ac-line)] px-1.5 py-px tabular-nums">เควสขั้น {item.step}</span>}
                    </div>
                    <div className="mt-1 text-[17px] leading-tight">{item.name}</div>
                    {item.status && <div className={`mt-1 text-[13px] break-words ${item.idle ? "text-amber-200/90" : "text-white/60"}`}>{item.status}</div>}
                </div>
            </div>

            {item.missing.length > 0 && (
                <div className="mt-4">
                    <div className="mb-1.5 text-[11px] text-[var(--ac-muted)]">ต้องทำก่อน</div>
                    <ul className="flex flex-wrap gap-1.5">
                        {item.missing.map((each) => (
                            <li key={each.name} className={`rounded-md border px-2 py-1 text-[12px] ${each.auto ? "border-[var(--ac-line)] text-white/80" : "border-amber-400/40 text-amber-200"}`}>
                                {each.name}{each.auto ? "" : " (ทำเอง)"}
                            </li>
                        ))}
                    </ul>
                </div>
            )}

            {rows.length > 0 && (
                <div className="mt-4">
                    <div className="mb-1.5 text-[11px] text-[var(--ac-muted)]">
                        {short.length > 0 ? `ขาดอีก ${short.length} อย่าง` : "ของครบแล้ว"}
                    </div>
                    <ul className="grid gap-x-6 gap-y-2.5 sm:grid-cols-2">
                        {rows.map((row) => {
                            const done = row.have >= row.need
                            return (
                                <li key={row.name} className="flex min-w-0 items-center gap-2.5">
                                    <span className="relative h-8 w-8 shrink-0 overflow-hidden rounded-md border border-[var(--ac-line)] bg-white/[0.03]">
                                        <ItemArt row={{ cat: "Material", id: row.name, name: row.name }} className="absolute inset-0 h-full w-full p-1" />
                                    </span>
                                    <div className="min-w-0 flex-1">
                                        <div className="flex items-baseline justify-between gap-2 text-[12px]">
                                            <span className={`truncate ${done ? "text-white/50" : ""}`}>{row.name}</span>
                                            <span className={`shrink-0 tabular-nums ${done ? "text-emerald-300" : "text-white/70"}`}>
                                                {row.need >= 10000 ? `${shortNumber(row.have)}/${shortNumber(row.need)}` : `${fullNumber(Math.min(row.have, row.need))}/${fullNumber(row.need)}`}
                                            </span>
                                        </div>
                                        <div className="mt-1"><ProgressBar value={Math.min(100, (row.have / row.need) * 100)} height={3} /></div>
                                    </div>
                                </li>
                            )
                        })}
                    </ul>
                </div>
            )}

            {item.next.length > 0 && (
                <div className="mt-4 text-[12px] text-[var(--ac-dim)]">
                    <span className="text-[11px] text-[var(--ac-muted)]">คิวถัดไป: </span>{item.next.join(" · ")}
                </div>
            )}
        </div>
    )
}

/** What the hub does right now, on the sea's picture: the system that runs, its target, the quest, the build. */
function NowPlaying({ report }: { report: LegacyReportData }) {
    const now = report.now
    const player = report.player
    const sea = player?.sea && player.sea >= 1 && player.sea <= 3 ? player.sea : 0
    const questNeed = now?.questNeed ?? 0
    const expPct = player && player.need > 0 ? (player.exp / player.need) * 100 : 0
    const build: { label: string; value?: string; art?: Pick<BagRow, "cat" | "id" | "name"> }[] = [
        { label: "ผลปีศาจ", value: player?.fruit, art: player?.fruitId ? { cat: "Fruit", id: player.fruitId, name: player.fruit ?? "" } : undefined },
        { label: "ดาบ", value: player?.sword, art: player?.sword ? { cat: "Sword", id: player.sword, name: player.sword } : undefined },
        { label: "หมัด", value: player?.style },
        { label: "Accessory", value: player?.accessory, art: player?.accessory && player.accessory !== "None" ? { cat: "Accessory", id: player.accessory, name: player.accessory } : undefined },
        { label: "เผ่า", value: player?.race },
        { label: "ฉายา", value: player?.title },
    ]

    return (
        <section className="ac-card overflow-hidden">
            <div className="relative min-h-[14rem]">
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={sea ? `${FILES}/sea-${sea}.webp` : `${FILES}/cover.webp`} alt="" draggable={false} className="absolute inset-0 h-full w-full object-cover opacity-60" />
                <div className="absolute inset-0 bg-[linear-gradient(90deg,rgba(7,10,18,.94),rgba(7,10,18,.6)_55%,rgba(7,10,18,.25))]" />
                <div className="absolute inset-x-0 bottom-0 h-24 bg-gradient-to-t from-[#070a12] to-transparent" />
                <div className="relative flex min-h-[14rem] flex-col justify-between gap-5 p-5 sm:p-6">
                    <div className="flex items-start justify-between gap-4">
                        <div className="min-w-0">
                            <div className="flex items-center gap-2 text-[11px] text-white/70">
                                <span className={`h-1.5 w-1.5 rounded-full ${now?.item?.idle ? "bg-amber-400" : now?.running ? "bg-emerald-400 animate-pulse" : "bg-white/40"}`} />
                                {now?.item?.idle ? "หาของ - รอทำเอง" : now?.running ? (now?.item ? "กำลังหาของ" : "กำลังทำ") : "ยังไม่ได้เริ่ม"}
                            </div>
                            <h2 className="mt-1.5 truncate text-2xl sm:text-[28px] leading-tight tracking-tight">{now?.name ?? "-"}</h2>
                            {now?.info && <div className="mt-0.5 max-w-xl text-[13px] text-white/60">{now.info}</div>}
                        </div>
                        {player && (
                            <div className="shrink-0 text-right">
                                <div className="text-[11px] text-white/60">เลเวล</div>
                                <div className="text-4xl leading-none tabular-nums tracking-tight">{fullNumber(player.level)}</div>
                            </div>
                        )}
                    </div>

                    <div className="grid gap-4 sm:grid-cols-2">
                        <div className="min-w-0">
                            <div className="flex items-center gap-1.5 text-[11px] text-white/60"><Crosshair className="h-3.5 w-3.5" /> เป้าหมาย</div>
                            <div className="mt-1 truncate text-[15px]">{now?.target ?? "ไม่มีเป้าตอนนี้"}</div>
                            {now?.target && now.hp !== undefined && (
                                <div className="mt-2 flex items-center gap-2">
                                    <div className="flex-1"><ProgressBar value={now.hp} height={3} /></div>
                                    <span className="text-[11px] tabular-nums text-white/60">{now.hp}%</span>
                                </div>
                            )}
                        </div>
                        <div className="min-w-0">
                            <div className="flex items-center gap-1.5 text-[11px] text-white/60"><Swords className="h-3.5 w-3.5" /> เควส</div>
                            <div className="mt-1 truncate text-[15px]">{now?.quest ?? "ไม่ได้รับเควส"}</div>
                            {now?.quest && questNeed > 0 && (
                                <div className="mt-2 flex items-center gap-2">
                                    <div className="flex-1"><ProgressBar value={((now.questDone ?? 0) / questNeed) * 100} height={3} /></div>
                                    <span className="text-[11px] tabular-nums text-white/60">{now.questDone ?? 0}/{questNeed}</span>
                                </div>
                            )}
                        </div>
                    </div>
                </div>
            </div>
            {player && player.need > 0 && <div title={`EXP ${fullNumber(player.exp)} / ${fullNumber(player.need)}`}><ProgressBar value={expPct} height={2} /></div>}
            {now?.item && <ItemHunt item={now.item} />}

            <div className="grid gap-5 p-5 sm:p-6 md:grid-cols-[minmax(0,1fr)_15rem]">
                <ul className="grid grid-cols-2 sm:grid-cols-3 gap-x-4 gap-y-3.5">
                    {build.map((each) => (
                        <li key={each.label} className="flex min-w-0 items-center gap-2.5">
                            {each.art ? (
                                <span className="relative h-9 w-9 shrink-0 overflow-hidden rounded-md border border-[var(--ac-line)] bg-white/[0.03]">
                                    <ItemArt row={each.art} className="absolute inset-0 h-full w-full p-1" />
                                </span>
                            ) : null}
                            <div className="min-w-0">
                                <div className="text-[11px] text-[var(--ac-muted)]">{each.label}</div>
                                <div className="truncate text-[13px]">{each.value && each.value !== "None" ? each.value : "-"}</div>
                            </div>
                        </li>
                    ))}
                </ul>
                <div className="md:border-l md:border-[var(--ac-line)] md:pl-5">
                    <div className="mb-2 flex items-center gap-1.5 text-[11px] text-[var(--ac-muted)]"><ListOrdered className="h-3.5 w-3.5" /> ลำดับที่เปิดอยู่</div>
                    {(now?.queue ?? []).length === 0 ? (
                        <p className="text-[12px] text-[var(--ac-muted)]">ยังไม่ได้เปิดระบบไหน</p>
                    ) : (
                        <ol className="space-y-1.5">
                            {(now?.queue ?? []).map((each, index) => (
                                <li key={`${index}-${each.name}`} className={`flex items-center gap-2 text-[12px] ${each.now ? "text-white" : "text-[var(--ac-dim)]"}`}>
                                    <span className={`h-1.5 w-1.5 shrink-0 rounded-full ${each.now ? "bg-emerald-400 animate-pulse" : each.on ? "bg-[var(--ac-accent)]" : "bg-white/20"}`} />
                                    <span className="truncate">{each.name}</span>
                                </li>
                            ))}
                        </ol>
                    )}
                </div>
            </div>
        </section>
    )
}

function MoreInfo({ report, profile }: { report: LegacyReportData; profile: AdventuresProfile }) {
    const stats = report.player?.stats
    const rows: [string, React.ReactNode][] = [
        ["Melee", fullNumber(stats?.melee)],
        ["Defense", fullNumber(stats?.defense)],
        ["Sword", fullNumber(stats?.sword)],
        ["Devil Fruit", fullNumber(stats?.fruit)],
        ["แต้มว่าง", fullNumber(stats?.points)],
        ["เวลาเล่นรอบนี้", formatUptime(report.session?.runtime ?? 0)],
    ]
    const flags = [report.player?.pvp ? "PvP เปิด" : null, report.player?.armament ? "Armament" : null, report.player?.conqueror ? "Conqueror" : null, report.player?.crew ? `Crew ${report.player.crew}` : null].filter(Boolean)
    return (
        <div className="grid gap-5 lg:grid-cols-[minmax(0,1fr)_20rem]">
            <section className="ac-card p-5 sm:p-6">
                <h3 className="mb-3.5 text-[13px]">สเตตัส</h3>
                <dl className="grid grid-cols-2 sm:grid-cols-3 gap-x-4 gap-y-3.5">
                    {rows.map(([label, value]) => (
                        <div key={label} className="min-w-0">
                            <dt className="text-[11px] text-[var(--ac-muted)]">{label}</dt>
                            <dd className="mt-0.5 text-[15px] tabular-nums tracking-tight">{value}</dd>
                        </div>
                    ))}
                </dl>
                {flags.length > 0 && <p className="mt-3.5 border-t border-[var(--ac-line)] pt-3 text-[12px] text-[var(--ac-dim)]">{flags.join(" · ")}</p>}
            </section>
            {profile.run.length > 0 && (
                <section className="ac-card p-5 sm:p-6 h-full">
                    <h3 className="mb-3.5 text-[13px]">รายละเอียดการรัน</h3>
                    <dl className="space-y-2">
                        {profile.run.map(([label, value]) => (
                            <div key={label} className="flex items-baseline justify-between gap-3 text-[12px]">
                                <dt className="text-[var(--ac-muted)]">{label}</dt>
                                <dd className="min-w-0 truncate text-right tabular-nums text-[var(--ac-dim)]">{value}</dd>
                            </div>
                        ))}
                    </dl>
                </section>
            )}
        </div>
    )
}

type LegacyTab = "loot" | "bag"

export function LegacyReport({
    report,
    profile,
    controls,
    online,
    onOpenControl,
    footer,
}: {
    report: LegacyReportData
    profile: AdventuresProfile
    controls?: { on: number; total: number }
    robloxId?: string
    online: boolean
    onOpenControl: () => void
    onRefresh?: () => void
    hologram?: unknown
    footer?: React.ReactNode
}) {
    const [tab, setTab] = React.useState<LegacyTab>("loot")
    const today = report.days?.[0]
    const tabs: { id: LegacyTab; label: string; icon: React.ComponentType<{ className?: string }>; count?: number }[] = [
        { id: "loot", label: "ของที่ได้รายวัน", icon: CalendarDays, count: today?.items.length ?? 0 },
        { id: "bag", label: "กระเป๋า", icon: Backpack, count: report.bag?.length ?? 0 },
    ]

    return (
        <div className="space-y-5">
            <AccountBar report={report} profile={profile} controls={controls} online={online} onOpenControl={onOpenControl} />
            <NowPlaying report={report} />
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
                            {active && <motion.span layoutId="kl-tab" className="absolute inset-x-2 -bottom-px h-0.5 rounded-full bg-[var(--ac-accent)]" transition={{ type: "spring", stiffness: 520, damping: 40 }} />}
                        </button>
                    )
                })}
            </div>
            {tab === "bag" ? <Bag report={report} /> : <Loot report={report} />}
            <MoreInfo report={report} profile={profile} />
            {footer && <div className="flex justify-end">{footer}</div>}
        </div>
    )
}
