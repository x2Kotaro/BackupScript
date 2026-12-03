"use client"

import React from "react"
import { usePolling } from "@/hooks/use-polling"
import Link from "next/link"
import Image from "next/image"
import { useRouter } from "next/navigation"
import { swalConfirm } from "@/lib/swal"
import {
    Area,
    AreaChart,
    CartesianGrid,
    ResponsiveContainer,
    Tooltip,
    XAxis,
    YAxis,
} from "recharts"
import { ArrowLeft, ExternalLink, LayoutDashboard, Loader2, Power, RefreshCw, SlidersHorizontal, Trash2 } from "lucide-react"
import { AccountShell } from "@/components/account/shell"
import {
    ProgressBar,
    ProgressRing,
    Row,
    Section,
    StatusChip,
    formatUptime,
    timeAgo,
} from "@/components/account/bits"
import { GameReport, hasReport } from "@/components/account/game-report"
import { AdventuresReport, hasAdventures } from "@/components/account/adventures-report"
import { LegacyReport, hasLegacy } from "@/components/account/legacy-report"
import { ControlScript, countOn, type ControlPage } from "@/components/account/control-script"
import type { HologramData } from "@/components/account/hologram-editor"
import type { DungeonConfigData } from "@/components/account/dungeon-config"
import type { HubPopupsData } from "@/components/account/hub-popups"
import { FarmButton } from "@/components/account/farm-button"
import { AdminDisconnect } from "@/components/account/admin-disconnect"

interface Part {
    key: string
    label: string
    weight: number
    current: number
    target: number
    percent: number
    done: boolean
    text?: string
}

interface Detail {
    robloxId: string
    mode?: "manual" | "kaitan"
    robloxName: string | null
    displayName: string | null
    /** the script's Hide Name is on */
    hidden?: boolean
    avatarUrl: string | null
    placeId: string | null
    game?: string
    jobId: string | null
    players: number
    phase: string | null
    action: string | null
    onboarding: string | null
    executor: string | null
    progress: number
    done: boolean
    uptime: number
    online: boolean
    firstSeenAt: string
    lastSeenAt: string
    state: Record<string, any>
    goal: Record<string, any>
    parts: Part[]
}

interface Sample {
    progress: number
    rebirth: number
    tower: number
    money: number
    createdAt: string
}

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

interface Owner {
    discordId: string
    name: string | null
    image: string | null
}

// Seen from the admin dashboard, the shell's menu leads back there instead of
// to the admin's own /account pages.
const ADMIN_NAV = [{ href: "/dashboard", label: "Admin Dashboard", icon: LayoutDashboard, exact: true }]

/**
 * One connected Roblox account in full.
 *
 * The owner sees it at /account/kaitan/[robloxId] and can drive the script from
 * here. An admin sees the same page at /dashboard/kaitan/[robloxId] (`admin`):
 * read from the admin API, view-only (every control is shown as it is in the
 * game but cannot be changed), and with Disconnect in place of Delete.
 */
