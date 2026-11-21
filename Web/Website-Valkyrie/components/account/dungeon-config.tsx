"use client"

import React from "react"
import { Coins, Ghost, Landmark, Package, PackageOpen, Skull, Store, X, type LucideIcon } from "lucide-react"
import type { ControlItem, ControlSection, ControlValue } from "@/components/account/control-script"

/**
 * The hub's Dungeon Config window on the site: same tabs, same rows, same
 * order numbers. Values and commands go through the Control Script window that
 * opens it, so a change waits for the script's report like any other control.
 *
 * Item icons were pulled out of the game once: /public/games/anime-adventures/
 * dungeon-item-<item name>.webp. The room icons are private assets Roblox will
 * not hand out, so rooms use lucide's nearest match.
 */

export interface DungeonConfigData {
    sections: ControlSection[]
    teams: Record<string, { name: string; rarity?: string }[]>
}

const TABS = ["Rooms", "Shop", "Curses", "Teams", "Run"] as const
type Tab = (typeof TABS)[number]

export const COLORS = {
    bg: "#0c0c0e",
    row: "#101012",
    raised: "#19191c",
    hover: "#202024",
    lift: "#2a2a2f",
    text: "#ebebeb",
}

export const RARITY: Record<string, string> = {
    Rare: "#60a5fa",
    Epic: "#a855f7",
    Legendary: "#facc15",
    Mythic: "#ef4444",
    Secret: "#f4f4f5",
    Exclusive: "#34d399",
}

function slug(name: string): string {
    return name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "")
}

const ROOM_ICONS: Record<string, LucideIcon> = {
    Boss: Skull,
    Chest: Package,
    Hoard: Coins,
    OpenChest: PackageOpen,
    Shop: Store,
    Shrine: Landmark,
    Curse: Ghost,
}

/** The flag, not the name: the name is translated with the hub's language. */
function RoomIcon({ flag, size }: { flag: string; size: number }) {
    const Icon = ROOM_ICONS[flag.split("_")[1] ?? ""] ?? Package
    return (
        <span className="shrink-0 flex items-center justify-center text-white/70" style={{ width: size, height: size }}>
            <Icon style={{ width: size * 0.72, height: size * 0.72 }} />
        </span>
    )
}

function Picture({ file, size }: { file: string; size: number }) {
    const [broken, setBroken] = React.useState(false)
    if (broken) return <span className="shrink-0" style={{ width: size, height: size }} />

    return (
        // eslint-disable-next-line @next/next/no-img-element
        <img
            src={`/games/anime-adventures/${file}.webp`}
            alt=""
            loading="lazy"
            className="shrink-0 object-contain"
            style={{ width: size, height: size }}
            onError={() => setBroken(true)}
            draggable={false}
        />
    )
}

export function Header({ text, action, onAction, disabled }: { text: string; action?: string; onAction?: () => void; disabled: boolean }) {
    return (
        <div className="flex items-start justify-between gap-4 mb-3 min-h-6">
            <p className="text-xs leading-relaxed text-[#a1a1aa]">{text}</p>
            {action && (
                <button
                    type="button"
                    disabled={disabled}
                    onClick={onAction}
                    className="shrink-0 w-[72px] h-6 rounded-md text-xs text-[#a1a1aa] hover:text-white border border-white/[0.08] cursor-pointer disabled:cursor-default"
                    style={{ background: COLORS.hover }}
                >
                    {action}
                </button>
            )}
        </div>
    )
}

