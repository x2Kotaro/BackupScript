"use client"

import React from "react"
import { usePolling } from "@/hooks/use-polling"
import Link from "next/link"
import Image from "next/image"
import { ArrowLeft, ChevronRight, Egg, FileCode2, Gamepad2, Loader2, Play, RefreshCw, Search } from "lucide-react"
import { AccountShell } from "@/components/account/shell"
import { ProgressBar, StatCard, StatusChip, formatUptime, timeAgo } from "@/components/account/bits"
import { ReportCells, type GameReportData } from "@/components/account/game-report"
import { KaitanGlobalSettings } from "@/components/account/kaitan-global"
import { FarmButton } from "@/components/account/farm-button"
import { KaitanCarry } from "@/components/account/kaitan-carry"

interface Part {
    key: string
    label: string
    percent: number
    done: boolean
}

type Mode = "manual" | "kaitan"

// Manual first: it is the plain way to run the script, Kaitan the specialised one.
const MODES: { key: Mode; label: string }[] = [
    { key: "manual", label: "แบบธรรมดา" },
    { key: "kaitan", label: "ไก่ตัน" },
]

function modeFromUrl(): Mode | null {
    if (typeof window === "undefined") return null
    const value = new URLSearchParams(window.location.search).get("mode")
    return value === "manual" || value === "kaitan" ? value : null
}

function gameFromUrl(): string | null {
    if (typeof window === "undefined") return null
    return new URLSearchParams(window.location.search).get("game") || null
}

interface GameRow {
    key: string
    name: string
    title: string | null
    icon: string | null
    cover: string | null
    placeId: string
    settings: boolean
    total: number
    online: number
    done: number
}

interface AccountRow {
    robloxId: string
    mode?: Mode
    game?: string
    robloxName: string | null
    displayName: string | null
    avatarUrl: string | null
    phase: string | null
    action: string | null
    onboarding: string | null
    progress: number
    done: boolean
    online: boolean
    uptime: number
    players: number
    lastSeenAt: string
    state: {
        Rebirth?: number
        Eggs?: number
        Money?: number
        Rarity?: string
        Type?: string
        Level?: number
        Gene?: number
        MoneyMult?: number
        Roster?: number
        Tower?: number
        Feeders?: number
        Recycler?: number
        // another game's own cells, already formatted by its script
        Game?: string
        // Kaitan script waiting for / running after "Start farm" (absent = no such switch)
        Farming?: boolean
        // mother-child carry, as the script reports it
        Carry?: { role?: "mother" | "child"; room?: number; done?: boolean; jinwoo?: boolean }
        Stats?: { label: string; value: string; hint?: string }[]
        Report?: GameReportData
    }
    parts?: Part[]
}

type Filter = "all" | "running" | "done" | "offline"

const REFRESH_MS = 10_000

function money(value: number | undefined): string {
    const n = value ?? 0
    const units = ["", "K", "M", "B", "T"]
    let v = n
    let i = 0

    while (Math.abs(v) >= 1000 && i < units.length - 1) {
        v /= 1000
        i += 1
    }

    return (i === 0 ? Math.round(v).toString() : v.toFixed(2)) + units[i]
}

