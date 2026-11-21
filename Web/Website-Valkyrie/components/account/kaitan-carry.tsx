"use client"

import React from "react"
import Image from "next/image"
import { ArrowRight, Crown, EyeOff, Loader2, Play, Swords, Users } from "lucide-react"

/**
 * Carry (แบกไก่), grouped by the server on its own (lib/kaitan-carry.ts):
 * accounts that want the same stage go in together, carried by the strongest
 * one that can clear it; a stage nobody in its bucket can clear borrows the
 * strongest free account. The card only shows the groups as they are right
 * now and holds the on/off switch, which is saved
 * like the Global Settings: server memory plus a copy in localStorage that is
 * sent again when the server has an older one (newest `at` wins).
 */

export interface CarryAccount {
    robloxId: string
    name: string
    avatarUrl: string | null
    online: boolean
    /** Start farm state the script reports (undefined = older script / unknown) */
    farming?: boolean
    /** what the script reports about its part in a carry */
    carry?: { role?: string; done?: boolean; jinwoo?: boolean; power?: number; damage?: number; want?: { group: string; label: string } } | null
}

interface Group {
    carrier: string
    kaitan: string[]
    stage?: { group: string; label: string }
    hide?: string[]
    borrowed?: boolean
}

interface Switch {
    enabled: boolean
    at: number
}

function storageKey(game: string) {
    return `kaitan-carry-auto:${game}`
}

function readLocal(game: string): Switch | null {
    try {
        const raw = window.localStorage.getItem(storageKey(game))
        const data = raw ? JSON.parse(raw) : null
        return data && typeof data.at === "number" && typeof data.enabled === "boolean" ? data : null
    } catch {
        return null
    }
}

function writeLocal(game: string, value: Switch) {
    try {
        window.localStorage.setItem(storageKey(game), JSON.stringify(value))
    } catch {
        // private window / blocked storage: the server copy still works until a restart
    }
}

async function push(game: string, value: Switch): Promise<{ carry: Switch; groups: Group[] } | null> {
    const res = await fetch("/api/kaitan/carry", {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ game, ...value }),
    })
    return res.ok ? await res.json() : null
}

function Avatar({ account, size = 22 }: { account?: CarryAccount; size?: number }) {
    return account?.avatarUrl ? (
        <Image src={account.avatarUrl} alt="" width={size} height={size} className="rounded-full bg-white/10 shrink-0" unoptimized />
    ) : (
        <span className="rounded-full bg-white/10 shrink-0" style={{ width: size, height: size }} />
    )
}

