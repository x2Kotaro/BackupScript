"use client"

import { useEffect, useState } from "react"
import Link from "next/link"
import { useRouter } from "next/navigation"
import { useSession } from "next-auth/react"
import { Check, Copy, Edit3, Loader2, Package, Save, Wallet, X } from "lucide-react"
import { motion } from "motion/react"
import { Stagger, StaggerItem } from "@/components/motion"
import { popStep, riseVariants } from "@/lib/motion"

type Status = "success" | "pending" | "failed"

interface Order {
    id: string
    detail: string
    purchasedKey?: string | null
    purchasedNote?: string | null
    amount: number
    createdAt: string
    status: Status
}

interface Topup {
    id: string
    detail: string
    amount: number
    createdAt: string
    status: Status
}

type Tab = "orders" | "topups"

const baht = (n: number) => n.toLocaleString("th-TH", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
const when = (iso: string) =>
    new Date(iso).toLocaleString("th-TH", { day: "numeric", month: "short", year: "numeric", hour: "2-digit", minute: "2-digit" })

const STATUS: Record<Status, { label: string; dot: string }> = {
    success: { label: "สำเร็จ", dot: "bg-[#23afdc]" },
    pending: { label: "รอดำเนินการ", dot: "bg-zinc-500" },
    failed: { label: "ไม่สำเร็จ", dot: "bg-red-400" },
}

function StatusTag({ status }: { status: Status }) {
    const s = STATUS[status] ?? STATUS.pending
    return (
        <span className="inline-flex items-center gap-1.5 rounded-full border border-white/[0.08] bg-white/[0.04] px-2 py-0.5 text-[11px] font-medium text-zinc-300">
            <span className={`h-1.5 w-1.5 rounded-full ${s.dot}`} />
            {s.label}
        </span>
    )
}

function Empty({ icon, title, text, href, cta }: { icon: React.ReactNode; title: string; text: string; href: string; cta: string }) {
    return (
        <div className="flex min-h-[420px] flex-col items-center justify-center px-6 py-16 text-center">
            <div className="mb-5 flex h-[72px] w-[72px] items-center justify-center rounded-full border border-[#23afdc]/25 bg-[#23afdc]/10 text-[#6ec8d2]">
                {icon}
            </div>
            <h3 className="text-lg font-bold text-white">{title}</h3>
            <p className="mt-1.5 text-sm text-zinc-400">{text}</p>
            <Link
                href={href}
                className="btn-brand mt-7 rounded-xl px-4 py-2 text-sm font-medium no-underline"
            >
                {cta}
            </Link>
        </div>
    )
}

export default function OrderHistoryPage() {
    const { status: sessionStatus } = useSession()
    const router = useRouter()
    const [tab, setTab] = useState<Tab>("orders")
    const [orders, setOrders] = useState<Order[] | null>(null)
    const [topups, setTopups] = useState<Topup[] | null>(null)
    const [copiedId, setCopiedId] = useState<string | null>(null)
    const [editingNoteId, setEditingNoteId] = useState<string | null>(null)
    const [tempNote, setTempNote] = useState("")
    const [savingNote, setSavingNote] = useState(false)

    useEffect(() => {
        if (sessionStatus === "unauthenticated") router.push("/")
    }, [sessionStatus, router])

    // Each tab loads the first time it is opened.
    useEffect(() => {
        if (sessionStatus !== "authenticated") return
        if (tab === "orders" && orders === null) {
            fetch("/api/user/orders")
                .then((r) => (r.ok ? r.json() : []))
                .then(setOrders)
                .catch(() => setOrders([]))
        }
        if (tab === "topups" && topups === null) {
            fetch("/api/user/orders?type=topup")
                .then((r) => (r.ok ? r.json() : []))
                .then(setTopups)
                .catch(() => setTopups([]))
        }
    }, [sessionStatus, tab, orders, topups])

    const copyKey = async (id: string, key: string) => {
        try {
            await navigator.clipboard.writeText(key)
            setCopiedId(id)
            setTimeout(() => setCopiedId((c) => (c === id ? null : c)), 1500)
        } catch { /* clipboard blocked: the key is selectable */ }
    }

    const saveNote = async (orderId: string) => {
        setSavingNote(true)
        try {
            const res = await fetch("/api/user/orders", {
                method: "PATCH",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ orderId, note: tempNote }),
            })
            if (res.ok) {
                setOrders((prev) => prev?.map((o) => (o.id === orderId ? { ...o, purchasedNote: tempNote } : o)) ?? prev)
                setEditingNoteId(null)
            }
        } finally {
            setSavingNote(false)
        }
    }

    const list = tab === "orders" ? orders : topups

    return (
        <main className="min-h-screen pb-20 pt-28 text-white">
            <Stagger className="mx-auto max-w-5xl px-4 sm:px-6" immediate>
                <StaggerItem className="mb-6 flex flex-col gap-5 md:flex-row md:items-end md:justify-between">
                    <div>
                        <h1 className="text-3xl font-bold tracking-tight text-white sm:text-4xl">ประวัติ <span className="text-brand">การสั่งซื้อ</span></h1>
                        <p className="mt-1.5 text-sm text-zinc-400 sm:text-base">ตรวจสอบรายการสั่งซื้อและธุรกรรมที่ผ่านมา</p>
                    </div>

                    <div className="flex w-full rounded-2xl border border-white/[0.06] bg-white/[0.04] p-1 md:w-auto">
                        {([
                            ["orders", "ประวัติการสั่งซื้อ"],
                            ["topups", "ประวัติการเติมเงิน"],
                        ] as const).map(([key, label]) => (
                            <button
                                key={key}
                                onClick={() => setTab(key)}
                                className={`flex-1 cursor-pointer rounded-xl px-5 py-2.5 text-sm transition-colors duration-200 md:flex-none ${
                                    tab === key
                                        ? "btn-brand font-medium"
                                        : "text-zinc-500 hover:text-zinc-300"
                                }`}
                            >
                                {label}
                            </button>
                        ))}
                    </div>
                </StaggerItem>

                <StaggerItem className="overflow-hidden rounded-2xl border border-white/[0.06] bg-white/[0.02] backdrop-blur-xl">
                    {list === null ? (
                        <div className="flex min-h-[420px] items-center justify-center">
                            <Loader2 className="h-6 w-6 animate-spin text-zinc-500" />
                        </div>
                    ) : list.length === 0 ? (
                        tab === "orders" ? (
                            <Empty
                                icon={<Package className="h-7 w-7" />}
                                title="ยังไม่มีรายการสั่งซื้อ"
                                text="เริ่มสั่งซื้อสินค้าเพื่อดูประวัติการสั่งซื้อของคุณที่นี่"
                                href="/product"
                                cta="เลือกซื้อสินค้า"
                            />
                        ) : (
                            <Empty
                                icon={<Wallet className="h-7 w-7" />}
                                title="ยังไม่มีรายการเติมเงิน"
                                text="เติมเงินเข้าบัญชีเพื่อดูประวัติการเติมเงินของคุณที่นี่"
                                href="/topup"
                                cta="เติมเงิน"
                            />
                        )
                    ) : tab === "orders" ? (
                        <Stagger as="ul" step={popStep(orders!.length)} immediate key="orders" className="divide-y divide-white/[0.05]">
                            {orders!.map((order) => (
                                <motion.li key={order.id} variants={riseVariants} className="space-y-3 px-5 py-5 sm:px-7">
                                    <div className="flex items-start justify-between gap-4">
                                        <div className="min-w-0">
                                            <div className="truncate text-base font-semibold text-white">
                                                {order.detail.replace("ซื้อสินค้า: ", "")}
                                            </div>
                                            <div className="mt-0.5 text-xs text-zinc-500">
                                                {when(order.createdAt)} · #{order.id.slice(-8).toUpperCase()}
                                            </div>
                                        </div>
                                        <div className="flex shrink-0 flex-col items-end gap-1.5">
                                            <span className="text-base font-bold text-white">฿{baht(order.amount)}</span>
                                            <StatusTag status={order.status} />
                                        </div>
                                    </div>

                                    {order.purchasedKey && (
                                        <div className="flex items-center gap-2 rounded-xl border border-white/[0.06] bg-black/30 py-2 pl-3.5 pr-2">
                                            <span className="min-w-0 flex-1 select-all break-all text-sm font-normal text-zinc-100">
                                                {order.purchasedKey}
                                            </span>
                                            <button
                                                onClick={() => copyKey(order.id, order.purchasedKey!)}
                                                title="คัดลอกคีย์"
                                                className="shrink-0 cursor-pointer rounded-lg p-2 text-zinc-400 transition-colors hover:bg-white/[0.08] hover:text-white"
                                            >
                                                {copiedId === order.id ? <Check className="h-4 w-4 text-white" /> : <Copy className="h-4 w-4" />}
                                            </button>
                                        </div>
                                    )}

                                    <div className="flex flex-wrap items-center justify-between gap-3 text-xs">
                                        {editingNoteId === order.id ? (
                                            <div className="flex items-center gap-1.5">
                                                <input
                                                    value={tempNote}
                                                    onChange={(e) => setTempNote(e.target.value)}
                                                    onKeyDown={(e) => e.key === "Enter" && saveNote(order.id)}
                                                    autoFocus
                                                    disabled={savingNote}
                                                    placeholder="โน้ตของคุณ"
                                                    className="w-48 rounded-lg border border-white/10 bg-white/[0.04] px-2.5 py-1.5 text-xs text-white focus:border-white/30 focus:outline-none"
                                                />
                                                <button onClick={() => saveNote(order.id)} disabled={savingNote} className="cursor-pointer rounded-lg p-1.5 text-zinc-300 hover:bg-white/[0.08] hover:text-white disabled:opacity-50">
                                                    {savingNote ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <Save className="h-3.5 w-3.5" />}
                                                </button>
                                                <button onClick={() => setEditingNoteId(null)} disabled={savingNote} className="cursor-pointer rounded-lg p-1.5 text-zinc-500 hover:bg-white/[0.08] hover:text-white">
                                                    <X className="h-3.5 w-3.5" />
                                                </button>
                                            </div>
                                        ) : (
                                            <button
                                                onClick={() => { setEditingNoteId(order.id); setTempNote(order.purchasedNote || "") }}
                                                className="group/note inline-flex cursor-pointer items-center gap-1.5 text-zinc-500 hover:text-zinc-300"
                                            >
                                                <span>โน้ต: {order.purchasedNote || "—"}</span>
                                                <Edit3 className="h-3 w-3 opacity-0 transition-opacity group-hover/note:opacity-100" />
                                            </button>
                                        )}
                                    </div>
                                </motion.li>
                            ))}
                        </Stagger>
                    ) : (
                        <Stagger as="ul" step={popStep(topups!.length)} immediate key="topups" className="divide-y divide-white/[0.05]">
                            {topups!.map((t) => (
                                <motion.li key={t.id} variants={riseVariants} className="flex items-center justify-between gap-4 px-5 py-4 sm:px-7">
                                    <div className="flex min-w-0 items-center gap-3.5">
                                        <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-white/[0.06] text-zinc-400">
                                            <Wallet className="h-4 w-4" />
                                        </div>
                                        <div className="min-w-0">
                                            <div className="truncate text-sm font-medium text-white">{t.detail}</div>
                                            <div className="mt-0.5 text-xs text-zinc-500">{when(t.createdAt)}</div>
                                        </div>
                                    </div>
                                    <div className="flex shrink-0 flex-col items-end gap-1.5">
                                        <span className="text-base font-bold text-white">+฿{baht(t.amount)}</span>
                                        <StatusTag status={t.status} />
                                    </div>
                                </motion.li>
                            ))}
                        </Stagger>
                    )}
                </StaggerItem>
            </Stagger>
        </main>
    )
}