/** The hub's sliding segmented control. */
export function Segment({
    options,
    value,
    disabled,
    color,
    width,
    onPick,
}: {
    options: string[]
    value: string
    disabled: boolean
    color?: (option: string) => { knob: string; text: string } | undefined
    width: number
    onPick: (option: string) => void
}) {
    const at = Math.max(0, options.indexOf(value))
    const style = color?.(value)

    return (
        <div className="relative h-[30px] rounded-lg border border-white/[0.08] shrink-0" style={{ width, background: COLORS.bg }}>
            <span
                className="absolute top-0.5 bottom-0.5 rounded-md transition-all duration-200"
                style={{
                    left: `calc(${(at / options.length) * 100}% + 2px)`,
                    width: `calc(${100 / options.length}% - 4px)`,
                    background: style?.knob ?? COLORS.lift,
                }}
            />
            <div className="relative flex h-full">
                {options.map((option) => (
                    <button
                        key={option}
                        type="button"
                        disabled={disabled}
                        onClick={() => option !== value && onPick(option)}
                        className="flex-1 text-xs cursor-pointer disabled:cursor-default transition-colors"
                        style={{ color: option === value ? style?.text ?? COLORS.text : "#71717a" }}
                    >
                        {option}
                    </button>
                ))}
            </div>
        </div>
    )
}

function Rooms({ section, valueOf, send, disabled }: PageProps) {
    const reset = section.items.find((item) => item.kind === "button")
    const rooms = section.items.filter((item) => item.kind === "dropdown")

    return (
        <>
            <Header
                text="Prefer is picked first when the path splits. Ignore is never entered if there is another way"
                action="Reset"
                onAction={() => reset && send(reset, null)}
                disabled={disabled}
            />
            <ul className="space-y-1.5">
                {rooms.map((room) => (
                    <li key={room.flag} className="flex items-center gap-3 h-[50px] pl-2.5 pr-2.5 rounded-[10px] border border-white/[0.08]" style={{ background: COLORS.raised }}>
                        <RoomIcon flag={room.flag} size={30} />
                        <div className="flex-1 min-w-0">
                            <div className="text-[13px] truncate" style={{ color: COLORS.text }}>
                                {room.name}
                            </div>
                            {room.desc && <div className="text-[11px] text-[#71717a] truncate">{room.desc}</div>}
                        </div>
                        <Segment
                            options={room.options ?? []}
                            value={String(valueOf(room))}
                            disabled={disabled}
                            width={222}
                            color={(option) =>
                                option === "Ignore"
                                    ? { knob: "#3e181e", text: "#fca5a5" }
                                    : option === "Prefer"
                                      ? { knob: COLORS.text, text: COLORS.bg }
                                      : undefined
                            }
                            onPick={(option) => send(room, option)}
                        />
                    </li>
                ))}
            </ul>
        </>
    )
}

function Cards({
    item,
    value,
    curses,
    disabled,
    send,
}: {
    item: ControlItem
    value: string[]
    curses: boolean
    disabled: boolean
    send: PageProps["send"]
}) {
    return (
        <div className="grid grid-cols-[repeat(auto-fill,100px)] gap-2">
            {(item.options ?? []).map((option) => {
                const at = value.indexOf(option)
                const on = at >= 0

                return (
                    <button
                        key={option}
                        type="button"
                        disabled={disabled}
                        onClick={() => send(item, on ? value.filter((each) => each !== option) : [...value, option])}
                        className="relative h-[124px] rounded-[10px] border flex flex-col items-center pt-2.5 px-1.5 cursor-pointer disabled:cursor-default transition-colors hover:brightness-125"
                        style={{
                            background: on ? COLORS.hover : COLORS.raised,
                            borderColor: on ? (curses ? "#ef4444" : "rgba(255,255,255,0.55)") : "rgba(255,255,255,0.08)",
                        }}
                    >
                        <span style={{ opacity: on && curses ? 0.5 : 1 }}>
                            <Picture file={`dungeon-item-${slug(option)}`} size={50} />
                        </span>
                        <span className="mt-1 text-[11px] leading-tight text-center line-clamp-2" style={{ color: COLORS.text }}>
                            {option}
                        </span>
                        {!curses && <span className="absolute bottom-1.5 inset-x-0 text-center text-[11px] tabular-nums text-[#71717a]">{item.costs?.[option] ?? "?"}</span>}
                        {on && (
                            <span
                                className="absolute top-[7px] right-[7px] w-[18px] h-[18px] rounded-full text-[11px] leading-[18px] text-center tabular-nums"
                                style={{ background: curses ? "#ef4444" : COLORS.text, color: curses ? "#fff" : COLORS.bg }}
                            >
                                {curses ? "X" : at + 1}
                            </span>
                        )}
                    </button>
                )
            })}
        </div>
    )
}

