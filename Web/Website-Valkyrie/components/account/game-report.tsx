"use client"

import React from "react"
import { ProgressBar, Section, formatUptime } from "@/components/account/bits"

/**
 * The report a game script sends in `state.Report` — the same things its Discord
 * webhook tells the player (balances, what this session brought in, the last
 * matches, the team), drawn as a page instead of a message.
 *
 * Icons are files under /public/games/<game>/<icon>.png, pulled out of the game
 * once and committed; the script only names them. A name with no file falls
 * back to its first letter, so a new in-game item never breaks the page.
 */

export interface ReportCurrency {
    icon: string
    label: string
    value: number
    delta: number
}

export interface ReportGain {
    icon: string
    label: string
    delta: number
    total: number
}

export interface ReportMatch {
    won: boolean
    mode: string
    map: string
    difficulty: string
    wave: number
    kills: number
    at: number
    character: string
}

export interface ReportSlot {
    slot: number
    locked: boolean
    name?: string
    rarity?: string
    evolved?: boolean
}

export interface GameReportData {
    level?: { level?: number; xp?: number; need?: number; max?: boolean } | null
    location?: { inMatch: boolean; map?: string; detail?: string }
    currencies?: ReportCurrency[]
    gains?: ReportGain[]
    recent?: ReportMatch[]
    team?: ReportSlot[]
    session?: { runtime: number; matches: number; wins: number }
    totals?: { played: number; wins: number; kills: number; deaths: number }
}

export function gameSlug(game: string | undefined): string {
    return (game ?? "").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "")
}

export function hasReport(state: Record<string, any> | undefined): boolean {
    return !!state && typeof state.Report === "object" && state.Report !== null
}

/** 1,234,567 */
export function fullNumber(value: number | undefined): string {
    return Math.round(value ?? 0).toLocaleString("en-US")
}

/** 1.2M — for tight spots; the full number goes in the title attribute. */
export function shortNumber(value: number | undefined): string {
    const n = value ?? 0
    const units = ["", "K", "M", "B", "T"]
    let v = Math.abs(n)
    let i = 0

    while (v >= 1000 && i < units.length - 1) {
        v /= 1000
        i++
    }

    const text = i === 0 ? String(Math.round(v)) : v.toFixed(v >= 100 ? 0 : 1).replace(/\.0$/, "")
    return `${n < 0 ? "-" : ""}${text}${units[i]}`
}

function signed(value: number): string {
    return `${value > 0 ? "+" : value < 0 ? "-" : ""}${fullNumber(Math.abs(value))}`
}

function matchAgo(unix: number): string {
    if (!unix) return "-"

    const sec = Math.max(0, Math.floor(Date.now() / 1000 - unix))
    if (sec < 60) return "เมื่อครู่"

    const min = Math.floor(sec / 60)
    if (min < 60) return `${min} นาทีที่แล้ว`

    const hr = Math.floor(min / 60)
    if (hr < 24) return `${hr} ชม.ที่แล้ว`

    return `${Math.floor(hr / 24)} วันที่แล้ว`
}

export function GameIcon({
    game,
    icon,
    label,
    size = 28,
}: {
    game: string | undefined
    icon: string
    label: string
    size?: number
}) {
    const [broken, setBroken] = React.useState(false)
    const slug = gameSlug(game)

    if (broken || !slug || !/^[a-zA-Z0-9-]+$/.test(icon)) {
        return (
            <span
                className="inline-flex items-center justify-center rounded-md bg-white/[0.06] text-[var(--ac-dim)] shrink-0"
                style={{ width: size, height: size, fontSize: size * 0.42 }}
                aria-hidden
            >
                {label.charAt(0).toUpperCase()}
            </span>
        )
    }

    return (
        // eslint-disable-next-line @next/next/no-img-element
        <img
            src={`/games/${slug}/${icon}.png`}
            alt=""
            width={size}
            height={size}
            className="shrink-0 object-contain"
            style={{ width: size, height: size }}
            onError={() => setBroken(true)}
            draggable={false}
        />
    )
}

