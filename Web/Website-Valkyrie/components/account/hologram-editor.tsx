"use client"

import React from "react"
import { Lock, LockOpen, Plus, X } from "lucide-react"
import { mapImageFallback } from "@/lib/map-image-fallback"

/**
 * The hub's map editor on the site: same spots, same rules. A change is a
 * command the script collects (lib/kaitan-control.ts), so it shows at once here
 * and stays "waiting" until the script's report agrees.
 *
 * Positions are world X/Z in the hub's own settings; ToUV / FromUV in AA.luau
 * are mirrored below, including the tilted-camera map (Marineford).
 */

export interface HologramMap {
    id: string
    name: string
    x: number
    z: number
    size: number
    cam?: number[]
    fov?: number
    crop?: number
    y?: number
}

type Point = [number, number]

export interface HologramData {
    mode: "Auto" | "Manual"
    here?: string
    edit?: string
    area: boolean
    team: { slot: number; name: string; range: number }[]
    maps: HologramMap[]
    spots: Record<string, Record<string, Point[]>>
    locks: string[]
}

export const SLOT_COLORS = ["#ff4646", "#ffa03c", "#fad246", "#5091ff", "#50d278", "#b46eff"]

const SLOTS = ["1", "2", "3", "4", "5", "6"]
/** How long a change waits for the script's report before the real value shows again. */
const WAIT_MS = 25_000
const OUTBOX_MS = 110_000

function mapSlug(map: HologramMap): string {
    return map.name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "")
}

function unitFile(name: string | undefined): string {
    const slug = (name ?? "").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "")
    return slug ? `/games/anime-adventures/unit-${slug}.webp` : ""
}

/** The unit's portrait in its slot colour; the number stays underneath for units with no picture. */
function Portrait({ name, slot, className = "", rounded = "rounded-lg" }: { name?: string; slot: string; className?: string; rounded?: string }) {
    const color = SLOT_COLORS[Number(slot) - 1]
    const image = unitFile(name)
    return (
        <span className={`relative grid place-items-center overflow-hidden ${rounded} ${className}`} style={{ background: `radial-gradient(120% 80% at 50% 110%, ${color}55, #0c0d10 70%)`, color, borderColor: color }}>
            <span className="tabular-nums">{slot}</span>
            {image && (
                // eslint-disable-next-line @next/next/no-img-element
                <img src={image} alt="" draggable={false} className="absolute inset-0 h-full w-full object-cover object-top" onError={(event) => { event.currentTarget.style.display = "none" }} />
            )}
        </span>
    )
}

function mapFile(map: HologramMap): string {
    return `/games/anime-adventures/map-${mapSlug(map)}.webp`
}

function camera(map: HologramMap) {
    const c = map.cam as number[]
    return {
        position: [c[0], c[1], c[2]],
        right: [c[3], c[6], c[9]],
        up: [c[4], c[7], c[10]],
        back: [c[5], c[8], c[11]],
        span: Math.tan(((map.fov ?? 0) * Math.PI) / 360) * 2 * (map.crop ?? 1),
    }
}

function toUV(map: HologramMap, x: number, z: number): Point {
    if (!map.cam) return [(x - map.x) / map.size + 0.5, (z - map.z) / map.size + 0.5]

    const { position, right, up, back, span } = camera(map)
    const d = [x - position[0], (map.y ?? 0) - position[1], z - position[2]]
    const dot = (a: number[]) => a[0] * d[0] + a[1] * d[1] + a[2] * d[2]
    const scale = span * -dot(back)
    return [0.5 + dot(right) / scale, 0.5 - dot(up) / scale]
}

function fromUV(map: HologramMap, u: number, v: number): Point {
    if (!map.cam) return [map.x - map.size / 2 + u * map.size, map.z - map.size / 2 + v * map.size]

    const { position, right, up, back, span } = camera(map)
    const rx = (u - 0.5) * span
    const ry = -(v - 0.5) * span
    const ray = [0, 1, 2].map((axis) => right[axis] * rx + up[axis] * ry - back[axis])
    const t = ((map.y ?? 0) - position[1]) / ray[1]
    return [position[0] + ray[0] * t, position[2] + ray[2] * t]
}