export function KaitanCarry({ game, accounts, onStarted }: { game: string; accounts: CarryAccount[]; onStarted?: () => void }) {
    const [state, setState] = React.useState<Switch>({ enabled: true, at: 0 })
    const [groups, setGroups] = React.useState<Group[]>([])
    const [saving, setSaving] = React.useState(false)
    const [starting, setStarting] = React.useState(false)
    const [error, setError] = React.useState<string | null>(null)

    // the switch: server copy vs our own, newest wins; then the groups every 10 s
    React.useEffect(() => {
        let cancelled = false
        const load = async (first: boolean) => {
            try {
                const res = await fetch(`/api/kaitan/carry?game=${game}`)
                if (!res.ok) return
                let data: { carry: Switch; groups: Group[] } = await res.json()
                const local = first ? readLocal(game) : null
                if (local && local.at > data.carry.at) data = (await push(game, local)) ?? data
                if (cancelled) return
                setState(data.carry)
                setGroups(data.groups)
                if (data.carry.at > 0) writeLocal(game, data.carry)
            } catch {
                // offline: keep what is shown
            }
        }
        load(true)
        // a hidden tab does not poll (no one is looking at the groups)
        const timer = setInterval(() => !document.hidden && load(false), 10_000)
        return () => {
            cancelled = true
            clearInterval(timer)
        }
    }, [game])

    const toggle = async () => {
        const next = { enabled: !state.enabled, at: Date.now() }
        setSaving(true)
        setError(null)
        try {
            const stored = await push(game, next)
            if (!stored) throw new Error()
            setState(stored.carry)
            setGroups(stored.groups)
            writeLocal(game, stored.carry)
        } catch {
            setError("บันทึกไม่สำเร็จ ลองใหม่อีกครั้ง")
        } finally {
            setSaving(false)
        }
    }

    const byId = React.useMemo(() => new Map(accounts.map((a) => [a.robloxId, a])), [accounts])
    const nameOf = (id: string) => byId.get(id)?.name ?? id
    const waiting = accounts.filter((a) => a.online && a.farming === false)
    const grouped = new Set(groups.flatMap((g) => [g.carrier, ...g.kaitan]))
    const reporting = accounts.filter((a) => a.online && a.farming !== false && a.carry?.want)
    const alone = reporting.filter((a) => !grouped.has(a.robloxId))
    const damageOf = (id: string) => byId.get(id)?.carry?.damage

    const startAll = async () => {
        if (waiting.length === 0) return
        setStarting(true)
        setError(null)
        try {
            const res = await fetch("/api/kaitan/farm", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ game, start: true }),
            })
            if (!res.ok) setError("สั่งเริ่มไม่สำเร็จ ลองใหม่อีกครั้ง")
            onStarted?.()
        } catch {
            setError("สั่งเริ่มไม่สำเร็จ ลองใหม่อีกครั้ง")
        } finally {
            setStarting(false)
        }
    }

    return (
        <div className="ac-card p-5 space-y-4">
            <div className="flex flex-col sm:flex-row sm:items-center gap-4">
                <div className="w-10 h-10 rounded-lg bg-white/[0.06] flex items-center justify-center shrink-0">
                    <Users className="w-5 h-5" />
                </div>
                <div className="flex-1 min-w-0">
                    <div className="text-sm">แบกไก่อัตโนมัติ</div>
                    <p className="text-xs text-[var(--ac-muted)] mt-0.5">
                        ไอดีที่ Damage เยอะสุดแบกไก่ก่อนเสมอ · ไอดีที่ลงด่านเดียวกันเข้าห้องเดียวกัน (ห้องละ 6)
                    </p>
                </div>
                <div className="flex items-center gap-2 shrink-0">
                    <button
                        onClick={startAll}
                        disabled={starting || waiting.length === 0}
                        title={waiting.length === 0 ? "ทุกไอดีเริ่มแล้ว หรือยังไม่ออนไลน์" : undefined}
                        className="flex items-center gap-1.5 px-4 py-2 rounded-lg text-xs border border-white/15 hover:bg-white/5 transition-colors cursor-pointer disabled:opacity-40 disabled:cursor-default"
                    >
                        {starting ? <Loader2 className="w-3.5 h-3.5 animate-spin" /> : <Play className="w-3.5 h-3.5" />}
                        เริ่มทั้งหมด{waiting.length > 0 ? ` (${waiting.length})` : ""}
                    </button>
                    <button
                        role="switch"
                        aria-checked={state.enabled}
                        onClick={toggle}
                        disabled={saving}
                        className={`relative w-11 h-6 rounded-full transition-colors cursor-pointer disabled:opacity-50 ${state.enabled ? "bg-[#23afdc]" : "bg-white/15"}`}
                        aria-label="เปิด/ปิด แบกไก่อัตโนมัติ"
                    >
                        <span className={`absolute top-0.5 w-5 h-5 rounded-full transition-all ${state.enabled ? "left-[22px] bg-white" : "left-0.5 bg-white/70"}`} />
                    </button>
                </div>
            </div>

            {error && <p className="text-[11px] text-rose-300">{error}</p>}

            {state.enabled && (
                <div className="space-y-2">
                    {groups.length === 0 ? (
                        <p className="text-[11px] text-[var(--ac-muted)]">
                            {reporting.length < 2
                                ? "ต้องมีไอดีที่เริ่มฟาร์มอยู่อย่างน้อย 2 ไอดีถึงจะจับกลุ่มได้"
                                : "ตอนนี้แต่ละไอดีลงคนละด่าน และไม่มีไอดีที่ต้องแบก - ฟาร์มของตัวเองไปก่อน"}
                        </p>
                    ) : (
                        groups.map((group) => (
                            <div key={group.carrier} className="rounded-lg border border-white/10 bg-white/[0.02] px-3 py-2.5 space-y-2">
                                <div className="flex items-center gap-2 text-[11px] text-[var(--ac-muted)]">
                                    <span className="truncate">{group.stage?.label ?? "Shadow Gate"}</span>
                                    {group.borrowed && <span className="shrink-0 rounded bg-white/5 px-1.5 py-0.5">มาช่วยแบก</span>}
                                    <span className="ml-auto shrink-0 tabular-nums">{group.kaitan.length + 1} / 6</span>
                                </div>
                                <div className="flex flex-wrap items-center gap-2">
                                    <span className="flex items-center gap-1.5 text-xs">
                                        <Crown className="w-3.5 h-3.5 text-white/70" />
                                        <Avatar account={byId.get(group.carrier)} />
                                        {nameOf(group.carrier)}
                                        {damageOf(group.carrier) !== undefined && (
                                            <span className="text-[10px] text-[var(--ac-muted)] tabular-nums">
                                                {damageOf(group.carrier)!.toLocaleString()} dmg/s
                                            </span>
                                        )}
                                    </span>
                                    <ArrowRight className="w-3.5 h-3.5 text-[var(--ac-muted)]" />
                                    {group.kaitan.map((id) => {
                                        const hides = group.hide?.includes(id) ?? true
                                        return (
                                            <span
                                                key={id}
                                                title={hides ? "ยังอ่อนไป ซ่อนรอตัวแบก" : "ตีด้วยกัน"}
                                                className="flex items-center gap-1.5 text-xs rounded-md bg-white/5 px-2 py-1"
                                            >
                                                <Avatar account={byId.get(id)} size={18} />
                                                {nameOf(id)}
                                                {hides ? (
                                                    <EyeOff className="w-3 h-3 text-[var(--ac-muted)]" />
                                                ) : (
                                                    <Swords className="w-3 h-3 text-[var(--ac-muted)]" />
                                                )}
                                            </span>
                                        )
                                    })}
                                </div>
                            </div>
                        ))
                    )}
                    {groups.length > 0 && alone.length > 0 && (
                        <p className="text-[11px] text-[var(--ac-muted)]">
                            อีก {alone.length} ไอดีฟาร์มเองไปก่อน (ลงคนละด่าน หรือห้องเต็ม)
                        </p>
                    )}
                    <p className="text-[10px] text-[var(--ac-muted)]">
                        ไอดีที่ไหวตีด้วยกัน (<Swords className="inline w-3 h-3" />) ไอดีที่ยังอ่อนซ่อนรอ (<EyeOff className="inline w-3 h-3" />)
                        · Damage วัดจากดาเมจจริงต่อวินาทีในด่าน · ไอดีที่เสร็จแล้วฟาร์ม Gem ที่ Shadow Gate และไปแบกเมื่อมีไก่
                        · ต้องกดเริ่มฟาร์มก่อนถึงจะเข้ากลุ่ม
                    </p>
                </div>
            )}
        </div>
    )
}
