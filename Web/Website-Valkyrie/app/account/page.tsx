"use client"

import React from "react"
import Link from "next/link"
import Image from "next/image"
import { useSession } from "next-auth/react"
import { ArrowRight, Copy, Check, FileCode2, Loader2, ShoppingBag, Wallet } from "lucide-react"
import { AccountShell } from "@/components/account/shell"
import { ProgressBar, Row, Section, StatCard, StatusChip, timeAgo } from "@/components/account/bits"

interface Profile {
    id: string
    discordId: string
    name: string | null
    email: string | null
    image: string | null
    role: string
    balance: number
    twoFactorEnabled: boolean
    createdAt: string
    purchaseCount: number
}

interface AccountRow {
    robloxId: string
    mode?: "manual" | "kaitan"
    robloxName: string | null
    displayName: string | null
    avatarUrl: string | null
    phase: string | null
    action: string | null
    progress: number
    done: boolean
    online: boolean
    lastSeenAt: string
}

interface Summary {
    total: number
    online: number
    done: number
    averageProgress: number
}

export default function AccountOverviewPage() {
    const { data: session } = useSession()
    const [profile, setProfile] = React.useState<Profile | null>(null)
    const [accounts, setAccounts] = React.useState<AccountRow[]>([])
    const [summary, setSummary] = React.useState<Summary | null>(null)
    const [loading, setLoading] = React.useState(true)
    const [copied, setCopied] = React.useState(false)

    React.useEffect(() => {
        let alive = true

        const load = async () => {
            const [profileRes, kaitanRes] = await Promise.all([
                fetch("/api/user/profile").then((r) => (r.ok ? r.json() : null)).catch(() => null),
                fetch("/api/kaitan/accounts").then((r) => (r.ok ? r.json() : null)).catch(() => null),
            ])

            if (!alive) return

            setProfile(profileRes)
            setAccounts(kaitanRes?.accounts ?? [])
            setSummary(kaitanRes?.summary ?? null)
            setLoading(false)
        }

        load()

        return () => {
            alive = false
        }
    }, [])

    const copyId = () => {
        if (!profile?.discordId) return

        navigator.clipboard.writeText(profile.discordId)
        setCopied(true)
        setTimeout(() => setCopied(false), 1500)
    }

    // the three most interesting runs: the ones still moving, best first
    // Done/progress only mean something for Kaitan runs: a manual run has no
    // goal, and counting it would drag the average towards zero.
    const kaitanRuns = accounts.filter((a) => (a.mode ?? "kaitan") === "kaitan")
    const manualCount = accounts.length - kaitanRuns.length
    const kaitanAverage =
        kaitanRuns.length === 0 ? 0 : kaitanRuns.reduce((sum, a) => sum + a.progress, 0) / kaitanRuns.length

    const highlights = [...accounts]
        .sort((a, b) => Number(b.online) - Number(a.online) || b.progress - a.progress)
        .slice(0, 3)

    return (
        <AccountShell title="ภาพรวม" subtitle="ข้อมูลบัญชีและสถานะการรันของคุณ">
            {loading ? (
                <div className="flex items-center justify-center py-24 text-[var(--ac-muted)]">
                    <Loader2 className="w-5 h-5 animate-spin" />
                </div>
            ) : (
                <div className="space-y-6 max-w-6xl">
                    {/* ── profile ── */}
                    <div className="ac-card p-6">
                        <div className="flex flex-col sm:flex-row sm:items-center gap-5">
                            {profile?.image || session?.user?.image ? (
                                <Image
                                    src={(profile?.image || session?.user?.image) as string}
                                    alt=""
                                    width={72}
                                    height={72}
                                    className="rounded-full shrink-0"
                                    unoptimized
                                />
                            ) : (
                                <div className="w-[72px] h-[72px] rounded-full bg-[var(--ac-active)] shrink-0" />
                            )}

                            <div className="min-w-0 flex-1">
                                <div className="flex items-center gap-2 flex-wrap">
                                    <h2 className="text-xl tracking-tight truncate">
                                        {profile?.name ?? session?.user?.name ?? "-"}
                                    </h2>
                                    <span className="px-2 py-0.5 rounded text-[10px] uppercase tracking-tight bg-white/10 border border-white/20">
                                        {profile?.role ?? "user"}
                                    </span>
                                    {profile?.twoFactorEnabled && (
                                        <span className="px-2 py-0.5 rounded text-[10px] uppercase tracking-tight border border-dashed border-white/20 text-[var(--ac-muted)]">
                                            2FA
                                        </span>
                                    )}
                                </div>

                                <button
                                    onClick={copyId}
                                    className="mt-1 inline-flex items-center gap-1.5 text-xs text-[var(--ac-muted)] hover:text-white transition-colors cursor-pointer"
                                    title="คัดลอก Discord ID"
                                >
                                    <span className="tabular-nums">ID {profile?.discordId ?? "-"}</span>
                                    {copied ? <Check className="w-3 h-3" /> : <Copy className="w-3 h-3" />}
                                </button>

                                {profile?.email && (
                                    <div className="text-xs text-[var(--ac-muted)] mt-0.5 truncate">{profile.email}</div>
                                )}
                            </div>
                        </div>
                    </div>

                    {/* ── numbers ── */}
                    <div className="grid grid-cols-2 lg:grid-cols-3 gap-3">
                        <StatCard
                            label="บัญชีที่รันสคริปต์"
                            value={summary?.total ?? 0}
                            hint={`ธรรมดา ${manualCount} · ไก่ตัน ${kaitanRuns.length} · ออนไลน์ ${summary?.online ?? 0}`}
                            icon={<FileCode2 className="w-4 h-4" />}
                        />
                        <StatCard
                            label="ไก่ตันเสร็จแล้ว"
                            value={kaitanRuns.filter((a) => a.done).length}
                            hint={kaitanRuns.length ? `จาก ${kaitanRuns.length} บัญชี` : "ยังไม่มีข้อมูล"}
                        />
                        <StatCard
                            label="ความคืบหน้าไก่ตันเฉลี่ย"
                            value={`${kaitanAverage.toFixed(1)}%`}
                            hint="ถ่วงน้ำหนักจากเป้าหมายใน Lua"
                        />
                    </div>

                    <div className="grid lg:grid-cols-2 gap-6">
                        {/* ── highlights ── */}
                        <Section
                            title="บัญชีที่กำลังรัน"
                            hint={accounts.length === 0 ? "ยังไม่มีสคริปต์ส่งข้อมูลเข้ามา" : undefined}
                        >
                            {highlights.length === 0 ? (
                                <div className="py-6 text-center text-sm text-[var(--ac-muted)]">
                                    ตอนนี้ยังไม่มีข้อมูล
                                    <div className="mt-3">
                                        <Link
                                            href="/account/settings"
                                            className="inline-flex items-center gap-1.5 text-xs text-white hover:underline"
                                        >
                                            ไปที่ตั้งค่า <ArrowRight className="w-3 h-3" />
                                        </Link>
                                    </div>
                                </div>
                            ) : (
                                <div className="space-y-4 py-1">
                                    {highlights.map((row) => (
                                        <Link
                                            key={row.robloxId}
                                            href={`/account/kaitan/${row.robloxId}?mode=${row.mode ?? "kaitan"}`}
                                            className="block group"
                                        >
                                            <div className="flex items-center gap-3 mb-2">
                                                {row.avatarUrl ? (
                                                    <Image
                                                        src={row.avatarUrl}
                                                        alt=""
                                                        width={28}
                                                        height={28}
                                                        className="rounded-full bg-white/5 shrink-0"
                                                        unoptimized
                                                    />
                                                ) : (
                                                    <div className="w-7 h-7 rounded-full bg-white/5 shrink-0" />
                                                )}
                                                <div className="min-w-0 flex-1">
                                                    <div className="text-sm truncate group-hover:underline">
                                                        {row.displayName ?? row.robloxName ?? row.robloxId}
                                                    </div>
                                                    <div className="text-[11px] text-[var(--ac-muted)] truncate">
                                                        {row.phase ?? "-"}
                                                        {row.action ? ` · ${row.action}` : ""}
                                                    </div>
                                                </div>
                                                <StatusChip online={row.online} done={(row.mode ?? "kaitan") === "kaitan" && row.done} />
                                            </div>
                                            {(row.mode ?? "kaitan") === "kaitan" && <ProgressBar value={row.progress} />}
                                        </Link>
                                    ))}

                                    {accounts.length > highlights.length && (
                                        <Link
                                            href="/account/kaitan"
                                            className="inline-flex items-center gap-1.5 text-xs text-[var(--ac-dim)] hover:text-white transition-colors"
                                        >
                                            ดูทั้งหมด {accounts.length} บัญชี <ArrowRight className="w-3 h-3" />
                                        </Link>
                                    )}
                                </div>
                            )}
                        </Section>

                        {/* ── account facts ── */}
                        <Section title="ข้อมูลบัญชี">
                            <Row label="ชื่อผู้ใช้" value={profile?.name ?? "-"} />
                            <Row label="Discord ID" value={profile?.discordId ?? "-"} />
                            <Row label="อีเมล" value={profile?.email ?? "ไม่ได้ผูก"} />
                            <Row
                                label="สมัครเมื่อ"
                                value={
                                    profile?.createdAt
                                        ? `${new Date(profile.createdAt).toLocaleDateString("th-TH", {
                                              day: "2-digit",
                                              month: "short",
                                              year: "numeric",
                                          })} (${timeAgo(profile.createdAt)})`
                                        : "-"
                                }
                            />
                        </Section>
                    </div>
                </div>
            )}
        </AccountShell>
    )
}