function Shop({ section, valueOf, send, disabled }: PageProps) {
    const item = section.items[0]
    if (!item) return null

    return (
        <>
            <Header text={item.desc ?? ""} action="Clear" onAction={() => send(item, [])} disabled={disabled} />
            <Cards item={item} value={(valueOf(item) as string[]) ?? []} curses={false} disabled={disabled} send={send} />
        </>
    )
}

function Curses({ section, valueOf, send, disabled }: PageProps) {
    const [index, setIndex] = React.useState(0)
    const item = section.items[index]
    if (!item) return null

    return (
        <>
            <div className="flex items-start justify-between gap-4 mb-2">
                <Segment
                    options={["Curse Rooms", "Shrine"]}
                    value={index === 0 ? "Curse Rooms" : "Shrine"}
                    disabled={false}
                    width={220}
                    onPick={(option) => setIndex(option === "Shrine" ? 1 : 0)}
                />
                <button
                    type="button"
                    disabled={disabled}
                    onClick={() => send(item, [])}
                    className="w-[72px] h-6 mt-0.5 rounded-md text-xs text-[#a1a1aa] hover:text-white border border-white/[0.08] cursor-pointer disabled:cursor-default"
                    style={{ background: COLORS.hover }}
                >
                    Clear
                </button>
            </div>
            <p className="text-xs text-[#a1a1aa] mb-3">{item.desc}</p>
            <Cards item={item} value={(valueOf(item) as string[]) ?? []} curses disabled={disabled} send={send} />
        </>
    )
}

function Teams({ section, teams, valueOf, send, disabled }: PageProps & { teams: DungeonConfigData["teams"] }) {
    const [selected, setSelected] = React.useState(section.items[0]?.flag)
    const current = section.items.find((item) => item.flag === selected) ?? section.items[0]
    const pick = current ? String(valueOf(current)) : "Dungeon team"
    const units = teams[pick] ?? []

    return (
        <>
            <Header text="Loads this team before entering the room (D is the Dungeon team)" disabled={disabled} />
            <div className="grid md:grid-cols-[290px_minmax(0,1fr)] gap-3">
                <ul className="space-y-1.5">
                    {section.items.map((item) => {
                        const value = String(valueOf(item))
                        const chosen = value === "Dungeon team" ? "D" : value.replace("Team ", "")

                        return (
                            <li
                                key={item.flag}
                                onClick={() => setSelected(item.flag)}
                                className="flex items-center gap-2 h-[42px] pl-2 pr-2 rounded-[10px] border cursor-pointer"
                                style={{
                                    background: item === current ? COLORS.lift : COLORS.raised,
                                    borderColor: item === current ? "rgba(255,255,255,0.35)" : "rgba(255,255,255,0.08)",
                                }}
                            >
                                <RoomIcon flag={item.flag} size={26} />
                                <span className="flex-1 min-w-0 text-xs truncate" style={{ color: COLORS.text }}>
                                    {item.name}
                                </span>
                                <span className="flex gap-0.5">
                                    {["D", "1", "2", "3", "4", "5", "6"].map((choice) => (
                                        <button
                                            key={choice}
                                            type="button"
                                            disabled={disabled}
                                            onClick={(event) => {
                                                event.stopPropagation()
                                                setSelected(item.flag)
                                                if (choice !== chosen) send(item, choice === "D" ? "Dungeon team" : `Team ${choice}`)
                                            }}
                                            className="w-[21px] h-[22px] rounded-md text-[11px] cursor-pointer disabled:cursor-default"
                                            style={{
                                                background: choice === chosen ? COLORS.text : COLORS.hover,
                                                color: choice === chosen ? COLORS.bg : "#71717a",
                                            }}
                                        >
                                            {choice}
                                        </button>
                                    ))}
                                </span>
                            </li>
                        )
                    })}
                </ul>
                <div className="min-w-0">
                    <div className="text-xs text-[#a1a1aa] mb-1.5">
                        {pick} · {units.length} units
                    </div>
                    <div className="grid grid-cols-2 sm:grid-cols-3 gap-2">
                        {Array.from({ length: 6 }, (_, index) => {
                            const unit = units[index]
                            return (
                                <div key={index} className="h-[86px] rounded-[10px] border border-white/[0.08] p-2 flex flex-col justify-between min-w-0" style={{ background: COLORS.hover }}>
                                    <div className="flex justify-between gap-2 text-[10px]">
                                        <span className="text-[#71717a]">{index + 1}</span>
                                        <span className="truncate" style={{ color: unit?.rarity ? RARITY[unit.rarity] ?? "#a1a1aa" : undefined }}>
                                            {unit?.rarity}
                                        </span>
                                    </div>
                                    <div className="text-[11px] truncate" style={{ color: unit ? COLORS.text : "#71717a" }}>
                                        {unit?.name ?? "Empty"}
                                    </div>
                                </div>
                            )
                        })}
                    </div>
                </div>
            </div>
        </>
    )
}

