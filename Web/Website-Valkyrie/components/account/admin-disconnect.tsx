"use client"

import React from "react"
import { Loader2, Unplug } from "lucide-react"
import { swalConfirm } from "@/lib/swal"

/** Same menu as DISCONNECT_MINUTES in lib/kaitan-admin.ts; "" = until reconnected. */
const DURATIONS: { value: string; label: string }[] = [
    { value: "15", label: "15 นาที" },
    { value: "60", label: "1 ชั่วโมง" },
    { value: "360", label: "6 ชั่วโมง" },
    { value: "1440", label: "1 วัน" },
    { value: "10080", label: "7 วัน" },
    { value: "43200", label: "30 วัน" },
    { value: "", label: "จนกว่าจะปลดบล็อก" },
]

/** The admin's "danger" card on an account page: cut the account off the site. */
export function AdminDisconnect({ robloxId, name, onDone }: { robloxId: string; name: string; onDone: () => void }) {
    const [minutes, setMinutes] = React.useState("60")
    const [reason, setReason] = React.useState("")
    const [busy, setBusy] = React.useState(false)
    const [error, setError] = React.useState<string | null>(null)

    const disconnect = async () => {
        const ok = await swalConfirm({
            title: `ตัดการเชื่อมต่อ ${name}?`,
            text: "บัญชีจะหายจากเว็บ และเว็บจะปฏิเสธการรายงานของบัญชีนี้จนกว่าจะหมดเวลาบล็อก",
            danger: true,
            confirmText: "ตัดการเชื่อมต่อ",
        })
        if (!ok) return

        setBusy(true)
        setError(null)
        try {
            const res = await fetch(`/api/admin/kaitan/${encodeURIComponent(robloxId)}`, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({
                    action: "disconnect",
                    minutes: minutes === "" ? null : Number(minutes),
                    reason: reason.trim() || undefined,
                }),
            })
            if (!res.ok) {
                setError((await res.json().catch(() => null))?.error ?? "ทำรายการไม่สำเร็จ")
                return
            }
            onDone()
        } catch {
            setError("ทำรายการไม่สำเร็จ")
        } finally {
            setBusy(false)
        }
    }

    const field =
        "bg-white/[0.04] border border-[var(--ac-line)] rounded-lg px-3 py-2 text-xs text-white focus:outline-none focus:border-[var(--ac-accent)]"

    return (
        <div className="ac-card p-5 space-y-4">
            <div>
                <div className="text-sm">ตัดการเชื่อมต่อ (แอดมิน)</div>
                <p className="text-xs text-[var(--ac-muted)] mt-0.5">
                    บัญชีจะหายจากเว็บทั้งฝั่งลูกค้าและแอดมิน และเว็บจะปฏิเสธการรายงานของไอดีนี้จนหมดเวลาที่เลือก
                    ปลดบล็อกได้ที่แท็บ &quot;ถูกตัดการเชื่อมต่อ&quot; ในหน้า Script ที่เชื่อมอยู่
                </p>
            </div>
            <div className="flex flex-col sm:flex-row gap-3 sm:items-end">
                <label className="sm:w-48">
                    <span className="block text-[10px] text-[var(--ac-muted)] mb-1">บล็อกนาน</span>
                    <select value={minutes} onChange={(e) => setMinutes(e.target.value)} className={`${field} w-full cursor-pointer`}>
                        {DURATIONS.map((d) => (
                            <option key={d.value} value={d.value} className="bg-[#070a12]">
                                {d.label}
                            </option>
                        ))}
                    </select>
                </label>
                <label className="flex-1">
                    <span className="block text-[10px] text-[var(--ac-muted)] mb-1">เหตุผล (ไม่บังคับ)</span>
                    <input value={reason} maxLength={200} onChange={(e) => setReason(e.target.value)} className={`${field} w-full`} />
                </label>
                <button
                    onClick={disconnect}
                    disabled={busy}
                    className="flex items-center justify-center gap-2 px-4 py-2 rounded-lg text-xs border border-rose-400/40 text-rose-200 hover:bg-rose-500 hover:border-rose-500 hover:text-white transition-colors cursor-pointer disabled:opacity-50 shrink-0"
                >
                    {busy ? <Loader2 className="w-3.5 h-3.5 animate-spin" /> : <Unplug className="w-3.5 h-3.5" />}
                    ตัดการเชื่อมต่อ
                </button>
            </div>
            {error && <p className="text-xs text-rose-300">{error}</p>}
        </div>
    )
}