function Delta({ value }: { value: number }) {
    if (!value) return <span className="text-[11px] text-[var(--ac-muted)]">ไม่เปลี่ยน</span>

    return (
        <span className={`text-[11px] tabular-nums ${value > 0 ? "text-emerald-400" : "text-rose-400"}`}>
            {signed(value)} รอบนี้
        </span>
    )
}

function ResultChip({ won }: { won: boolean }) {
    return won ? (
        <span className="inline-flex items-center justify-center w-12 py-0.5 rounded text-[10px] bg-emerald-400/15 text-emerald-300 border border-emerald-400/30">
            ชนะ
        </span>
    ) : (
        <span className="inline-flex items-center justify-center w-12 py-0.5 rounded text-[10px] bg-rose-400/10 text-rose-300 border border-rose-400/30">
            แพ้
        </span>
    )
}

function Big({ label, value, hint }: { label: string; value: React.ReactNode; hint?: React.ReactNode }) {
    return (
        <div className="min-w-0">
            <div className="text-[10px] uppercase tracking-tight text-[var(--ac-muted)]">{label}</div>
            <div className="mt-0.5 text-lg tabular-nums tracking-tight truncate">{value}</div>
            {hint && <div className="text-[11px] text-[var(--ac-muted)] truncate">{hint}</div>}
        </div>
    )
}

/** The four cells on the account list: level, coins, gems, where it is. */
export function ReportCells({ game, report }: { game: string | undefined; report: GameReportData }) {
    const coins = report.currencies?.find((c) => c.icon === "currency-money")
    const gems = report.currencies?.find((c) => c.icon === "currency-gems")
    const where = report.location?.inMatch ? report.location.map ?? "ในแมตช์" : "Lobby"
    const session = report.session

    return (
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 flex-1 min-w-0">
            <Big
                label="เลเวล"
                value={report.level?.level ?? "-"}
                hint={session ? `ชนะ ${session.wins}/${session.matches} รอบนี้` : undefined}
            />
            {[coins, gems].map((currency, index) =>
                currency ? (
                    <div key={index} className="flex items-center gap-2 min-w-0">
                        <GameIcon game={game} icon={currency.icon} label={currency.label} size={30} />
                        <Big
                            label={currency.label}
                            value={<span title={fullNumber(currency.value)}>{shortNumber(currency.value)}</span>}
                            hint={currency.delta ? `${currency.delta > 0 ? "+" : "-"}${shortNumber(Math.abs(currency.delta))} รอบนี้` : undefined}
                        />
                    </div>
                ) : (
                    <div key={index} />
                ),
            )}
            <Big label="อยู่ที่" value={where} hint={report.location?.inMatch ? report.location.detail : undefined} />
        </div>
    )
}

