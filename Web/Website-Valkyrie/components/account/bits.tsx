"use client"

import React from "react"

/** Small pieces the account pages share; accents in the brand blue — see shell.tsx. */

export function ProgressBar({
    value,
    height = 6,
    label,
}: {
    value: number
    height?: number
    label?: string
}) {
    const clamped = Math.max(0, Math.min(100, value))

    return (
        <div className="w-full">
            {label && (
                <div className="flex items-center justify-between mb-1.5 text-xs">
                    <span className="text-[var(--ac-dim)]">{label}</span>
                    <span className="text-[var(--ac-text)] tabular-nums">{clamped.toFixed(1)}%</span>
                </div>
            )}
            <div
                className="w-full rounded-full bg-white/[0.06] overflow-hidden"
                style={{ height }}
                role="progressbar"
                aria-valuenow={clamped}
                aria-valuemin={0}
                aria-valuemax={100}
            >
                <div
                    className="h-full rounded-full bg-[linear-gradient(90deg,#415faa,#23afdc,#6ec8d2)] transition-[width] duration-500 ease-out"
                    style={{ width: `${clamped}%` }}
                />
            </div>
        </div>
    )
}

/** The big number on the detail page. */
export function ProgressRing({ value, size = 128 }: { value: number; size?: number }) {
    const clamped = Math.max(0, Math.min(100, value))
    const stroke = size / 12
    const radius = (size - stroke) / 2
    const circumference = 2 * Math.PI * radius

    return (
        <div className="relative shrink-0" style={{ width: size, height: size }}>
            <svg width={size} height={size} className="-rotate-90">
                <circle
                    cx={size / 2}
                    cy={size / 2}
                    r={radius}
                    fill="none"
                    stroke="rgba(255,255,255,0.07)"
                    strokeWidth={stroke}
                />
                <circle
                    cx={size / 2}
                    cy={size / 2}
                    r={radius}
                    fill="none"
                    stroke="#23afdc"
                    strokeWidth={stroke}
                    strokeLinecap="round"
                    strokeDasharray={circumference}
                    strokeDashoffset={circumference * (1 - clamped / 100)}
                    style={{ transition: "stroke-dashoffset 700ms ease-out" }}
                />
            </svg>
            <div className="absolute inset-0 flex flex-col items-center justify-center">
                <span className="text-2xl tabular-nums tracking-tight">{clamped.toFixed(0)}%</span>
                <span className="text-[10px] uppercase tracking-tight text-[var(--ac-muted)]">progress</span>
            </div>
        </div>
    )
}

export function StatCard({
    label,
    value,
    hint,
    icon,
}: {
    label: string
    value: React.ReactNode
    hint?: string
    icon?: React.ReactNode
}) {
    return (
        <div className="ac-card p-4">
            <div className="flex items-start justify-between gap-3">
                <div className="min-w-0">
                    <div className="text-[10px] uppercase tracking-tight text-[var(--ac-muted)]">{label}</div>
                    <div className="mt-1 text-xl tracking-tight tabular-nums truncate">{value}</div>
                    {hint && <div className="mt-0.5 text-xs text-[var(--ac-muted)] truncate">{hint}</div>}
                </div>
                {icon && <div className="text-[var(--ac-muted)] shrink-0">{icon}</div>}
            </div>
        </div>
    )
}

/** Online / offline / finished: solid blue, outlined blue, dashed grey. */
export function StatusChip({ online, done }: { online: boolean; done: boolean }) {
    if (done) {
        return (
            <span className="inline-flex items-center gap-1.5 px-2 py-0.5 rounded text-[10px] bg-[#23afdc] text-white">
                <span className="w-1.5 h-1.5 rounded-full bg-white" />
                เสร็จแล้ว
            </span>
        )
    }

    if (online) {
        return (
            <span className="inline-flex items-center gap-1.5 px-2 py-0.5 rounded text-[10px] bg-[#23afdc]/10 text-[#6ec8d2] border border-[#23afdc]/30">
                <span className="w-1.5 h-1.5 rounded-full bg-[#23afdc] animate-pulse" />
                กำลังรัน
            </span>
        )
    }

    return (
        <span className="inline-flex items-center gap-1.5 px-2 py-0.5 rounded text-[10px] text-[var(--ac-muted)] border border-dashed border-white/20">
            <span className="w-1.5 h-1.5 rounded-full bg-[var(--ac-muted)]" />
            ออฟไลน์
        </span>
    )
}

/** One label/value line inside a detail section. */
export function Row({ label, value }: { label: string; value: React.ReactNode }) {
    return (
        <div className="flex items-start justify-between gap-4 py-2 border-b border-[var(--ac-line)] last:border-0">
            <span className="text-xs text-[var(--ac-dim)] shrink-0">{label}</span>
            <span className="text-sm text-right tabular-nums break-all">{value}</span>
        </div>
    )
}

export function Section({
    title,
    hint,
    children,
}: {
    title: string
    hint?: string
    children: React.ReactNode
}) {
    return (
        <section className="ac-card overflow-hidden">
            <header className="px-5 py-3 border-b border-[var(--ac-line)]">
                <h2 className="text-sm tracking-tight">{title}</h2>
                {hint && <p className="text-[11px] text-[var(--ac-muted)] mt-0.5">{hint}</p>}
            </header>
            <div className="px-5 py-3">{children}</div>
        </section>
    )
}

/** 3h 04m 12s — the script sends uptime in seconds. */
export function formatUptime(seconds: number): string {
    const s = Math.max(0, Math.floor(seconds))
    const h = Math.floor(s / 3600)
    const m = Math.floor((s % 3600) / 60)
    const rest = s % 60

    if (h > 0) return `${h}h ${String(m).padStart(2, "0")}m`
    if (m > 0) return `${m}m ${String(rest).padStart(2, "0")}s`
    return `${rest}s`
}

/** "2 นาทีที่แล้ว" for a last-seen timestamp. */
export function timeAgo(value: string | Date): string {
    const diff = Date.now() - new Date(value).getTime()
    const sec = Math.floor(diff / 1000)

    if (sec < 10) return "เมื่อครู่"
    if (sec < 60) return `${sec} วินาทีที่แล้ว`

    const min = Math.floor(sec / 60)
    if (min < 60) return `${min} นาทีที่แล้ว`

    const hr = Math.floor(min / 60)
    if (hr < 24) return `${hr} ชั่วโมงที่แล้ว`

    return `${Math.floor(hr / 24)} วันที่แล้ว`
}