function Run({ section, valueOf, send, disabled }: PageProps) {
    return (
        <>
            <Header text="When Auto Dungeon should stop by itself" disabled={disabled} />
            <ul className="space-y-1.5">
                {section.items.map((item) => {
                    const value = valueOf(item)

                    return (
                        <li key={item.flag} className="flex items-center gap-4 min-h-[58px] px-3.5 py-2 rounded-[10px] border border-white/[0.08]" style={{ background: COLORS.raised }}>
                            <div className="flex-1 min-w-0">
                                <div className="text-[13px]" style={{ color: COLORS.text }}>
                                    {item.name}
                                </div>
                                {item.desc && <div className="text-[11px] leading-snug text-[#71717a]">{item.desc}</div>}
                            </div>
                            {item.kind === "toggle" ? (
                                <button
                                    type="button"
                                    role="switch"
                                    aria-checked={value === true}
                                    aria-label={item.name}
                                    disabled={disabled}
                                    onClick={() => send(item, value !== true)}
                                    className="relative w-8 h-[18px] rounded-full shrink-0 cursor-pointer disabled:cursor-default transition-colors"
                                    style={{ background: value === true ? COLORS.text : COLORS.lift }}
                                >
                                    <span
                                        className="absolute top-0.5 w-3.5 h-3.5 rounded-full transition-all"
                                        style={{ left: value === true ? 16 : 2, background: value === true ? COLORS.bg : COLORS.text }}
                                    />
                                </button>
                            ) : (
                                <div className="flex items-center w-[116px] h-[30px] rounded-lg border border-white/[0.08] shrink-0" style={{ background: COLORS.bg }}>
                                    {[-1, 1].map((step) => {
                                        const next = Math.min(item.max ?? 0, Math.max(item.min ?? 0, Number(value) + step))
                                        const button = (
                                            <button
                                                key={step}
                                                type="button"
                                                aria-label={step < 0 ? `ลด ${item.name}` : `เพิ่ม ${item.name}`}
                                                disabled={disabled}
                                                onClick={() => next !== value && send(item, next)}
                                                className="w-[34px] h-full text-base text-[#a1a1aa] hover:text-white cursor-pointer disabled:cursor-default"
                                            >
                                                {step < 0 ? "−" : "+"}
                                            </button>
                                        )
                                        return step < 0 ? (
                                            button
                                        ) : (
                                            <React.Fragment key="rest">
                                                <span className="flex-1 text-center text-sm tabular-nums" style={{ color: COLORS.text }}>
                                                    {String(value)}
                                                </span>
                                                {button}
                                            </React.Fragment>
                                        )
                                    })}
                                </div>
                            )}
                        </li>
                    )
                })}
            </ul>
        </>
    )
}