export function KaitanDetail({ robloxId, admin = false }: { robloxId: string; admin?: boolean }) {
    const router = useRouter()
    const [owner, setOwner] = React.useState<Owner | null>(null)

    const [detail, setDetail] = React.useState<Detail | null>(null)
    const [samples, setSamples] = React.useState<Sample[]>([])
    const [loading, setLoading] = React.useState(true)
    const [refreshing, setRefreshing] = React.useState(false)
    const [missing, setMissing] = React.useState(false)
    const [removing, setRemoving] = React.useState(false)
    const [controlOpen, setControlOpen] = React.useState(false)
    // what "Start / Stop farm" last asked for, until the script's report agrees
    const [farmSent, setFarmSent] = React.useState<{ start: boolean; at: number } | null>(null)
    const [farmError, setFarmError] = React.useState<string | null>(null)

    const load = React.useCallback(
        async (quiet = false) => {
            if (!robloxId) return
            if (!quiet) setRefreshing(true)

            try {
                const res = await fetch(
                    admin ? `/api/admin/kaitan/${encodeURIComponent(robloxId)}` : `/api/kaitan/accounts/${robloxId}`,
                )

                if (res.status === 404) {
                    setMissing(true)
                } else if (res.ok) {
                    const data = await res.json()

                    setDetail(data.account)
                    setSamples(data.samples ?? [])
                    if (admin) setOwner(data.owner ?? null)
                }
            } catch {
                // keep the last good render; the next poll is ten seconds out
            } finally {
                setLoading(false)
                setRefreshing(false)
            }
        },
        [robloxId, admin],
    )

    const quietLoad = React.useCallback(() => load(true), [load])

    React.useEffect(() => {
        load()
    }, [load])

    // Live: SSE pushes every report as it lands (the script reports every second
    // while this is open). Closed while the tab is hidden so a forgotten tab does
    // not keep the script on its fast beat; polling covers any time it is down.
    const [live, setLive] = React.useState(false)

    React.useEffect(() => {
        if (admin || !robloxId || typeof EventSource === "undefined") return

        let source: EventSource | null = null
        // polling only stops once real data has come through the stream, and comes
        // back as soon as the stream goes quiet (no ping for 25 s; no data for 70 s, past the script's 60 s heartbeat)
        let pingAt = 0
        let dataAt = 0

        const open = () => {
            if (source || document.hidden) return
            pingAt = Date.now()
            dataAt = 0
            source = new EventSource(`/api/kaitan/accounts/${encodeURIComponent(robloxId)}/stream`)
            source.onmessage = (event) => {
                try {
                    const data = JSON.parse(event.data)
                    setDetail(data.account)
                    setSamples(data.samples ?? [])
                    setMissing(false)
                    pingAt = dataAt = Date.now()
                    setLive(true)
                } catch {}
            }
            source.addEventListener("ping", () => {
                pingAt = Date.now()
            })
            source.onerror = () => setLive(false)
        }
        const shut = () => {
            source?.close()
            source = null
            setLive(false)
        }
        const watchdog = setInterval(() => {
            if (!source) return
            const now = Date.now()
            if (now - pingAt > 25_000) {
                shut()
                open()
            } else if (now - dataAt > 70_000) {
                setLive(false)
            }
        }, 5_000)
        const onVisible = () => (document.hidden ? shut() : open())

        open()
        document.addEventListener("visibilitychange", onVisible)
        return () => {
            clearInterval(watchdog)
            document.removeEventListener("visibilitychange", onVisible)
            shut()
        }
    }, [admin, robloxId])

    // paused while the tab is hidden or the live stream is up; one catch-up load when it comes back
    usePolling(() => load(true), REFRESH_MS, !live)

    const remove = async () => {
        if (!robloxId) return
        if (!(await swalConfirm({ title: "ลบบัญชีนี้ออกจากแดชบอร์ด?", text: "ประวัติทั้งหมดจะหายไปด้วย", danger: true, confirmText: "ลบ" }))) return

        setRemoving(true)

        try {
            await fetch(`/api/kaitan/accounts/${robloxId}`, { method: "DELETE" })
            router.push(`/account/kaitan?mode=${detail?.mode ?? "kaitan"}${(detail?.mode ?? "kaitan") === "kaitan" && detail?.game ? `&game=${detail.game}` : ""}`)
        } finally {
            setRemoving(false)
        }
    }

    if (loading) {
        return (
            <AccountShell title="ข้อมูลสคริปต์" subtitle="กำลังโหลด" nav={admin ? ADMIN_NAV : undefined}>
                <div className="flex items-center justify-center py-24 text-[var(--ac-muted)]">
                    <Loader2 className="w-5 h-5 animate-spin" />
                </div>
            </AccountShell>
        )
    }

    if (missing || !detail) {
        return (
            <AccountShell title="ไม่พบบัญชี" nav={admin ? ADMIN_NAV : undefined}>
                <div className="ac-card py-16 text-center">
                    <p className="text-sm text-[var(--ac-dim)]">
                        {admin ? "บัญชีนี้ไม่ได้เชื่อมอยู่แล้ว (หรือรายงานเข้า process อื่นของเซิร์ฟเวอร์)" : "ไม่พบบัญชีนี้ในแดชบอร์ดของคุณ"}
                    </p>
                    <Link href={admin ? "/dashboard" : "/account/kaitan"} className="inline-block mt-3 text-xs text-white hover:underline">
                        กลับไปหน้ารายการ
                    </Link>
                </div>
            </AccountShell>
        )
    }

    const state = detail.state ?? {}
    const goal = detail.goal ?? {}
    // Manual (แบบธรรมดา) runs report the account but have no goal, so every
    // progress/target element below is Kaitan-only.
    const isKaitan = (detail.mode ?? "kaitan") === "kaitan"
    const backHref = admin
        ? "/dashboard"
        : `/account/kaitan?mode=${isKaitan ? "kaitan" : "manual"}${isKaitan && detail.game ? `&game=${detail.game}` : ""}`
    // An admin watches; only the owner drives the script.
    const controllable = !admin && detail.online
    const RichReport = (hasLegacy(state) ? LegacyReport : AdventuresReport) as typeof AdventuresReport
    const viewOnlyNote = admin ? " (โหมดแอดมิน ดูได้อย่างเดียว)" : !detail.online ? " (สคริปต์ออฟไลน์อยู่ ดูได้อย่างเดียว)" : ""
    const name = detail.displayName ?? detail.robloxName ?? detail.robloxId

    const sendFarm = async (start: boolean) => {
        setFarmSent({ start, at: Date.now() })
        setFarmError(null)
        try {
            const res = await fetch(`/api/kaitan/accounts/${detail.robloxId}/farm`, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ start }),
            })
            if (!res.ok) {
                setFarmError((await res.json().catch(() => null))?.error ?? "สั่งไม่สำเร็จ")
                setFarmSent(null)
            }
        } catch {
            setFarmError("สั่งไม่สำเร็จ")
            setFarmSent(null)
        }
        setTimeout(quietLoad, 5_000)
    }
    const farming = isKaitan && typeof (state as any).Farming === "boolean" ? ((state as any).Farming as boolean) : null
    const farmSending = farming !== null && !!farmSent && farmSent.start !== farming && Date.now() - farmSent.at < 60_000

    const chartData = samples.map((sample) => ({
        time: new Date(sample.createdAt).toLocaleTimeString("th-TH", { hour: "2-digit", minute: "2-digit" }),
        progress: Number(sample.progress.toFixed(1)),
        rebirth: sample.rebirth,
        tower: sample.tower,
    }))

    return (
        <AccountShell
            title={name}
            subtitle={
                admin && owner
                    ? `Roblox ID ${detail.robloxId} · ลูกค้า ${owner.name ?? "-"} (Discord ${owner.discordId})`
                    : `Roblox ID ${detail.robloxId}`
            }
            nav={admin ? ADMIN_NAV : undefined}
            action={
                <div className="flex items-center gap-2">
                    {live && (
                        <span className="flex items-center gap-1.5 px-2 py-1 rounded-lg text-[10px] font-semibold tracking-wider text-emerald-400 bg-emerald-500/10 border border-emerald-500/20">
                            <span className="w-1.5 h-1.5 rounded-full bg-emerald-400 animate-pulse" />
                            LIVE
                        </span>
                    )}
                    <button
                        onClick={() => load()}
                        className="flex items-center gap-2 px-3 py-1.5 rounded-lg text-xs bg-white/5 border border-[var(--ac-line)] hover:bg-white/10 transition-colors cursor-pointer"
                    >
                        <RefreshCw className={`w-3.5 h-3.5 ${refreshing ? "animate-spin" : ""}`} />
                        <span className="hidden sm:inline">รีเฟรช</span>
                    </button>
                    <Link
                        href={backHref}
                        className="flex items-center gap-2 px-3 py-1.5 rounded-lg text-xs bg-white/5 border border-[var(--ac-line)] hover:bg-white/10 transition-colors"
                    >
                        <ArrowLeft className="w-3.5 h-3.5" />
                        <span className="hidden sm:inline">กลับ</span>
                    </Link>
                </div>
            }
        >
            {hasAdventures(state) || hasLegacy(state) ? (
                <div className="max-w-6xl">
                    <RichReport
                        report={hasLegacy(state) ? state.Legacy : state.Adventures}
                        profile={{
                            name,
                            handle: detail.hidden && !admin ? (
                                "ซ่อนชื่ออยู่ (Hide Name)"
                            ) : (
                                <a href={`https://www.roblox.com/users/${detail.robloxId}/profile`} target="_blank" rel="noreferrer" className="inline-flex items-center gap-1 hover:text-white transition-colors">
                                    @{detail.robloxName ?? "unknown"} <ExternalLink className="w-3 h-3" />
                                </a>
                            ),
                            avatarUrl: detail.avatarUrl,
                            online: detail.online,
                            isKaitan,
                            progress: detail.progress,
                            done: detail.done,
                            phase: detail.phase,
                            action: detail.action,
                            parts: detail.parts,
                            samples: chartData,
                            farm: farming !== null && (
                                <div className="flex items-center gap-3 rounded-lg border border-[var(--ac-line)] bg-white/[0.02] px-3.5 py-2.5">
                                    <Power className={`w-4 h-4 shrink-0 ${farming ? "text-emerald-300" : "text-amber-300"}`} />
                                    <div className="min-w-0 flex-1">
                                        <div className="text-sm">{farming ? "กำลังฟาร์ม" : "รอสั่งการ"}</div>
                                        <div className="text-[11px] text-[var(--ac-muted)]">
                                            {admin ? "โหมดแอดมิน ดูได้อย่างเดียว" : !detail.online ? "สคริปต์ออฟไลน์อยู่ สั่งไม่ได้" : farming ? "หยุดแล้วกลับ lobby รอคำสั่ง" : "กดเริ่มแล้วฟาร์มในไม่กี่วินาที"}
                                        </div>
                                        {farmError && <div className="mt-0.5 text-[11px] text-rose-300">{farmError}</div>}
                                    </div>
                                    {controllable && <FarmButton farming={farming} sending={farmSending} onClick={() => sendFarm(!farming)} />}
                                </div>
                            ),
                            run: [
                                ["Action", detail.action ?? "-"],
                                ...(isKaitan ? ([["Tutorial", detail.onboarding ?? "ผ่านแล้ว"]] as [string, React.ReactNode][]) : []),
                                ["Uptime", formatUptime(detail.uptime)],
                                ["Executor", detail.executor ?? "-"],
                                ["ผู้เล่นในเซิร์ฟ", `${detail.players} คน`],
                                ["Job ID", <span key="job" className="text-[10px]">{detail.jobId ?? "-"}</span>],
                                ["Place ID", detail.placeId ?? "-"],
                                ["รายงานล่าสุด", timeAgo(detail.lastSeenAt)],
                                ["เห็นครั้งแรก", new Date(detail.firstSeenAt).toLocaleString("th-TH", { day: "2-digit", month: "short", hour: "2-digit", minute: "2-digit" })],
                            ],
                        }}
                        hologram={state.Hologram as HologramData | undefined}
                        controls={countOn(state.Controls as ControlPage[])}
                        robloxId={detail.robloxId}
                        online={controllable}
                        onOpenControl={() => setControlOpen(true)}
                        onRefresh={quietLoad}
                        footer={
                            admin ? (
                                <AdminDisconnect robloxId={detail.robloxId} name={name} onDone={() => router.push("/dashboard")} />
                            ) : (
                                <button
                                    onClick={remove}
                                    disabled={removing}
                                    className="flex items-center justify-center gap-2 rounded-lg px-3 py-2 text-xs text-[var(--ac-muted)] hover:text-rose-300 hover:bg-rose-400/5 transition-colors cursor-pointer disabled:opacity-50"
                                >
                                    {removing ? <Loader2 className="w-3.5 h-3.5 animate-spin" /> : <Trash2 className="w-3.5 h-3.5" />}
                                    ลบบัญชีนี้ออกจากแดชบอร์ด
                                </button>
                            )
                        }
                    />
                    {controlOpen && Array.isArray(state.Controls) && (
                        <ControlScript
                            robloxId={detail.robloxId}
                            name="Scripts Control"
                            dungeon={state.DungeonConfig as DungeonConfigData | undefined}
                            hologram={state.Hologram as HologramData | undefined}
                            popups={state.Popups as HubPopupsData | undefined}
                            title={name}
                            pages={state.Controls as ControlPage[]}
                            online={controllable}
                            onClose={() => setControlOpen(false)}
                            onRefresh={quietLoad}
                        />
                    )}
                </div>
            ) : (
            <div className="space-y-6 max-w-6xl">
                {/* ── header ── */}
                <div className="ac-card p-6">
                    <div className="flex flex-col md:flex-row md:items-center gap-6">
                        {detail.avatarUrl ? (
                            <Image
                                src={detail.avatarUrl}
                                alt=""
                                width={88}
                                height={88}
                                className="rounded-2xl bg-white/5 shrink-0"
                                unoptimized
                            />
                        ) : (
                            <div className="w-[88px] h-[88px] rounded-2xl bg-white/5 shrink-0" />
                        )}

                        <div className="min-w-0 flex-1">
                            <div className="flex items-center gap-2 flex-wrap">
                                <h2 className="text-2xl tracking-tight truncate">{name}</h2>
                                <StatusChip online={detail.online} done={isKaitan && detail.done} />
                                <span className="text-[10px] px-2 py-0.5 rounded-full border border-[var(--ac-line)] text-[var(--ac-dim)]">
                                    {isKaitan ? "ไก่ตัน" : "แบบธรรมดา"}
                                </span>
                                {typeof state.Game === "string" && (
                                    <span className="text-[10px] px-2 py-0.5 rounded-full border border-[var(--ac-line)] text-[var(--ac-dim)]">
                                        {state.Game}
                                    </span>
                                )}
                            </div>

                            <div className="mt-1 flex items-center gap-3 flex-wrap text-xs text-[var(--ac-muted)]">
                                {detail.hidden && !admin ? (
                                    // Hide Name is on in the script: no username, no profile link
                                    <span>ซ่อนชื่ออยู่ (Hide Name)</span>
                                ) : (
                                    <>
                                        <span>@{detail.robloxName ?? "unknown"}</span>
                                        <a
                                            href={`https://www.roblox.com/users/${detail.robloxId}/profile`}
                                            target="_blank"
                                            rel="noreferrer"
                                            className="inline-flex items-center gap-1 hover:text-white transition-colors"
                                        >
                                            เปิดโปรไฟล์ Roblox <ExternalLink className="w-3 h-3" />
                                        </a>
                                    </>
                                )}
                            </div>

                            {isKaitan && (
                                <>
                                    <div className="mt-4">
                                        <ProgressBar value={detail.progress} height={8} label="ความคืบหน้ารวม" />
                                    </div>

                                    <div className="mt-3 text-xs text-[var(--ac-dim)]">
                                        กำลังทำ: <span className="text-white">{detail.phase ?? "-"}</span>
                                        {detail.action && <span className="text-[var(--ac-muted)]"> · {detail.action}</span>}
                                    </div>
                                </>
                            )}
                        </div>

                        {isKaitan && <ProgressRing value={detail.progress} />}
                    </div>
                </div>

                {/* ── Kaitan: waits for "Start farm" from here before it does anything ── */}
                {isKaitan && typeof (state as any).Farming === "boolean" && (() => {
                    const farming = (state as any).Farming as boolean
                    const sending = !!farmSent && farmSent.start !== farming && Date.now() - farmSent.at < 60_000
                    const send = sendFarm
                    return (
                        <div className="ac-card p-5 flex flex-col sm:flex-row sm:items-center gap-4">
                            <div className={`w-10 h-10 rounded-lg flex items-center justify-center shrink-0 ${farming ? "bg-emerald-400/10 text-emerald-300" : "bg-amber-400/10 text-amber-300"}`}>
                                <Power className="w-5 h-5" />
                            </div>
                            <div className="flex-1 min-w-0">
                                <div className="text-sm">{farming ? "กำลังฟาร์ม" : "รอสั่งการ"}</div>
                                <p className="text-xs text-[var(--ac-muted)] mt-0.5">
                                    {farming
                                        ? "สคริปต์ทำงานเองจนจบเกม · กดหยุดแล้วไอดีจะกลับ lobby และรอคำสั่งใหม่"
                                        : "สคริปต์เปิดอยู่แต่ยังไม่ทำอะไร กดเริ่มฟาร์มแล้วจะเริ่มภายในไม่กี่วินาที (จำไว้ในเครื่อง rejoin แล้วฟาร์มต่อ)"}
                                    {admin ? viewOnlyNote : !detail.online && " (สคริปต์ออฟไลน์อยู่ สั่งไม่ได้)"}
                                </p>
                                {farmError && <p className="text-xs text-rose-300 mt-1">{farmError}</p>}
                            </div>
                            {controllable && <FarmButton farming={farming} sending={sending} onClick={() => send(!farming)} />}
                        </div>
                    )
                })()}

                {/* ── Control Script: the script's settings, changeable from here ── */}
                {!hasAdventures(state) && !hasLegacy(state) && Array.isArray(state.Controls) && state.Controls.length > 0 && (() => {
                    const { on, total } = countOn(state.Controls as ControlPage[])
                    return (
                        <div className="ac-card p-5 flex flex-col sm:flex-row sm:items-center gap-4">
                            <div className="w-10 h-10 rounded-lg bg-white/[0.06] flex items-center justify-center shrink-0">
                                <SlidersHorizontal className="w-5 h-5" />
                            </div>
                            <div className="flex-1 min-w-0">
                                <div className="text-sm">Control Script</div>
                                <p className="text-xs text-[var(--ac-muted)] mt-0.5">
                                    เปิดอยู่ {on} จาก {total} ฟังก์ชัน · ตั้งค่าสคริปต์ในไอดีนี้จากเว็บได้ทุกอย่าง (เปิด/ปิด, เลือกแมพ, ค่าตัวเลข, ปุ่ม)
                                    {viewOnlyNote}
                                </p>
                            </div>
                            <button
                                onClick={() => setControlOpen(true)}
                                className="px-4 py-2 rounded-lg text-xs btn-brand cursor-pointer shrink-0"
                            >
                                เปิด Control Script
                            </button>
                        </div>
                    )
                })()}
                {controlOpen && Array.isArray(state.Controls) && (
                    <ControlScript
                        robloxId={detail.robloxId}
                        name={hasAdventures(state) || hasLegacy(state) ? "Scripts Control" : undefined}
                        dungeon={state.DungeonConfig as DungeonConfigData | undefined}
                        hologram={state.Hologram as HologramData | undefined}
                        popups={state.Popups as HubPopupsData | undefined}
                        title={name}
                        pages={state.Controls as ControlPage[]}
                        online={controllable}
                        onClose={() => setControlOpen(false)}
                        onRefresh={quietLoad}
                    />
                )}

                {/* ── a game's own report (balances, session, matches, team) ── */}
                {hasReport(state) && <GameReport game={state.Game} report={state.Report} />}

                {/* ── the breakdown, section by section, exactly as the Lua weighs it ── */}
                {isKaitan && (
                <Section
                    title="ความคืบหน้าแยกตามเป้าหมาย"
                    hint="ตัวเลขทั้งหมดคำนวณฝั่ง Lua แล้วส่งมา — น้ำหนักบอกว่าแต่ละส่วนคิดเป็นกี่ % ของงานทั้งหมด"
                >
                    {detail.parts.length === 0 ? (
                        <p className="py-4 text-sm text-[var(--ac-muted)]">
                            สคริปต์เวอร์ชันนี้ยังไม่ส่งรายละเอียดมา อัปเดตสคริปต์แล้วรันใหม่
                        </p>
                    ) : (
                        <div className="space-y-4 py-2">
                            {detail.parts.map((part) => (
                                <div key={part.key}>
                                    <div className="flex items-baseline justify-between gap-3 mb-1.5">
                                        <div className="flex items-baseline gap-2 min-w-0">
                                            <span className="text-sm truncate">{part.label}</span>
                                            <span className="text-[10px] text-[var(--ac-muted)] shrink-0">
                                                น้ำหนัก {part.weight}%
                                            </span>
                                            {part.done && (
                                                <span className="text-[10px] px-1.5 py-0.5 rounded bg-[#23afdc] text-white shrink-0">
                                                    ครบ
                                                </span>
                                            )}
                                        </div>
                                        <span className="text-xs tabular-nums shrink-0">{part.percent}%</span>
                                    </div>
                                    <ProgressBar value={part.percent} height={5} />
                                    {part.text && (
                                        <div className="mt-1 text-[11px] text-[var(--ac-muted)]">{part.text}</div>
                                    )}
                                </div>
                            ))}
                        </div>
                    )}
                </Section>
                )}

                {/* ── history ── */}
                {isKaitan && chartData.length > 1 && (
                    <Section title="ประวัติความคืบหน้า" hint="เก็บจุดละ 2 นาที">
                        <div className="h-56 -ml-4 py-2">
                            <ResponsiveContainer width="100%" height="100%">
                                <AreaChart data={chartData}>
                                    <defs>
                                        <linearGradient id="kaitanFill" x1="0" y1="0" x2="0" y2="1">
                                            <stop offset="0%" stopColor="#ffffff" stopOpacity={0.28} />
                                            <stop offset="100%" stopColor="#ffffff" stopOpacity={0} />
                                        </linearGradient>
                                    </defs>
                                    <CartesianGrid stroke="rgba(255,255,255,0.1)" vertical={false} />
                                    <XAxis
                                        dataKey="time"
                                        tick={{ fill: "#71717a", fontSize: 10 }}
                                        tickLine={false}
                                        axisLine={{ stroke: "rgba(255,255,255,0.1)" }}
                                        minTickGap={32}
                                    />
                                    <YAxis
                                        domain={[0, 100]}
                                        tick={{ fill: "#71717a", fontSize: 10 }}
                                        tickLine={false}
                                        axisLine={false}
                                        width={36}
                                    />
                                    <Tooltip
                                        contentStyle={{
                                            background: "rgba(12,13,16,0.92)",
                                            backdropFilter: "blur(12px)",
                                            border: "1px solid rgba(255,255,255,0.1)",
                                            borderRadius: 8,
                                            fontSize: 12,
                                        }}
                                        labelStyle={{ color: "#a1a1aa" }}
                                    />
                                    <Area
                                        type="monotone"
                                        dataKey="progress"
                                        name="ความคืบหน้า %"
                                        stroke="#ffffff"
                                        strokeWidth={2}
                                        fill="url(#kaitanFill)"
                                    />
                                </AreaChart>
                            </ResponsiveContainer>
                        </div>
                    </Section>
                )}

                <div className="space-y-6">
                    <Section title="สถานะการรัน" hint="สิ่งที่สคริปต์กำลังทำอยู่ตอนนี้">
                        {isKaitan && <Row label="Phase" value={detail.phase ?? "-"} />}
                        <Row label="Action" value={detail.action ?? "-"} />
                        {isKaitan && <Row label="Tutorial" value={detail.onboarding ?? "ผ่านแล้ว"} />}
                        <Row label="Uptime" value={formatUptime(detail.uptime)} />
                        <Row label="Executor" value={detail.executor ?? "-"} />
                        <Row label="ผู้เล่นในเซิร์ฟ" value={`${detail.players} คน`} />
                        <Row label="Job ID" value={<span className="text-[10px]">{detail.jobId ?? "-"}</span>} />
                        <Row label="Place ID" value={detail.placeId ?? "-"} />
                        <Row label="รายงานล่าสุด" value={timeAgo(detail.lastSeenAt)} />
                        <Row
                            label="เห็นครั้งแรก"
                            value={new Date(detail.firstSeenAt).toLocaleString("th-TH", {
                                day: "2-digit",
                                month: "short",
                                hour: "2-digit",
                                minute: "2-digit",
                            })}
                        />
                    </Section>

                    <div className="grid lg:grid-cols-2 gap-6">
                    {/* Another game sends its own sections; the GFC ones below would only be zeros for it. */}
                    {hasReport(state) || hasAdventures(state) || hasLegacy(state) ? null : Array.isArray(state.Sections) ? (
                        state.Sections.map((section: { title: string; rows: { label: string; value: string }[] }, index: number) => (
                            <Section key={index} title={section.title}>
                                {section.rows.map((row, rowIndex) => (
                                    <Row key={rowIndex} label={row.label} value={row.value} />
                                ))}
                            </Section>
                        ))
                    ) : (
                    <>
                    <Section title="Rebirth" hint={isKaitan ? "เป้าหมายเดียวของรัน ตัวคูณเงินทั้งหมดมาจากตรงนี้" : "ตัวคูณเงินทั้งหมดมาจากตรงนี้"}>
                        <Row label="จำนวน Rebirth" value={state.Rebirth ?? 0} />
                        {isKaitan && <Row label="เป้า Rebirth" value={goal.Rebirth ?? "-"} />}
                        <Row label="Rebirth Points" value={state.Points ?? 0} />
                        <Row label="ตัวคูณเงิน" value={`x${(state.MoneyMult ?? 1).toFixed(2)}`} />
                    </Section>

                    <Section title="ไข่" hint="ไข่ที่ยังไม่ฟัก คือของที่บัญชีถืออยู่จริง">
                        <Row label="ไข่ที่ยังไม่ฟัก" value={(state.Eggs ?? 0).toLocaleString()} />
                        {isKaitan && (
                            <Row
                                label="เป้าจำนวนไข่"
                                value={goal.Eggs && goal.Eggs > 0 ? goal.Eggs.toLocaleString() : "ไม่กำหนด"}
                            />
                        )}
                        <Row label="ไก่ในคอก" value={state.Roster ?? 0} />
                        <Row label="เงินคงเหลือ" value={money(state.Money)} />
                    </Section>

                    <Section title="แชมเปี้ยน" hint="ยิ่ง Rarity สูงยิ่งดี ไม่มีเพดาน">
                        <Row label="ความหายาก" value={state.Rarity ?? "none"} />
                        <Row label="ชนิด" value={state.Type ?? "-"} />
                        <Row label="เลเวล" value={state.Level ?? 0} />
                        <Row label="คุณภาพยีน" value={`${state.Gene ?? 0}%`} />
                    </Section>
                    </>
                    )}
                    </div>

                    {/*
                        Diagnostics, not achievements. A rebirth deletes the coop and resets the
                        level, so none of this is what the account is worth -- it is how the run is
                        getting there, and it is here because a run that is stuck is usually stuck
                        on the tower.
                    */}
                    {isKaitan && !state.Game && (
                        <Section title="ความคืบหน้าภายใน" hint="ไม่ใช่เป้าหมาย ใช้ดูตอนรันติดขัด">
                            <Row label="Tower ชั้นสูงสุด" value={state.Tower ?? 0} />
                            <Row label="Feeders" value={`${state.Feeders ?? 0} ตัว`} />
                            <Row label="Recycler" value={`เลเวล ${state.Recycler ?? 0}`} />
                        </Section>
                    )}
                </div>

                {/* ── danger ── */}
                {admin ? (
                    <AdminDisconnect robloxId={detail.robloxId} name={name} onDone={() => router.push("/dashboard")} />
                ) : (
                <div className="ac-card p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                    <div>
                        <div className="text-sm">ลบบัญชีนี้</div>
                        <p className="text-xs text-[var(--ac-muted)] mt-0.5">
                            เอาออกจากแดชบอร์ดพร้อมประวัติทั้งหมด ถ้าสคริปต์ยังรันอยู่มันจะกลับมาใหม่เอง
                        </p>
                    </div>
                    <button
                        onClick={remove}
                        disabled={removing}
                        className="flex items-center gap-2 px-4 py-2 rounded-lg text-xs border border-white/30 hover:bg-[#23afdc] hover:border-[#23afdc] hover:text-white transition-colors cursor-pointer disabled:opacity-50 shrink-0"
                    >
                        {removing ? <Loader2 className="w-3.5 h-3.5 animate-spin" /> : <Trash2 className="w-3.5 h-3.5" />}
                        ลบออก
                    </button>
                </div>
                )}
            </div>
            )}
        </AccountShell>
    )
}