function round(point: Point): Point {
    return [Math.round(point[0] * 100) / 100, Math.round(point[1] * 100) / 100]
}

function samePoints(a: Point[], b: Point[]): boolean {
    return a.length === b.length && a.every((point, i) => Math.abs(point[0] - b[i][0]) < 0.011 && Math.abs(point[1] - b[i][1]) < 0.011)
}

interface Command {
    id: string
    flag: string
    value: unknown
    at: number
}

/** A value asked for and not yet reported back. */
type Wanted = { value: unknown; at: number }

export function HologramEditor({
    data,
    robloxId,
    online,
    onRefresh,
}: {
    data: HologramData
    robloxId: string
    online: boolean
    onRefresh: () => void
}) {
    const [worldId, setWorldId] = React.useState(data.here ?? data.edit ?? data.maps[0]?.id ?? "")
    const [selected, setSelected] = React.useState("1")
    const [index, setIndex] = React.useState(0)
    const [wanted, setWanted] = React.useState<Record<string, Wanted>>({})
    const [error, setError] = React.useState<string | null>(null)
    const [zoom, setZoom] = React.useState(1)
    const [pan, setPan] = React.useState<Point>([0, 0])
    const [dragging, setDragging] = React.useState<{ slot: string; index: number; uv: Point } | null>(null)
    const [armed, setArmed] = React.useState(false)
    const frame = React.useRef<HTMLDivElement>(null)
    const content = React.useRef<HTMLDivElement>(null)
    const panning = React.useRef<{ x: number; y: number; moved: boolean } | null>(null)
    const outbox = React.useRef<Map<string, Command>>(new Map())

    const map = data.maps.find((each) => each.id === worldId) ?? data.maps[0]
    const world = map?.id ?? ""

    const call = React.useCallback(
        async (body: Record<string, unknown>) => {
            const res = await fetch(`/api/kaitan/accounts/${robloxId}/control`, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify(body),
            })
            const reply = await res.json().catch(() => ({}))
            if (!res.ok) throw new Error(reply?.error ?? `HTTP ${res.status}`)
            return reply as { command?: Command; pending?: Command[] }
        },
        [robloxId],
    )

    // same beat as the Control Script window: script polls fast, unconfirmed commands are repeated
    React.useEffect(() => {
        let alive = true
        const tick = () => {
            const repeat = [...outbox.current.values()]
            call({ action: "watch", repeat })
                .then((reply) => {
                    if (!alive || !reply.pending) return
                    const waiting = new Set(reply.pending.map((command) => command.id))
                    for (const command of repeat) if (!waiting.has(command.id)) outbox.current.delete(command.id)
                    for (const [id, command] of outbox.current) if (Date.now() - command.at > OUTBOX_MS) outbox.current.delete(id)
                })
                .catch(() => {})
            if (alive) onRefresh()
        }
        tick()
        const timer = setInterval(() => !document.hidden && tick(), 2500)
        return () => {
            alive = false
            clearInterval(timer)
        }
    }, [call, onRefresh])

    const reportedSpots = React.useCallback((id: string, slot: string): Point[] => data.spots[id]?.[slot] ?? [], [data.spots])

    // the script reported what we asked for = done; too long = show the real value again
    React.useEffect(() => {
        setWanted((current) => {
            let late = false
            let changed = false
            const next = { ...current }
            for (const [flag, want] of Object.entries(current)) {
                let done = false
                const spots = flag.match(/^HoloSpots_([1-6])_(.+)$/)
                const lock = flag.match(/^HoloLock_([1-6])_(.+)$/)
                if (spots) done = samePoints(reportedSpots(spots[2], spots[1]), JSON.parse(want.value as string))
                else if (lock) done = data.locks.includes(`${lock[2]}|${lock[1]}`) === want.value
                else if (flag === "HoloArea") done = data.area === want.value
                else if (flag === "AAPlacementMode") done = data.mode === want.value
                const stale = Date.now() - want.at > WAIT_MS
                if (done || stale) {
                    delete next[flag]
                    changed = true
                    if (!done) late = true
                }
            }
            if (late) setError("เกมยังไม่เปลี่ยนตามที่สั่ง ที่เห็นตอนนี้คือค่าจริงในเกม")
            return changed ? next : current
        })
    }, [data, reportedSpots])

    const send = async (flag: string, value: unknown, track = true) => {
        setError(null)
        if (track) setWanted((current) => ({ ...current, [flag]: { value, at: Date.now() } }))
        try {
            const { command } = await call({ action: "set", flag, value })
            if (command) {
                for (const [id, old] of outbox.current) if (old.flag === flag) outbox.current.delete(id)
                outbox.current.set(command.id, command)
            }
        } catch (err: any) {
            setWanted((current) => {
                const next = { ...current }
                delete next[flag]
                return next
            })
            setError(err?.message ?? "สั่งไม่สำเร็จ")
        }
    }

    const manual = (wanted.AAPlacementMode?.value ?? data.mode) === "Manual"
    const area = (wanted.HoloArea?.value ?? data.area) === true
    const spotsOf = (slot: string): Point[] => {
        const want = wanted[`HoloSpots_${slot}_${world}`]
        return want ? (JSON.parse(want.value as string) as Point[]) : reportedSpots(world, slot)
    }
    const lockedOf = (slot: string): boolean => {
        const want = wanted[`HoloLock_${slot}_${world}`]
        return want ? want.value === true : data.locks.includes(`${world}|${slot}`)
    }
    const canEdit = (slot: string) => online && !lockedOf(slot)
    const setSpots = (slot: string, list: Point[]) => send(`HoloSpots_${slot}_${world}`, JSON.stringify(list.map(round)))

    const placeAt = (slot: string, at: number, uv: Point) => {
        if (!canEdit(slot) || !map) return
        const list = [...spotsOf(slot)]
        list[Math.min(at, list.length)] = fromUV(map, uv[0], uv[1])
        setSpots(slot, list)
    }

    const removeSpot = (slot: string, at: number) => {
        if (!canEdit(slot)) return
        const list = spotsOf(slot).filter((_, i) => i !== at)
        setSpots(slot, list)
        if (slot === selected) setIndex(Math.max(0, Math.min(index, list.length - 1)))
    }

    const addSpot = (slot: string) => {
        if (!canEdit(slot) || !map || !frame.current || !content.current) return
        const list = spotsOf(slot)
        const size = content.current.clientWidth
        const last = list[list.length - 1]
        let uv: Point
        if (last) {
            const at = toUV(map, last[0], last[1])
            uv = [Math.min(at[0] + 26 / size, 1), at[1]]
        } else {
            const box = frame.current.getBoundingClientRect()
            const inner = content.current.getBoundingClientRect()
            uv = [(box.left + box.width / 2 - inner.left) / inner.width, (box.top + box.height / 2 - inner.top) / inner.height]
        }
        setSelected(slot)
        setIndex(list.length)
        placeAt(slot, list.length, uv)
    }

    const clearAll = () => {
        if (!online) return
        if (!armed) {
            setArmed(true)
            setTimeout(() => setArmed(false), 2500)
            return
        }
        setArmed(false)
        send(`HoloClear_${world}`, true, false)
        // the page shows them gone at once; locked slots keep theirs, like in the game
        for (const slot of SLOTS) {
            if (!lockedOf(slot) && spotsOf(slot).length > 0) {
                setWanted((current) => ({ ...current, [`HoloSpots_${slot}_${world}`]: { value: "[]", at: Date.now() } }))
            }
        }
    }

    const uvOf = (event: { clientX: number; clientY: number }): Point => {
        const box = (content.current as HTMLDivElement).getBoundingClientRect()
        return [Math.min(1, Math.max(0, (event.clientX - box.left) / box.width)), Math.min(1, Math.max(0, (event.clientY - box.top) / box.height))]
    }

    const clampPan = React.useCallback((next: Point, scale: number): Point => {
        const room = frame.current?.clientWidth ?? 0
        const min = room - room * scale
        return [Math.min(0, Math.max(min, next[0])), Math.min(0, Math.max(min, next[1]))]
    }, [])

    // wheel = zoom around the pointer; needs a non-passive listener or the page scrolls too
    const view = React.useRef({ zoom, pan })
    view.current = { zoom, pan }
    React.useEffect(() => {
        const element = frame.current
        if (!element) return
        const onWheel = (event: WheelEvent) => {
            event.preventDefault()
            const { zoom: old, pan: from } = view.current
            const scale = Math.min(4, Math.max(1, old * (event.deltaY < 0 ? 1.2 : 1 / 1.2)))
            const box = element.getBoundingClientRect()
            const px = event.clientX - box.left
            const py = event.clientY - box.top
            setZoom(scale)
            setPan(clampPan([px - ((px - from[0]) / old) * scale, py - ((py - from[1]) / old) * scale], scale))
        }
        element.addEventListener("wheel", onWheel, { passive: false })
        return () => element.removeEventListener("wheel", onWheel)
    }, [clampPan])

    const changeZoom = (scale: number) => {
        const room = frame.current?.clientWidth ?? 0
        const next = Math.min(4, Math.max(1, scale))
        setZoom(next)
        setPan(clampPan([room / 2 - ((room / 2 - pan[0]) / zoom) * next, room / 2 - ((room / 2 - pan[1]) / zoom) * next], next))
    }

    if (!map) return <p className="py-6 text-sm text-[var(--ac-muted)]">สคริปต์ยังไม่ได้ส่งข้อมูลแมพมา</p>

    const unitOf = (slot: string) => data.team.find((unit) => unit.slot === Number(slot))
    const waiting = Object.keys(wanted).length > 0

    const pickMap = (id: string) => {
        setWorldId(id)
        setIndex(0)
        setZoom(1)
        setPan([0, 0])
    }
    const mapsInOrder = [...data.maps].sort((a, b) => Number(b.id === data.here) - Number(a.id === data.here))

    return (
        <div className="space-y-4">
        <div className="-mx-1 flex gap-2.5 overflow-x-auto px-1 pb-1 [scrollbar-width:thin]" role="listbox" aria-label="เลือกแมพ">
            {mapsInOrder.map((each) => {
                const on = each.id === world
                const set = Object.values(data.spots[each.id] ?? {}).filter((list) => list.length > 0).length
                return (
                    <button
                        key={each.id}
                        type="button"
                        role="option"
                        aria-selected={on}
                        onClick={() => pickMap(each.id)}
                        className={`group relative h-[76px] w-36 shrink-0 overflow-hidden rounded-lg border text-left cursor-pointer transition-[border-color,box-shadow] ${
                            on ? "border-[var(--ac-accent)] shadow-[0_0_0_1px_var(--ac-accent)]" : "border-[var(--ac-line)] hover:border-white/20"
                        }`}
                    >
                        {/* eslint-disable-next-line @next/next/no-img-element */}
                        <img src={mapFile(each)} alt="" loading="lazy" draggable={false} onError={mapImageFallback(mapSlug(each))} className={`absolute inset-0 h-full w-full object-cover transition-[opacity,transform] duration-300 group-hover:scale-105 ${on ? "opacity-90" : "opacity-55 group-hover:opacity-75"}`} />
                        <span className="absolute inset-0 bg-gradient-to-t from-black/85 via-black/20 to-transparent" />
                        {each.id === data.here && (
                            <span className="absolute left-1.5 top-1.5 inline-flex items-center gap-1 rounded bg-black/70 px-1.5 py-0.5 text-[10px] text-emerald-300 backdrop-blur-sm">
                                <span className="h-1.5 w-1.5 rounded-full bg-emerald-400 animate-pulse" />
                                แมตช์นี้
                            </span>
                        )}
                        <span className="absolute inset-x-2 bottom-1.5">
                            <span className={`block truncate text-[12px] leading-tight ${on ? "text-white" : "text-white/80"}`}>{each.name}</span>
                            <span className="block text-[10px] tabular-nums text-white/45">{set > 0 ? `ตั้งแล้ว ${set} slot` : "ยังไม่ตั้ง"}</span>
                        </span>
                    </button>
                )
            })}
        </div>
        <div className="grid lg:grid-cols-[minmax(0,1fr)_18rem] gap-x-6 gap-y-5">
            <div className="min-w-0">
                <div
                    ref={frame}
                    className="relative aspect-square w-full overflow-hidden rounded-lg bg-black/40 touch-none select-none cursor-crosshair"
                    onPointerDown={(event) => {
                        if (event.button !== 0) return
                        panning.current = { x: event.clientX, y: event.clientY, moved: false }
                        event.currentTarget.setPointerCapture(event.pointerId)
                    }}
                    onPointerMove={(event) => {
                        const start = panning.current
                        if (!start) return
                        const dx = event.clientX - start.x
                        const dy = event.clientY - start.y
                        if (!start.moved && Math.hypot(dx, dy) < 3) return
                        start.moved = true
                        start.x = event.clientX
                        start.y = event.clientY
                        setPan((from) => clampPan([from[0] + dx, from[1] + dy], zoom))
                    }}
                    onPointerUp={(event) => {
                        const start = panning.current
                        panning.current = null
                        if (start && !start.moved) placeAt(selected, manual ? index : 0, uvOf(event))
                    }}
                    onContextMenu={(event) => event.preventDefault()}
                >
                    <div
                        ref={content}
                        className="absolute"
                        style={{ width: `${zoom * 100}%`, height: `${zoom * 100}%`, left: pan[0], top: pan[1] }}
                    >
                        <div className="absolute inset-0 flex items-center justify-center text-xs text-[var(--ac-muted)]">
                            ไม่มีรูปแมพ {map.name}
                        </div>
                        {/* eslint-disable-next-line @next/next/no-img-element */}
                        <img
                            key={map.id}
                            src={mapFile(map)}
                            alt={map.name}
                            className="absolute inset-0 w-full h-full"
                            draggable={false}
                            onError={mapImageFallback(mapSlug(map))}
                        />

                        {SLOTS.flatMap((slot) => {
                            const color = SLOT_COLORS[Number(slot) - 1]
                            const list = spotsOf(slot)
                            const shown = manual ? list : list.slice(0, 1)
                            const range = unitOf(slot)?.range ?? 0

                            return shown.map((point, i) => {
                                const held = dragging && dragging.slot === slot && dragging.index === i
                                const uv = held ? dragging.uv : toUV(map, point[0], point[1])
                                const on = slot === selected && i === (manual ? index : 0)
                                let width = 0
                                let height = 0
                                if (area && range > 0) {
                                    const base = toUV(map, point[0], point[1])
                                    const a = toUV(map, point[0], point[1] + range)
                                    const b = toUV(map, point[0] + range, point[1])
                                    width = 2 * Math.max(Math.abs(a[0] - base[0]), Math.abs(b[0] - base[0]))
                                    height = 2 * Math.max(Math.abs(a[1] - base[1]), Math.abs(b[1] - base[1]))
                                }

                                return (
                                    <React.Fragment key={`${slot}-${i}`}>
                                        {width > 0 && (
                                            <span
                                                className="absolute rounded-full pointer-events-none -translate-x-1/2 -translate-y-1/2"
                                                style={{
                                                    left: `${uv[0] * 100}%`,
                                                    top: `${uv[1] * 100}%`,
                                                    width: `${width * 100}%`,
                                                    height: `${height * 100}%`,
                                                    background: `${color}1f`,
                                                    border: `1px solid ${color}80`,
                                                }}
                                            />
                                        )}
                                        <button
                                            type="button"
                                            aria-label={`Slot ${slot} จุด ${i + 1}`}
                                            className={`absolute -translate-x-1/2 -translate-y-1/2 rounded-full bg-[#0c0d10]/90 flex items-center justify-center tabular-nums transition-[width,height] ${
                                                canEdit(slot) ? "cursor-grab active:cursor-grabbing" : "cursor-pointer"
                                            } ${on ? "w-9 h-9 text-[13px] z-20" : "w-7 h-7 text-[11px] z-10"}`}
                                            style={{
                                                left: `${uv[0] * 100}%`,
                                                top: `${uv[1] * 100}%`,
                                                color,
                                                border: `2px solid ${color}`,
                                                boxShadow: on ? `0 0 0 4px ${color}40` : undefined,
                                                touchAction: "none",
                                            }}
                                            onPointerDown={(event) => {
                                                event.stopPropagation()
                                                if (event.button !== 0) return
                                                setSelected(slot)
                                                setIndex(i)
                                                if (!canEdit(slot)) return
                                                event.currentTarget.setPointerCapture(event.pointerId)
                                                setDragging({ slot, index: i, uv: uvOf(event) })
                                            }}
                                            onPointerMove={(event) => {
                                                if (held) setDragging({ slot, index: i, uv: uvOf(event) })
                                            }}
                                            onPointerUp={(event) => {
                                                event.stopPropagation()
                                                if (!held) return
                                                const end = dragging.uv
                                                const start = toUV(map, point[0], point[1])
                                                setDragging(null)
                                                if (Math.hypot(end[0] - start[0], end[1] - start[1]) > 0.002) placeAt(slot, i, uvOf(event))
                                            }}
                                            onContextMenu={(event) => {
                                                event.preventDefault()
                                                event.stopPropagation()
                                                if (manual) removeSpot(slot, i)
                                            }}
                                        >
                                            <Portrait name={unitOf(slot)?.name} slot={slot} rounded="rounded-full" className="pointer-events-none h-full w-full" />
                                            {manual && list.length > 1 && (
                                                <span className="absolute -right-1 -bottom-1 min-w-3 h-3 px-0.5 rounded-full text-[8px] leading-3 text-center text-black" style={{ background: color }}>
                                                    {i + 1}
                                                </span>
                                            )}
                                        </button>
                                    </React.Fragment>
                                )
                            })
                        })}
                    </div>

                    <div
                        className="absolute right-2.5 bottom-2.5 flex items-center rounded-md bg-[#0c0d10]/85 text-xs"
                        onPointerDown={(event) => event.stopPropagation()}
                        onPointerUp={(event) => event.stopPropagation()}
                    >
                        <button type="button" className="w-7 h-7 cursor-pointer hover:text-white text-white/70" onClick={() => changeZoom(zoom / 1.25)} aria-label="ซูมออก">
                            −
                        </button>
                        <span className="w-10 text-center tabular-nums text-white/60">{Math.round(zoom * 100)}%</span>
                        <button type="button" className="w-7 h-7 cursor-pointer hover:text-white text-white/70" onClick={() => changeZoom(zoom * 1.25)} aria-label="ซูมเข้า">
                            +
                        </button>
                    </div>
                </div>
                <p className="mt-2 text-[11px] text-[var(--ac-muted)]">
                    คลิกที่ว่าง = ย้ายจุดที่เลือกมาตรงนั้น · ลากหมุดได้ · ลูกกลิ้ง = ซูม · ลากพื้นที่ว่าง = เลื่อนภาพ
                    {manual && " · คลิกขวาที่หมุด = ลบจุด"}
                </p>
            </div>

            <div className="min-w-0 self-start rounded-xl border border-[var(--ac-line)] bg-white/[0.02] p-4">
                <div className="flex items-baseline justify-between gap-3">
                    <h3 className="truncate text-[15px] tracking-tight">{map.name}</h3>
                    {map.id === data.here && <span className="shrink-0 text-[11px] text-emerald-300">แมตช์นี้</span>}
                </div>

                <div className="mt-3 grid grid-cols-2 rounded-lg bg-black/30 p-1 text-xs">
                    {(["Auto", "Manual"] as const).map((mode) => {
                        const on = (mode === "Manual") === manual
                        return (
                            <button
                                key={mode}
                                type="button"
                                disabled={!online}
                                onClick={() => !on && send("AAPlacementMode", mode)}
                                className={`rounded-md py-1.5 transition-colors cursor-pointer disabled:cursor-default ${on ? "bg-white text-[#070a12] font-medium" : "text-[var(--ac-dim)] hover:text-white"}`}
                            >
                                {mode}
                            </button>
                        )
                    })}
                </div>
                <p className="mt-2 text-[11px] leading-snug text-[var(--ac-muted)]">
                    {manual ? "ตั้งกี่จุด = วางเท่านั้น กด + เพื่อเพิ่มจุด" : "จุดละ slot ตัวที่เหลือวางรอบๆ จุดนั้น"}
                </p>

                <ul className="mt-3 space-y-1">
                    {SLOTS.map((slot) => {
                        const color = SLOT_COLORS[Number(slot) - 1]
                        const list = spotsOf(slot)
                        const locked = lockedOf(slot)
                        const first = list[0]
                        const on = slot === selected

                        return (
                            <li
                                key={slot}
                                className={`group -mx-2 flex items-center gap-3 rounded-lg px-2 py-2 cursor-pointer transition-colors ${on ? "bg-white/[0.05]" : "hover:bg-white/[0.025]"}`}
                                onClick={() => {
                                    setSelected(slot)
                                    setIndex(0)
                                }}
                            >
                                <span className="relative shrink-0">
                                    <Portrait name={unitOf(slot)?.name} slot={slot} className="h-10 w-10 border-2 text-sm" />
                                    <span className="absolute -left-1 -top-1 grid h-4 w-4 place-items-center rounded-full text-[9px] font-semibold tabular-nums text-black" style={{ background: color }}>
                                        {slot}
                                    </span>
                                </span>
                                <div className="flex-1 min-w-0">
                                    <div className="text-[13px] truncate">{unitOf(slot)?.name ?? `Slot ${slot}`}</div>
                                    <div className="text-[11px] tabular-nums text-[var(--ac-muted)] truncate">
                                        {!first ? "ยังไม่ตั้ง" : manual ? `${list.length} จุด` : `X ${Math.round(first[0])}  Z ${Math.round(first[1])}`}
                                    </div>
                                </div>
                                {manual && !locked && online && (
                                    <button
                                        type="button"
                                        aria-label="เพิ่มจุด"
                                        className="p-1 cursor-pointer text-white/45 hover:text-white"
                                        onClick={(event) => {
                                            event.stopPropagation()
                                            addSpot(slot)
                                        }}
                                    >
                                        <Plus className="w-3.5 h-3.5" />
                                    </button>
                                )}
                                {first && !locked && online && (
                                    <button
                                        type="button"
                                        aria-label="ลบจุดของ slot นี้"
                                        className="p-1 cursor-pointer text-white/45 hover:text-rose-300"
                                        onClick={(event) => {
                                            event.stopPropagation()
                                            setSpots(slot, [])
                                        }}
                                    >
                                        <X className="w-3.5 h-3.5" />
                                    </button>
                                )}
                                <button
                                    type="button"
                                    disabled={!online}
                                    aria-label={locked ? "ปลดล็อก" : "ล็อก"}
                                    className="p-1 mr-1 cursor-pointer disabled:cursor-default"
                                    style={{ color: locked ? color : "rgba(255,255,255,0.35)" }}
                                    onClick={(event) => {
                                        event.stopPropagation()
                                        send(`HoloLock_${slot}_${world}`, !locked)
                                    }}
                                >
                                    {locked ? <Lock className="w-3.5 h-3.5" /> : <LockOpen className="w-3.5 h-3.5" />}
                                </button>
                            </li>
                        )
                    })}
                </ul>

                <div className="mt-3 flex items-center justify-between gap-3 text-xs">
                    <label className="flex items-center gap-2 cursor-pointer text-[var(--ac-dim)]">
                        <input
                            type="checkbox"
                            className="accent-[#23afdc] cursor-pointer"
                            checked={area}
                            disabled={!online}
                            onChange={(event) => send("HoloArea", event.target.checked)}
                        />
                        แสดงระยะยิง
                    </label>
                    <button type="button" disabled={!online} onClick={clearAll} className="cursor-pointer text-rose-300/80 hover:text-rose-300 disabled:cursor-default disabled:opacity-40">
                        {armed ? "กดอีกครั้งเพื่อล้าง" : "ล้างทั้งแมพ"}
                    </button>
                </div>

                <p className={`mt-3 text-[11px] ${error ? "text-rose-300/90" : "text-[var(--ac-muted)]"}`}>
                    {error ?? (!online ? "สคริปต์ออฟไลน์อยู่ ดูได้อย่างเดียว" : waiting ? "กำลังส่งเข้าเกม..." : "ตรงกับในเกม")}
                </p>
            </div>
        </div>
        </div>
    )
}