/** The full report on an account's page. */
export function GameReport({ game, report }: { game: string | undefined; report: GameReportData }) {
    const slug = gameSlug(game)
    const level = report.level
    const session = report.session
    const totals = report.totals
    const gains = report.gains ?? []
    const recent = report.recent ?? []
    const team = report.team ?? []
    const winRate = totals && totals.played > 0 ? Math.round((totals.wins / totals.played) * 100) : 0
    const sessionRate = session && session.matches > 0 ? Math.round((session.wins / session.matches) * 100) : 0

    return (
        <div className="space-y-6">
            {/* ── where it is + level ── */}
            <div className="ac-card overflow-hidden">
                <div className="relative h-36 sm:h-44">
                    {slug && (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img
                            src={`/games/${slug}/cover.webp`}
                            alt=""
                            className="absolute inset-0 w-full h-full object-cover opacity-60"
                            onError={(event) => ((event.target as HTMLImageElement).style.display = "none")}
                        />
                    )}
                    <div className="absolute inset-0 bg-gradient-to-t from-black via-black/60 to-transparent" />
                    <div className="absolute inset-x-0 bottom-0 p-5 flex items-end justify-between gap-4">
                        <div className="min-w-0">
                            <div className="text-[10px] uppercase tracking-tight text-white/60">{game}</div>
                            <div className="text-xl sm:text-2xl tracking-tight truncate">
                                {report.location?.inMatch ? report.location.map : "อยู่ใน Lobby"}
                            </div>
                            {report.location?.inMatch && report.location.detail && (
                                <div className="text-xs text-white/70 truncate">{report.location.detail}</div>
                            )}
                        </div>
                        {level?.level !== undefined && (
                            <div className="text-right shrink-0">
                                <div className="text-[10px] uppercase tracking-tight text-white/60">เลเวล</div>
                                <div className="text-3xl tabular-nums tracking-tight">{level.level}</div>
                            </div>
                        )}
                    </div>
                </div>
                {level && !level.max && level.need ? (
                    <div className="px-5 py-3">
                        <div className="flex items-center justify-between text-[11px] text-[var(--ac-muted)] mb-1.5">
                            <span>XP ไปเลเวลถัดไป</span>
                            <span className="tabular-nums">
                                {fullNumber(level.xp)} / {fullNumber(level.need)}
                            </span>
                        </div>
                        <ProgressBar value={((level.xp ?? 0) / level.need) * 100} height={5} />
                    </div>
                ) : null}
            </div>

            {/* ── balances ── */}
            {report.currencies && report.currencies.length > 0 && (
                <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3">
                    {report.currencies.map((currency) => (
                        <div key={currency.icon} className="ac-card p-4 flex items-center gap-3 min-w-0">
                            <GameIcon game={game} icon={currency.icon} label={currency.label} size={40} />
                            <div className="min-w-0">
                                <div className="text-[10px] uppercase tracking-tight text-[var(--ac-muted)] truncate">
                                    {currency.label}
                                </div>
                                <div className="text-lg tabular-nums tracking-tight truncate" title={fullNumber(currency.value)}>
                                    {fullNumber(currency.value)}
                                </div>
                                <Delta value={currency.delta} />
                            </div>
                        </div>
                    ))}
                </div>
            )}

            <div className="grid lg:grid-cols-2 gap-6">
                {/* ── this session ── */}
                <Section title="รอบการเล่นนี้" hint="นับตั้งแต่เริ่มเปิดสคริปต์รอบนี้ (เกิน 24 ชม. เริ่มนับใหม่)">
                    <div className="grid grid-cols-4 gap-3 pb-3 border-b border-[var(--ac-line)]">
                        <Big label="เวลาเล่น" value={formatUptime(session?.runtime ?? 0)} />
                        <Big label="แมตช์" value={session?.matches ?? 0} />
                        <Big label="ชนะ" value={session?.wins ?? 0} />
                        <Big label="อัตราชนะ" value={`${sessionRate}%`} />
                    </div>
                    <div className="pt-3">
                        <div className="text-[11px] text-[var(--ac-dim)] mb-2">ของที่ได้ / ใช้ไป</div>
                        {gains.length === 0 ? (
                            <p className="py-2 text-sm text-[var(--ac-muted)]">ยังไม่มีของเปลี่ยนแปลงในรอบนี้</p>
                        ) : (
                            <ul className="divide-y divide-[var(--ac-line)]">
                                {gains.map((gain) => (
                                    <li key={gain.icon + gain.label} className="flex items-center gap-3 py-2">
                                        <GameIcon game={game} icon={gain.icon} label={gain.label} size={28} />
                                        <span className="text-sm flex-1 min-w-0 truncate">{gain.label}</span>
                                        <span
                                            className={`text-sm tabular-nums ${gain.delta > 0 ? "text-emerald-400" : "text-rose-400"}`}
                                        >
                                            {signed(gain.delta)}
                                        </span>
                                        <span className="w-16 text-right text-[11px] tabular-nums text-[var(--ac-muted)]">
                                            มี {fullNumber(gain.total)}
                                        </span>
                                    </li>
                                ))}
                            </ul>
                        )}
                    </div>
                </Section>

                {/* ── last matches ── */}
                <Section title="แมตช์ล่าสุด" hint="ผลจากประวัติในเกม ใหม่สุดอยู่บน">
                    {recent.length === 0 ? (
                        <p className="py-2 text-sm text-[var(--ac-muted)]">ยังไม่มีประวัติแมตช์</p>
                    ) : (
                        <ul className="divide-y divide-[var(--ac-line)]">
                            {recent.map((match, index) => (
                                <li key={index} className="flex items-center gap-3 py-2.5">
                                    <ResultChip won={match.won} />
                                    <div className="flex-1 min-w-0">
                                        <div className="text-sm truncate">
                                            {match.mode} · {match.map}
                                            <span className="text-[var(--ac-muted)]"> · {match.difficulty}</span>
                                        </div>
                                        <div className="text-[11px] text-[var(--ac-muted)] truncate">
                                            เวฟ {match.wave} · ฆ่า {fullNumber(match.kills)} · {match.character}
                                        </div>
                                    </div>
                                    <span className="text-[11px] text-[var(--ac-muted)] shrink-0">{matchAgo(match.at)}</span>
                                </li>
                            ))}
                        </ul>
                    )}
                </Section>

                {/* ── team ── */}
                <Section title="ทีม" hint="ตัวละครในแต่ละช่อง">
                    <div className="grid grid-cols-2 gap-3 py-1">
                        {team.map((slot) => (
                            <div
                                key={slot.slot}
                                className={`rounded-lg border px-3 py-2.5 min-w-0 ${
                                    slot.locked || !slot.name
                                        ? "border-dashed border-white/15 text-[var(--ac-muted)]"
                                        : "border-[var(--ac-line)] bg-white/[0.03]"
                                }`}
                            >
                                <div className="text-[10px] uppercase tracking-tight text-[var(--ac-muted)]">ช่อง {slot.slot}</div>
                                <div className="text-sm truncate">
                                    {slot.locked ? "ยังไม่ปลดล็อก" : slot.name ?? "ว่าง"}
                                </div>
                                {!slot.locked && slot.name && (
                                    <div className="mt-1 flex items-center gap-1.5 flex-wrap">
                                        {slot.rarity && (
                                            <span className="text-[10px] px-1.5 py-0.5 rounded border border-white/20">{slot.rarity}</span>
                                        )}
                                        {slot.evolved && (
                                            <span className="text-[10px] px-1.5 py-0.5 rounded bg-[#23afdc] text-white">Evolved</span>
                                        )}
                                    </div>
                                )}
                            </div>
                        ))}
                    </div>
                </Section>

                {/* ── all time ── */}
                <Section title="สถิติทั้งหมด" hint="นับรวมตั้งแต่เริ่มเล่นไอดีนี้">
                    <div className="grid grid-cols-3 gap-4 py-1">
                        <Big label="เล่นไป" value={fullNumber(totals?.played)} hint="แมตช์" />
                        <Big label="ชนะ" value={fullNumber(totals?.wins)} hint={`อัตราชนะ ${winRate}%`} />
                        <Big label="แพ้" value={fullNumber(Math.max((totals?.played ?? 0) - (totals?.wins ?? 0), 0))} />
                        <Big label="ฆ่า" value={fullNumber(totals?.kills)} />
                        <Big label="ตาย" value={fullNumber(totals?.deaths)} />
                        <Big
                            label="K/D"
                            value={totals && totals.deaths > 0 ? (totals.kills / totals.deaths).toFixed(1) : fullNumber(totals?.kills)}
                        />
                    </div>
                </Section>
            </div>
        </div>
    )
}