export default function ScriptAccountsPage() {
    const [rows, setRows] = React.useState<AccountRow[]>([])
    const [mode, setMode] = React.useState<Mode | null>(null)
    const [loading, setLoading] = React.useState(true)
    const [refreshing, setRefreshing] = React.useState(false)
    const [filter, setFilter] = React.useState<Filter>("all")
    const [query, setQuery] = React.useState("")
    const [games, setGames] = React.useState<GameRow[]>([])
    // robloxId -> what was just asked for, until the script's report agrees
    const [farmSent, setFarmSent] = React.useState<Record<string, { start: boolean; at: number }>>({})
    const [bulkBusy, setBulkBusy] = React.useState(false)
    // Kaitan is per game: the tab opens on a game picker, then shows only that game.
    const [game, setGame] = React.useState<string | null>(() => gameFromUrl())

    const load = React.useCallback(async (quiet = false) => {
        if (!quiet) setRefreshing(true)

        try {
            const [res, gameRes] = await Promise.all([
                fetch("/api/kaitan/accounts"),
                fetch("/api/kaitan/games").catch(() => null),
            ])

            if (gameRes?.ok) {
                const data = await gameRes.json()
                setGames(data.games ?? [])
            }

            if (res.ok) {
                const data = await res.json()

                const accounts: AccountRow[] = data.accounts ?? []

                setRows(accounts)
                // First load picks the tab: the one in the URL, else whichever
                // mode actually has accounts, so a Kaitan-only user does not land
                // on an empty แบบธรรมดา tab.
                setMode((current) => {
                    if (current) return current
                    const counts = data.counts ?? {}
                    return modeFromUrl() ?? (counts.manual > 0 || !(counts.kaitan > 0) ? "manual" : "kaitan")
                })
            }
        } catch {
            // a dropped poll is not worth an error state; the next one is ten
            // seconds away and the page keeps showing the last good data
        } finally {
            setLoading(false)
            setRefreshing(false)
        }
    }, [])

    React.useEffect(() => {
        load()
    }, [load])

    // paused while the tab is hidden; one catch-up load when it comes back
    usePolling(() => load(true), REFRESH_MS)

    const activeMode: Mode = mode ?? "manual"
    const isKaitan = activeMode === "kaitan"
    const selectedGame = isKaitan && game ? games.find((g) => g.key === game) ?? null : null
    const picking = isKaitan && !game
    const modeRows = rows.filter(
        (row) => (row.mode ?? "kaitan") === activeMode && (!isKaitan || !game || (row.game ?? "gfc") === game),
    )
    const countOf = (m: Mode) => rows.filter((row) => (row.mode ?? "kaitan") === m).length

    const summary = {
        total: modeRows.length,
        online: modeRows.filter((row) => row.online).length,
        offline: modeRows.filter((row) => !row.online).length,
        done: modeRows.filter((row) => row.done).length,
        averageProgress:
            modeRows.length === 0 ? 0 : modeRows.reduce((sum, row) => sum + row.progress, 0) / modeRows.length,
    }

    const switchMode = (next: Mode) => {
        setMode(next)
        // A manual run is never "done", so that filter has nothing to show there.
        if (next === "manual" && filter === "done") setFilter("all")
        try {
            const url = new URL(window.location.href)
            url.searchParams.set("mode", next)
            window.history.replaceState(null, "", url)
        } catch {
            // the tab still switches; it just is not remembered in the URL
        }
    }

    const farmState = (row: AccountRow): { farming: boolean; sending: boolean } | null => {
        if (typeof row.state?.Farming !== "boolean") return null
        const sent = farmSent[row.robloxId]
        const sending = !!sent && sent.start !== row.state.Farming && Date.now() - sent.at < 60_000
        return { farming: row.state.Farming, sending }
    }

    const setFarm = async (row: AccountRow, start: boolean) => {
        setFarmSent((m) => ({ ...m, [row.robloxId]: { start, at: Date.now() } }))
        try {
            await fetch(`/api/kaitan/accounts/${row.robloxId}/farm`, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ start }),
            })
        } catch {
            // the row keeps showing "sending" until the next poll says otherwise
        }
        setTimeout(() => load(true), 5_000)
    }

    const waitingRows = modeRows.filter((row) => row.online && row.state?.Farming === false)

    const startAll = async () => {
        if (!game) return
        setBulkBusy(true)
        const now = Date.now()
        setFarmSent((m) => ({ ...m, ...Object.fromEntries(waitingRows.map((row) => [row.robloxId, { start: true, at: now }])) }))
        try {
            await fetch("/api/kaitan/farm", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ game, start: true }),
            })
        } finally {
            setBulkBusy(false)
            setTimeout(() => load(true), 5_000)
        }
    }

    const pickGame = (next: string | null) => {
        setGame(next)
        setQuery("")
        try {
            const url = new URL(window.location.href)
            if (next) url.searchParams.set("game", next)
            else url.searchParams.delete("game")
            window.history.replaceState(null, "", url)
        } catch {
            // the game still switches; it just is not remembered in the URL
        }
    }

    const visible = modeRows.filter((row) => {
        if (filter === "running" && (!row.online || row.done)) return false
        if (filter === "done" && !row.done) return false
        if (filter === "offline" && row.online) return false

        if (query.trim() !== "") {
            const needle = query.trim().toLowerCase()
            const hay = `${row.robloxId} ${row.robloxName ?? ""} ${row.displayName ?? ""}`.toLowerCase()

            if (!hay.includes(needle)) return false
        }

        return true
    })

    const filters: { key: Filter; label: string }[] = isKaitan
        ? [
            { key: "all", label: "ทั้งหมด" },
            { key: "running", label: "กำลังรัน" },
            { key: "done", label: "เสร็จแล้ว" },
            { key: "offline", label: "ออฟไลน์" },
        ]
        : [
            { key: "all", label: "ทั้งหมด" },
            { key: "running", label: "ออนไลน์" },
            { key: "offline", label: "ออฟไลน์" },
        ]

    return (
        <AccountShell
            title="ข้อมูลสคริปต์"
            subtitle={
                picking
                    ? "เลือกเกมที่ต้องการดูไก่ตัน"
                    : isKaitan
                        ? "สถานะทุกบัญชีที่สคริปต์กำลังปั้นให้"
                        : "สถานะทุกบัญชีที่รันสคริปต์แบบธรรมดา"
            }
            action={
                <button
                    onClick={() => load()}
                    className="flex items-center gap-2 px-3 py-1.5 rounded-lg text-xs bg-white/5 border border-[var(--ac-line)] hover:bg-white/10 transition-colors cursor-pointer"
                >
                    <RefreshCw className={`w-3.5 h-3.5 ${refreshing ? "animate-spin" : ""}`} />
                    รีเฟรช
                </button>
            }
        >
            {loading ? (
                <div className="flex items-center justify-center py-24 text-[var(--ac-muted)]">
                    <Loader2 className="w-5 h-5 animate-spin" />
                </div>
            ) : (
                <div className="space-y-6 max-w-6xl">
                    {/* mode tabs */}
                    <div className="flex items-center gap-1 p-1 rounded-xl border border-[var(--ac-line)] bg-[var(--ac-card)] w-fit">
                        {MODES.map(({ key, label }) => (
                            <button
                                key={key}
                                onClick={() => switchMode(key)}
                                className={`flex items-center gap-2 px-4 py-2 rounded-lg text-sm transition-colors cursor-pointer ${activeMode === key
                                    ? "bg-[#23afdc] text-white"
                                    : "text-[var(--ac-dim)] hover:text-white hover:bg-white/[0.04]"
                                    }`}
                            >
                                {label}
                                <span
                                    className={`text-[10px] tabular-nums px-1.5 py-0.5 rounded ${activeMode === key ? "bg-black/10" : "bg-white/[0.06]"}`}
                                >
                                    {countOf(key)}
                                </span>
                            </button>
                        ))}
                    </div>

                    {picking ? (
                        <GamePicker games={games} onPick={pickGame} />
                    ) : (
                    <>
                    {isKaitan && (
                        <div className="flex items-center gap-3">
                            <button
                                onClick={() => pickGame(null)}
                                className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs bg-white/5 border border-[var(--ac-line)] hover:bg-white/10 transition-colors cursor-pointer"
                            >
                                <ArrowLeft className="w-3.5 h-3.5" />
                                เปลี่ยนเกม
                            </button>
                            <GameIcon game={selectedGame} size={32} />
                            <div className="min-w-0 flex-1">
                                <div className="text-sm truncate">{selectedGame?.name ?? game}</div>
                                {selectedGame?.title && (
                                    <div className="text-[11px] text-[var(--ac-muted)] truncate">{selectedGame.title}</div>
                                )}
                            </div>
                            {waitingRows.length > 0 && (
                                <button
                                    onClick={startAll}
                                    disabled={bulkBusy}
                                    className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs btn-brand disabled:opacity-50 transition-colors cursor-pointer shrink-0"
                                >
                                    {bulkBusy ? <Loader2 className="w-3.5 h-3.5 animate-spin" /> : <Play className="w-3.5 h-3.5" />}
                                    เริ่มฟาร์มทั้งหมด ({waitingRows.length})
                                </button>
                            )}
                        </div>
                    )}

                    {isKaitan ? (
                        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
                            <StatCard label="ทั้งหมด" value={summary.total} icon={<Egg className="w-4 h-4" />} />
                            <StatCard label="กำลังรัน" value={summary.online} />
                            <StatCard label="เสร็จแล้ว" value={summary.done} />
                            <StatCard label="เฉลี่ย" value={`${summary.averageProgress.toFixed(1)}%`} />
                        </div>
                    ) : (
                        <div className="grid grid-cols-3 gap-4">
                            <StatCard label="ทั้งหมด" value={summary.total} icon={<FileCode2 className="w-4 h-4" />} />
                            <StatCard label="ออนไลน์" value={summary.online} />
                            <StatCard label="ออฟไลน์" value={summary.offline} />
                        </div>
                    )}

                    {isKaitan && game === "anime-zero" && <KaitanGlobalSettings />}
                    {isKaitan && game === "anime-zero" && (
                        <KaitanCarry
                            game="anime-zero"
                            accounts={modeRows.map((row) => ({
                                robloxId: row.robloxId,
                                name: row.displayName ?? row.robloxName ?? row.robloxId,
                                avatarUrl: row.avatarUrl,
                                online: row.online,
                                farming: row.state?.Farming,
                                carry: row.state?.Carry ?? null,
                            }))}
                            onStarted={() => setTimeout(() => load(true), 5_000)}
                        />
                    )}

                    {/* filter row */}
                    <div className="flex flex-col sm:flex-row gap-3 sm:items-center justify-between">
                        <div className="flex items-center rounded-lg overflow-hidden border border-[var(--ac-line)] bg-[var(--ac-card)] w-fit">
                            {filters.map(({ key, label }) => (
                                <button
                                    key={key}
                                    onClick={() => setFilter(key)}
                                    className={`px-3 py-1.5 text-xs transition-colors cursor-pointer border-r border-[var(--ac-line)] last:border-r-0 ${filter === key
                                        ? "text-white bg-white/[0.07]"
                                        : "text-[var(--ac-dim)] hover:text-white hover:bg-white/[0.04]"
                                        }`}
                                >
                                    {label}
                                </button>
                            ))}
                        </div>

                        <div className="relative sm:w-64">
                            <Search className="w-3.5 h-3.5 absolute left-3 top-1/2 -translate-y-1/2 text-[var(--ac-muted)]" />
                            <input
                                value={query}
                                onChange={(e) => setQuery(e.target.value)}
                                placeholder="ค้นหาชื่อหรือ ID"
                                className="w-full pl-9 pr-3 py-1.5 rounded-lg text-xs bg-[var(--ac-card)] border border-[var(--ac-line)] outline-none focus:border-white/40 transition-colors"
                            />
                        </div>
                    </div>

                    {/* rows */}
                    {visible.length === 0 ? (
                        <div className="ac-card py-16 text-center">
                            {isKaitan
                                ? <Egg className="w-8 h-8 mx-auto mb-3 text-[var(--ac-muted)]" />
                                : <FileCode2 className="w-8 h-8 mx-auto mb-3 text-[var(--ac-muted)]" />}
                            <p className="text-sm text-[var(--ac-dim)]">
                                {modeRows.length === 0
                                    ? `ยังไม่มีบัญชี${isKaitan ? `ไก่ตัน${selectedGame ? ` ${selectedGame.name}` : ""}` : "แบบธรรมดา"}ส่งข้อมูลเข้ามา`
                                    : "ไม่พบบัญชีตามเงื่อนไข"}
                            </p>
                            {modeRows.length === 0 && (
                                <Link
                                    href="/account/settings"
                                    className="inline-block mt-3 text-xs text-white hover:underline"
                                >
                                    ตั้งค่า API Key
                                </Link>
                            )}
                        </div>
                    ) : (
                        <div className="space-y-3">
                            {visible.map((row) => (
                                <div key={row.robloxId} className="ac-card p-4 sm:p-5">
                                    <div className="flex flex-col lg:flex-row lg:items-center gap-4">
                                        {/* profile */}
                                        <div className="flex items-center gap-3 min-w-0 lg:w-64 shrink-0">
                                            {row.avatarUrl ? (
                                                <Image
                                                    src={row.avatarUrl}
                                                    alt=""
                                                    width={44}
                                                    height={44}
                                                    className="rounded-full bg-white/5 shrink-0"
                                                    unoptimized
                                                />
                                            ) : (
                                                <div className="w-11 h-11 rounded-full bg-white/5 shrink-0" />
                                            )}
                                            <div className="min-w-0">
                                                <div className="text-sm truncate">
                                                    {row.displayName ?? row.robloxName ?? row.robloxId}
                                                </div>
                                                <div className="text-[11px] text-[var(--ac-muted)] truncate">
                                                    @{row.robloxName ?? "unknown"} · {row.robloxId}
                                                    {row.state?.Game ? ` · ${row.state.Game}` : ""}
                                                    {row.state?.Carry?.role === "mother" ? " · ตัวแบก" : ""}
                                                    {row.state?.Carry?.role === "child" ? (row.state.Carry.done ? " · ไก่ที่แบก (ได้ Jinwoo แล้ว)" : " · ไก่ที่แบก") : ""}
                                                </div>
                                            </div>
                                        </div>

                                        {/* basics */}
                                        {row.state?.Report ? (
                                            <ReportCells game={row.state.Game} report={row.state.Report} />
                                        ) : Array.isArray(row.state?.Stats) ? (
                                        <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 flex-1 min-w-0">
                                            {row.state.Stats.map((stat, index) => (
                                                <Cell key={index} label={stat.label} value={stat.value} hint={stat.hint} />
                                            ))}
                                        </div>
                                        ) : (
                                        <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 flex-1 min-w-0">
                                            <Cell label="Rebirth" value={`${row.state?.Rebirth ?? 0}`} hint={`x${(row.state?.MoneyMult ?? 1).toFixed(2)}`} />
                                            <Cell
                                                label="Eggs"
                                                value={(row.state?.Eggs ?? 0).toLocaleString()}
                                                hint="unhatched"
                                            />
                                            <Cell
                                                label="Champion"
                                                value={row.state?.Rarity ?? "none"}
                                                hint={`Lv${row.state?.Level ?? 0} · genes ${row.state?.Gene ?? 0}%`}
                                            />
                                            <Cell label="Money" value={money(row.state?.Money)} hint={`${row.state?.Roster ?? 0} chickens`} />
                                        </div>
                                        )}

                                        {/* status + link */}
                                        <div className="flex items-center gap-4 lg:w-72 shrink-0">
                                            <div className="flex-1 min-w-0">
                                                <div className="flex items-center gap-2 mb-1.5">
                                                    <StatusChip online={row.online} done={isKaitan && row.done} />
                                                    <span className="text-[11px] text-[var(--ac-muted)] truncate">
                                                        {row.online ? formatUptime(row.uptime) : timeAgo(row.lastSeenAt)}
                                                    </span>
                                                </div>
                                                {/* A manual run has no goal, so there is no progress to draw. */}
                                                {isKaitan && <ProgressBar value={row.progress} />}
                                                {(isKaitan || row.action) && (
                                                    <div className="mt-1.5 text-[11px] text-[var(--ac-muted)] truncate">
                                                        {isKaitan ? row.phase ?? "-" : ""}
                                                        {row.action ? `${isKaitan ? " · " : ""}${row.action}` : ""}
                                                    </div>
                                                )}
                                            </div>

                                            {isKaitan && row.online && (() => {
                                                const farm = farmState(row)
                                                if (!farm) return null
                                                return (
                                                    <FarmButton
                                                        farming={farm.farming}
                                                        sending={farm.sending}
                                                        onClick={() => setFarm(row, !farm.farming)}
                                                    />
                                                )
                                            })()}

                                            <Link
                                                href={`/account/kaitan/${row.robloxId}?mode=${activeMode}`}
                                                className="flex items-center gap-1 px-3 py-2 rounded-lg text-xs bg-white/5 border border-[var(--ac-line)] hover:bg-white/10 transition-colors shrink-0"
                                            >
                                                ข้อมูล
                                                <ChevronRight className="w-3.5 h-3.5" />
                                            </Link>
                                        </div>
                                    </div>
                                </div>
                            ))}
                        </div>
                    )}
                    </>
                    )}
                </div>
            )}
        </AccountShell>
    )
}

