"use client"

import { useEffect, useState } from "react"
import Link from "next/link"
import {
    Dialog,
    DialogContent,
    DialogHeader,
    DialogTitle,
    DialogDescription,
} from "@/components/ui/dialog"
import { AlertTriangle, ArrowRight, Check, Copy, Loader2 } from "lucide-react"

export interface PurchasableProduct {
    id: string
    name: string
    image?: string | null
    price: number
    originalPrice?: number | null
    duration?: string | null
    stock?: number
    features?: string[]
    /** Per-product purchase agreement, one rule per line. Set in Dashboard > Product. */
    terms?: string | null
}

type Stage = "confirm" | "success"

const baht = (n: number) =>
    n.toLocaleString("th-TH", { minimumFractionDigits: 2, maximumFractionDigits: 2 })

/**
 * Purchase confirm + receipt. The confirm step is just the agreement checkbox:
 * the details and the purchase terms (lib/purchase-terms.ts) are on the
 * product page the buyer is coming from. The balance is still checked here.
 */
export function PurchaseDialog({
    product,
    open,
    onOpenChange,
    onPurchased,
}: {
    product: PurchasableProduct | null
    open: boolean
    onOpenChange: (open: boolean) => void
    onPurchased?: (result: { key: string; newBalance: number }) => void
}) {
    const [stage, setStage] = useState<Stage>("confirm")
    const [loading, setLoading] = useState(false)
    const [error, setError] = useState<string | null>(null)
    const [balance, setBalance] = useState<number | null>(null)
    const [receipt, setReceipt] = useState<{ key: string; note?: string | null; newBalance: number } | null>(null)
    const [copied, setCopied] = useState(false)
    const [agreed, setAgreed] = useState(false)
    const [signedOut, setSignedOut] = useState(false)

    useEffect(() => {
        if (!open) return
        setStage("confirm")
        setError(null)
        setReceipt(null)
        setCopied(false)
        setBalance(null)
        setAgreed(false)
        setSignedOut(false)

        let cancelled = false
        fetch("/api/user/profile")
            .then((res) => {
                if (res.status === 401 && !cancelled) setSignedOut(true)
                return res.ok ? res.json() : null
            })
            .then((data) => {
                if (!cancelled && data && typeof data.balance === "number") setBalance(data.balance)
            })
            .catch(() => { })
        return () => {
            cancelled = true
        }
    }, [open])

    if (!product) return null

    const balanceReady = balance !== null
    const remaining = balanceReady ? balance - product.price : 0
    const shortfall = balanceReady && remaining < 0 ? Math.abs(remaining) : 0
    const inStock = (product.stock ?? 1) > 0
    const canBuy = balanceReady && shortfall === 0 && inStock && agreed

    const executePurchase = async () => {
        setLoading(true)
        setError(null)
        try {
            const res = await fetch("/api/shop/purchase", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ productId: product.id }),
            })
            const data = await res.json()
            if (!res.ok) throw new Error(data.error || "เกิดข้อผิดพลาดในการซื้อสินค้า")

            const payload = data.data || {}
            setReceipt({
                key: payload.key || "",
                note: payload.note ?? payload.transaction?.purchasedNote ?? null,
                newBalance: typeof payload.newBalance === "number" ? payload.newBalance : Math.max(0, remaining),
            })
            setStage("success")
            onPurchased?.({ key: payload.key || "", newBalance: payload.newBalance ?? 0 })
        } catch (err: any) {
            setError(err?.message || "ไม่สามารถติดต่อเซิร์ฟเวอร์ได้")
        } finally {
            setLoading(false)
        }
    }

    const copyKey = async () => {
        if (!receipt?.key) return
        try {
            await navigator.clipboard.writeText(receipt.key)
            setCopied(true)
            setTimeout(() => setCopied(false), 2000)
        } catch {
            setError("คัดลอกไม่สำเร็จ กรุณาคัดลอกด้วยตนเอง")
        }
    }

    const handleOpenChange = (next: boolean) => {
        if (!next && stage === "success") {
            onOpenChange(false)
            window.location.reload()
            return
        }
        if (!next && loading) return
        onOpenChange(next)
    }

    const confirmLabel = signedOut
        ? "เข้าสู่ระบบก่อนสั่งซื้อ"
        : !balanceReady
        ? "กำลังตรวจสอบยอดเงิน..."
        : !inStock
            ? "สินค้าหมดชั่วคราว"
            : "ยืนยันการสั่งซื้อ"

    return (
        <Dialog open={open} onOpenChange={handleOpenChange}>
            <DialogContent
                showCloseButton={!loading}
                className={`bg-[#0b0e16] border-white/10 text-white w-[92vw] p-0 gap-0 overflow-hidden rounded-3xl shadow-2xl shadow-black font-sans ${stage === "confirm" ? "sm:max-w-[440px]" : "sm:max-w-[480px]"}`}
            >
                {stage === "confirm" ? (
                    <div className="p-6 space-y-5">
                        <DialogHeader className="space-y-1 text-left pr-8">
                            <DialogTitle className="text-lg font-bold text-white">ยืนยันการสั่งซื้อ</DialogTitle>
                            <DialogDescription className="text-xs text-zinc-400">
                                โปรดอ่านรายละเอียดสินค้าให้ครบก่อนยืนยัน
                            </DialogDescription>
                        </DialogHeader>

                        <label className="flex items-start gap-3 cursor-pointer select-none rounded-2xl px-1 py-2 text-sm text-zinc-200">
                            <span className="relative mt-px flex h-5 w-5 shrink-0 items-center justify-center">
                                <input
                                    type="checkbox"
                                    checked={agreed}
                                    onChange={(e) => setAgreed(e.target.checked)}
                                    disabled={loading}
                                    className="peer h-5 w-5 cursor-pointer appearance-none rounded-md border border-white/15 bg-white/[0.08] transition-colors duration-150 checked:border-[#23afdc] checked:bg-[#23afdc] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white/40"
                                />
                                <Check className="pointer-events-none absolute h-3.5 w-3.5 stroke-[3] text-white opacity-0 transition-opacity duration-150 peer-checked:opacity-100" />
                            </span>
                            <span className="leading-snug">
                                ข้าพเจ้าได้อ่านรายละเอียดสินค้าเรียบร้อยแล้ว และยอมรับเงื่อนไขการสั่งซื้อ
                            </span>
                        </label>

                        {balanceReady && shortfall > 0 && (
                            <div className="flex items-center justify-between gap-3 rounded-2xl border border-white/[0.08] bg-white/[0.03] px-4 py-3 text-xs">
                                <span className="text-zinc-300">
                                    เครดิตไม่พอ ขาดอีก <span className="font-semibold text-white">฿{baht(shortfall)}</span>
                                </span>
                                <Link
                                    href="/topup"
                                    className="btn-buy shrink-0 rounded-full px-3 py-1.5 font-semibold no-underline"
                                >
                                    เติมเงิน
                                </Link>
                            </div>
                        )}

                        {error && (
                            <div className="flex items-start gap-2.5 rounded-2xl border border-white/[0.08] bg-white/[0.03] px-4 py-3 text-xs text-zinc-200">
                                <AlertTriangle className="mt-0.5 h-4 w-4 shrink-0 text-zinc-400" />
                                <span>{error}</span>
                            </div>
                        )}

                        <div className="flex items-center justify-end gap-2.5 pt-1">
                            <button
                                onClick={() => onOpenChange(false)}
                                disabled={loading}
                                className="rounded-full border border-white/15 px-5 py-2.5 text-sm font-medium text-zinc-200 transition-colors hover:bg-white/[0.06] hover:text-white cursor-pointer"
                            >
                                ยกเลิก
                            </button>
                            <button
                                onClick={executePurchase}
                                disabled={loading || !canBuy}
                                className={`flex items-center gap-2 rounded-full px-5 py-2.5 text-sm font-semibold transition-colors ${
                                    canBuy && !loading
                                        ? "btn-buy cursor-pointer"
                                        : "cursor-not-allowed bg-white/10 text-zinc-500"
                                }`}
                            >
                                {loading && <Loader2 className="h-4 w-4 animate-spin" />}
                                {loading ? "กำลังทำรายการ..." : confirmLabel}
                            </button>
                        </div>
                    </div>
                ) : (
                    /* ── Success Receipt View ── */
                    <div className="p-7 text-center space-y-6">
                        <div className="w-16 h-16 rounded-3xl btn-buy flex items-center justify-center mx-auto">
                            <Check className="w-8 h-8 stroke-[3]" />
                        </div>

                        <div className="space-y-1.5">
                            <h3 className="text-2xl font-bold text-white tracking-tight">ชำระเงินสำเร็จ</h3>
                            <p className="text-xs text-zinc-400">
                                ระบบได้ส่งมอบคีย์ <strong className="text-white">{product.name}</strong> ให้คุณเรียบร้อยแล้ว
                            </p>
                        </div>

                        {/* Key Box */}
                        <div className="rounded-2xl border border-white/15 bg-white/[0.03] p-4 text-left space-y-2.5">
                            <span className="text-[10px] font-bold uppercase tracking-wider text-zinc-500 block">
                                License Key ของคุณ
                            </span>
                            <div className="flex items-center gap-2 bg-black/60 border border-white/10 rounded-xl px-3.5 py-3">
                                <span className="flex-1 text-sm font-normal text-white break-all select-all">
                                    {receipt?.key || "—"}
                                </span>
                                <button
                                    onClick={copyKey}
                                    className="p-2 rounded-lg bg-white/10 hover:bg-white/20 text-zinc-300 hover:text-white transition-all shrink-0 cursor-pointer"
                                    title="คัดลอกคีย์"
                                >
                                    {copied ? <Check className="w-4 h-4 text-emerald-400" /> : <Copy className="w-4 h-4" />}
                                </button>
                            </div>
                            {receipt?.note && (
                                <p className="text-[11px] text-zinc-400 leading-relaxed pt-1">
                                    {receipt.note}
                                </p>
                            )}
                        </div>

                        <div className="flex items-center justify-between text-xs px-2 text-zinc-400">
                            <span>ยอดเงินคงเหลือปัจจุบัน</span>
                            <span className="font-bold text-white">฿{baht(receipt?.newBalance ?? 0)}</span>
                        </div>

                        <div className="flex items-center gap-3 pt-2">
                            <button
                                onClick={() => handleOpenChange(false)}
                                className="w-28 py-3 rounded-xl bg-white/[0.05] hover:bg-white/10 border border-white/10 font-semibold text-xs text-zinc-300 hover:text-white transition-all cursor-pointer"
                            >
                                ปิด
                            </button>
                            <Link
                                href="/orders"
                                className="btn-buy flex-1 py-3 px-4 rounded-xl font-semibold text-xs sm:text-sm transition-all no-underline flex items-center justify-center gap-2"
                            >
                                <span>ดูประวัติการสั่งซื้อ</span>
                                <ArrowRight className="w-4 h-4" />
                            </Link>
                        </div>
                    </div>
                )}
            </DialogContent>
        </Dialog>
    )
}

export default PurchaseDialog