interface PageProps {
    section: ControlSection
    valueOf: (item: ControlItem) => ControlValue
    send: (item: ControlItem, value: ControlValue) => void
    disabled: boolean
}

/** The hub's separate-window look: a side bar with the title, the content in a raised box. */
export function PopupFrame({
    title,
    subtitle,
    side,
    sideWidth = 170,
    wide,
    onClose,
    children,
}: {
    title: string
    subtitle?: string
    side?: React.ReactNode
    sideWidth?: number
    wide?: boolean
    onClose: () => void
    children: React.ReactNode
}) {
    return (
        <div className="fixed inset-0 z-[60] flex items-center justify-center p-3" role="dialog" aria-modal="true" aria-label={title}>
            <div className="absolute inset-0 bg-black/45" onClick={onClose} />
            <div
                className={`relative w-full flex flex-col sm:flex-row rounded-xl border overflow-hidden ${wide ? "max-w-[1100px] h-[88vh]" : "max-w-[880px] h-[min(88vh,460px)]"}`}
                style={{ background: COLORS.bg, borderColor: COLORS.raised }}
            >
                <div className="shrink-0 flex flex-col min-h-0 border-b sm:border-b-0 sm:border-r sm:w-[var(--side)]" style={{ background: COLORS.row, borderColor: COLORS.raised, ["--side" as string]: `${sideWidth}px` }}>
                    <div className="relative px-3.5 pt-3.5 pb-2">
                        <div className="text-lg leading-tight" style={{ color: COLORS.text }}>
                            {title}
                        </div>
                        {subtitle && <div className="pr-6 text-xs text-white/50">{subtitle}</div>}
                        <button
                            type="button"
                            onClick={onClose}
                            aria-label="ปิด"
                            className="absolute right-2.5 top-2.5 w-[26px] h-[26px] rounded-md flex items-center justify-center text-white/70 hover:text-white cursor-pointer"
                        >
                            <X className="w-3.5 h-3.5" />
                        </button>
                    </div>
                    {side}
                </div>
                <div className="flex-1 min-h-0 min-w-0 m-2.5 rounded-[9px] overflow-y-auto px-3.5 py-3" style={{ background: COLORS.row }}>
                    {children}
                </div>
            </div>
        </div>
    )
}

export function DungeonConfig({
    data,
    disabled,
    valueOf,
    send,
    onClose,
}: {
    data: DungeonConfigData
    disabled: boolean
    valueOf: PageProps["valueOf"]
    send: PageProps["send"]
    onClose: () => void
}) {
    const [tab, setTab] = React.useState<Tab>("Rooms")
    const section = data.sections[TABS.indexOf(tab)]
    const page = { valueOf, send, disabled }

    return (
        <PopupFrame
            title="Dungeon"
            subtitle="Run configuration"
            onClose={onClose}
            side={
                <div className="flex sm:flex-col gap-1 px-2.5 pb-2.5 overflow-x-auto">
                    {TABS.map((name) => (
                        <button
                            key={name}
                            type="button"
                            onClick={() => setTab(name)}
                            className={`h-[34px] px-3 rounded-lg text-left text-[13px] shrink-0 cursor-pointer transition-colors ${tab === name ? "" : "hover:bg-white/[0.04]"}`}
                            style={{ background: tab === name ? COLORS.raised : undefined, color: tab === name ? COLORS.text : "rgba(235,235,235,0.55)" }}
                        >
                            {name}
                        </button>
                    ))}
                </div>
            }
        >
            {!section ? (
                <p className="text-sm text-[#71717a]">สคริปต์ยังไม่ได้ส่งข้อมูลส่วนนี้มา</p>
            ) : tab === "Rooms" ? (
                <Rooms section={section} {...page} />
            ) : tab === "Shop" ? (
                <Shop section={section} {...page} />
            ) : tab === "Curses" ? (
                <Curses section={section} {...page} />
            ) : tab === "Teams" ? (
                <Teams section={section} teams={data.teams} {...page} />
            ) : (
                <Run section={section} {...page} />
            )}
        </PopupFrame>
    )
}