function GameIcon({ game, size }: { game: GameRow | null; size: number }) {
    return game?.icon ? (
        // Roblox's own icon, straight from its CDN
        // eslint-disable-next-line @next/next/no-img-element
        <img
            src={game.icon}
            alt=""
            width={size}
            height={size}
            className="rounded-lg bg-white/5 shrink-0 object-cover"
            style={{ width: size, height: size }}
        />
    ) : (
        <div
            className="rounded-lg bg-white/5 shrink-0 flex items-center justify-center text-[var(--ac-muted)]"
            style={{ width: size, height: size }}
        >
            <Gamepad2 className="w-1/2 h-1/2" />
        </div>
    )
}

function GamePicker({ games, onPick }: { games: GameRow[]; onPick: (key: string) => void }) {
    if (games.length === 0) {
        return (
            <div className="ac-card py-16 text-center">
                <Gamepad2 className="w-8 h-8 mx-auto mb-3 text-[var(--ac-muted)]" />
                <p className="text-sm text-[var(--ac-dim)]">กำลังโหลดรายชื่อเกม</p>
            </div>
        )
    }

    return (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4 sm:gap-5">
            {games.map((g) => (
                <button
                    key={g.key}
                    onClick={() => onPick(g.key)}
                    className="ac-card group overflow-hidden p-2 text-left transition-[border-color,transform,box-shadow] duration-200 hover:-translate-y-0.5 hover:border-[#23afdc]/50 hover:shadow-xl hover:shadow-black/30 cursor-pointer"
                >
                    <div className="relative aspect-[16/8] w-full overflow-hidden rounded-xl bg-[#101522]">
                        {g.cover || g.icon ? (
                            // eslint-disable-next-line @next/next/no-img-element
                            <img
                                src={g.cover || g.icon || ""}
                                alt={g.name}
                                className="h-full w-full object-cover"
                            />
                        ) : (
                            <div className="absolute inset-0 flex items-center justify-center text-[var(--ac-muted)]">
                                <Gamepad2 className="h-12 w-12" />
                            </div>
                        )}
                        <div className="absolute inset-0 bg-gradient-to-t from-black/90 via-black/15 to-transparent" />
                        <span className="absolute left-3 top-3 rounded-full border border-white/15 bg-black/45 px-2.5 py-1 text-[10px] font-semibold tracking-wide text-white/85 backdrop-blur-sm">ROBLOX GAME</span>
                        {g.online > 0 && (
                            <span className="absolute right-3 top-3 flex items-center gap-1.5 rounded-full border border-emerald-300/20 bg-black/65 px-2.5 py-1 text-[10px] font-medium text-emerald-200 backdrop-blur-sm">
                                <span className="w-1.5 h-1.5 rounded-full bg-emerald-400" />
                                {g.online} รัน
                            </span>
                        )}
                        <div className="absolute inset-x-4 bottom-4 flex items-end justify-between gap-3">
                            <div className="min-w-0">
                                <h2 className="truncate text-lg font-bold tracking-tight text-white sm:text-xl">{g.name}</h2>
                                {g.title && <p className="mt-1 truncate text-xs text-white/70">{g.title}</p>}
                            </div>
                            <span className="grid h-9 w-9 shrink-0 place-items-center rounded-full border border-white/20 bg-white/10 text-white transition-colors group-hover:bg-[#23afdc]/80"><ChevronRight className="h-4 w-4" /></span>
                        </div>
                    </div>
                    <div className="flex items-center justify-between gap-3 px-2 pb-1 pt-3 text-xs">
                        <span className="text-[var(--ac-dim)]">{g.total > 0 ? `${g.total} บัญชี` : "ยังไม่มีบัญชี"}</span>
                        <span className="text-[var(--ac-muted)]">{g.done} เสร็จแล้ว</span>
                    </div>
                </button>
            ))}
        </div>
    )
}

function Cell({ label, value, hint }: { label: string; value: string; hint?: string }) {
    return (
        <div className="min-w-0">
            <div className="text-[10px] uppercase tracking-tight text-[var(--ac-muted)]">{label}</div>
            <div className="text-sm truncate tabular-nums">{value}</div>
            {hint && <div className="text-[10px] text-[var(--ac-muted)] truncate">{hint}</div>}
        </div>
    )
}
