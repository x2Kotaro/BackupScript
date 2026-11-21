"use client"

import { Suspense, useCallback, useEffect, useRef, useState } from "react"
import {
  ArrowRight,
  Check,
  Clock,
  Copy,
  Gift,
  QrCode,
  X,
  Sparkles,
  AlertCircle,
  Wallet,
  Info,
} from "lucide-react"
import { useSearchParams } from "next/navigation"
import { useSession } from "next-auth/react"
import { swal } from "@/lib/swal"
import { AnimatePresence, motion } from "motion/react"
import { Stagger, StaggerItem } from "@/components/motion"
import { MovingGlow } from "@/components/motion/moving-glow"
import { EASE_OUT, overlayVariants } from "@/lib/motion"

type PaymentMethod = "promptpay" | "gift"

const PAYMENT_METHODS = [
  {
    id: "promptpay" as const,
    label: "พร้อมเพย์ (PromptPay)",
    sublabel: "สแกน QR Code ตรวจสอบยอดออโต้ 24 ชม.",
    badge: "แนะนำ",
    icon: QrCode,
  },
  {
    id: "gift" as const,
    label: "ทรูมันนี่ วอลเล็ท (TrueMoney)",
    sublabel: "วางลิงก์ซองของขวัญ / ซองอั่งเปา",
    badge: "ไม่มีค่าธรรมเนียม",
    icon: Gift,
  },
]

type BankInfo = {
  id: string
  amount: number
  expiresAt: number
  graceHours?: number
  account: { number: string; name: string; bank: string; qrImage: string }
}

export default function TopupPage() {
  return (
    <Suspense
      fallback={
        <>
          <main className="min-h-screen pt-28 pb-20 px-4 relative text-white flex items-center justify-center font-sans">
            <div className="w-8 h-8 border-2 border-white/20 border-t-white rounded-full animate-spin" />
          </main>
        </>
      }
    >
      <TopupContent />
    </Suspense>
  )
}

function TopupContent() {
  const { data: session } = useSession()
  const searchParams = useSearchParams()
  const [selectedMethod, setSelectedMethod] = useState<PaymentMethod>("promptpay")
  const [customAmount, setCustomAmount] = useState<string>("")
  const [giftLink, setGiftLink] = useState<string>("")
  const [isSubmitting, setIsSubmitting] = useState(false)

  // ── PromptPay bank transfer ──
  const [bankInfo, setBankInfo] = useState<BankInfo | null>(null)
  const [bankCountdown, setBankCountdown] = useState<number>(0)
  const [bankPaid, setBankPaid] = useState(false)
  const [bankLate, setBankLate] = useState(false)
  const [copied, setCopied] = useState<string>("")
  const successAlertShown = useRef(false)


  const closeBankModal = () => {
    setBankInfo(null)
    setBankPaid(false)
    setBankLate(false)
    setBankCountdown(0)
  }

  const copyText = (label: string, value: string) => {
    navigator.clipboard?.writeText(value).then(() => {
      setCopied(label)
      setTimeout(() => setCopied(""), 1500)
    }).catch(() => {})
  }

  const formatCountdown = useCallback((seconds: number) => {
    const m = Math.floor(seconds / 60)
    const s = seconds % 60
    return `${m.toString().padStart(2, "0")}:${s.toString().padStart(2, "0")}`
  }, [])

  // ── Countdown for transfer window ──
  useEffect(() => {
    if (!bankInfo || bankPaid) {
      setBankCountdown(0)
      return
    }
    const tick = () => {
      const left = Math.max(0, Math.round((bankInfo.expiresAt - Date.now()) / 1000))
      setBankCountdown(left)
      if (left <= 0) setBankLate(true)
    }
    tick()
    const interval = setInterval(tick, 1000)
    return () => clearInterval(interval)
  }, [bankInfo, bankPaid])

  // ── Poll for transfer status ──
  useEffect(() => {
    if (!bankInfo || bankPaid) return
    const pollInterval = setInterval(async () => {
      try {
        const res = await fetch(`/api/topup/bank/status?id=${bankInfo.id}`)
        const data = await res.json()
        if (data.status === "success" && !bankPaid) {
          setBankPaid(true)
          closeBankModal()
          swal.fire({
            title: "เติมเงินสำเร็จ",
            text: `ระบบได้เพิ่มยอดเงิน +${Number(data.amount || 0).toLocaleString()} บาท เรียบร้อยแล้ว`,
            icon: "success",
          })
          clearInterval(pollInterval)
        } else if (data.status === "awaiting") {
          setBankLate(true)
        } else if (data.status === "expired") {
          closeBankModal()
          clearInterval(pollInterval)
          swal.fire({
            title: "รายการหมดอายุ",
            text: "ถ้าคุณโอนเงินไปแล้วแต่ยอดยังไม่เข้า กรุณาติดต่อผู้ดูแลพร้อมสลิป",
            icon: "warning",
          })
        }
      } catch (error) {
        console.error("Bank poll error:", error)
      }
    }, 4000)
    return () => clearInterval(pollInterval)
  }, [bankInfo, bankPaid])

  // ── Handle return from payment redirects ──
  useEffect(() => {
    const status = searchParams.get("status")
    const amount = searchParams.get("amount")
    if (status === "success" && !successAlertShown.current) {
      successAlertShown.current = true
      swal.fire({
        title: "เติมเงินสำเร็จ",
        text: `ระบบได้เพิ่มยอดเงิน${amount ? ` +${Number(amount).toLocaleString()} บาท` : ""} เรียบร้อยแล้ว`,
        icon: "success",
      })
    } else if (status === "cancel") {
      swal.fire({
        title: "ยกเลิกการชำระเงิน",
        text: "เจ้าหน้าที่ได้รับข้อมูลการยกเลิกเรียบร้อยแล้ว",
        icon: "info",
      })
    } else if (status === "error") {
      swal.fire({
        title: "เกิดข้อผิดพลาด",
        text: "ไม่สามารถดำเนินการชำระเงินได้ในขณะนี้",
        icon: "error",
      })
    }
  }, [searchParams])

  const getAmountNumber = () => {
    const parsed = Number(customAmount)
    if (!Number.isFinite(parsed) || parsed <= 0) return null
    return parsed
  }

  const getCurrentTotal = () => {
    if (selectedMethod === "gift") return "ตามยอดในซอง"
    const amount = getAmountNumber()
    if (!amount) return "฿0"
    return `฿${amount.toLocaleString()}`
  }

  const isReady =
    selectedMethod === "gift" ? giftLink.trim().length > 0 : getAmountNumber() !== null

  const handleConfirmPayment = async () => {
    if (selectedMethod === "gift") {
      if (!giftLink.trim()) {
        swal.fire({
          title: "ข้อมูลไม่ครบถ้วน",
          text: "กรุณาใส่ลิงก์ซองทรูมันนี่ วอลเล็ท",
          icon: "warning",
        })
        return
      }
      setIsSubmitting(true)
      try {
        const res = await fetch("/api/topup/gift", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ giftLink: giftLink.trim() }),
        })
        const data = await res.json().catch(() => ({}))
        if (!res.ok) {
          swal.fire({
            title: "เติมเงินไม่สำเร็จ",
            text: data?.error || "เกิดข้อผิดพลาดในการเติมเงิน",
            icon: "error",
          })
          return
        }
        swal.fire({
          title: "เติมเงินสำเร็จ",
          text: `ระบบได้เพิ่มยอดเงิน +${Number(data.amount || 0).toLocaleString()} บาท เรียบร้อยแล้ว`,
          icon: "success",
        })
        setGiftLink("")
      } catch {
        swal.fire({
          title: "การเชื่อมต่อขัดข้อง",
          text: "ไม่สามารถติดต่อเซิร์ฟเวอร์ได้ กรุณาลองใหม่ภายหลัง",
          icon: "error",
        })
      } finally {
        setIsSubmitting(false)
      }
      return
    }

    // ── PromptPay / bank transfer ──
    const amount = getAmountNumber()
    if (!amount) {
      swal.fire({
        title: "ระบุยอดเงิน",
        text: "กรุณาระบุจำนวนเงินที่ต้องการเติม",
        icon: "warning",
      })
      return
    }

    setIsSubmitting(true)
    try {
      const res = await fetch("/api/topup/bank/create", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ amount }),
      })
      const data = await res.json().catch(() => ({}))
      if (!res.ok) {
        swal.fire({
          title: "ทำรายการไม่สำเร็จ",
          text: data?.error || "เกิดข้อผิดพลาด กรุณาลองใหม่",
          icon: "error",
        })
        return
      }
      setBankPaid(false)
      setBankLate(false)
      setBankInfo({
        id: data.id,
        amount: data.amount,
        expiresAt: data.expiresAt,
        graceHours: data.graceHours,
        account: data.account,
      })
    } catch {
      swal.fire({
        title: "การเชื่อมต่อขัดข้อง",
        text: "ไม่สามารถติดต่อเซิร์ฟเวอร์ได้ กรุณาลองใหม่ภายหลัง",
        icon: "error",
      })
    } finally {
      setIsSubmitting(false)
    }
  }

  // Thai banks run their nightly maintenance around 00:00–02:00; a PromptPay
  // transfer sent in that window can be held and not credit until it clears.
  // Recomputed every render — the countdown ticks once a second, so this flips
  // on its own if the modal is open across midnight.
  const bkkHour = Number(
    new Intl.DateTimeFormat("en-US", {
      timeZone: "Asia/Bangkok",
      hour: "2-digit",
      hour12: false,
    }).format(new Date()),
  )
  const bankMaintenanceWindow = bkkHour === 0 || bkkHour === 1

  return (
    <>

      <main className="min-h-screen pt-28 pb-24 px-4 relative text-white font-sans flex items-center justify-center">
        <MovingGlow />

        {/* Subtle background glow */}
        <div className="absolute top-1/3 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[500px] h-[300px] bg-white/[0.03] rounded-full blur-[120px] pointer-events-none" />

        <Stagger immediate className="w-full max-w-lg mx-auto relative z-10 space-y-6">

          {/* ── Minimal Header ── */}
          <StaggerItem className="text-center space-y-2">
            <h1 className="text-3xl sm:text-4xl font-bold tracking-tight text-white">
              เลือกช่องทาง{" "}<span className="text-brand">ชำระเงิน</span>
            </h1>
            <p className="text-zinc-400 text-sm">
              ทำรายการอัตโนมัติ รวดเร็ว ปลอดภัย ตลอด 24 ชม.
            </p>
          </StaggerItem>

          {/* ── Main Unified Card ── */}
          <StaggerItem className="rounded-3xl border border-white/10 bg-[#090a0d]/90 p-6 sm:p-8 space-y-6 shadow-2xl shadow-black/80">

            {/* Method Switcher Capsule */}
            <div className="grid grid-cols-2 p-1 rounded-2xl bg-white/[0.03] border border-white/[0.06]">
              {PAYMENT_METHODS.map((method) => {
                const active = selectedMethod === method.id
                const Icon = method.icon
                return (
                  <button
                    key={method.id}
                    type="button"
                    onClick={() => setSelectedMethod(method.id)}
                    className={`flex items-center justify-center gap-2.5 py-3 rounded-xl text-xs sm:text-sm font-semibold transition-all duration-200 cursor-pointer ${
                      active
                        ? "btn-brand"
                        : "text-zinc-400 hover:text-white"
                    }`}
                  >
                    <Icon className="w-4 h-4" />
                    <span>{method.label.split(" ")[0]}</span>
                  </button>
                )
              })}
            </div>

            {/* Form Section */}
            {selectedMethod === "gift" ? (
              <div className="space-y-3">
                <label className="text-xs font-medium text-zinc-400 block">
                  ลิงก์ซองของขวัญ TrueMoney Wallet
                </label>
                <input
                  type="text"
                  value={giftLink}
                  onChange={(e) => setGiftLink(e.target.value)}
                  placeholder="วางลิงก์ซอง https://gift.truemoney.com/..."
                  className="w-full h-12 bg-black/40 border border-white/10 rounded-2xl px-4 text-sm text-white focus:outline-none focus:border-[#23afdc] transition-all placeholder:text-zinc-600"
                />
              </div>
            ) : (
              <div className="space-y-3">
                <label className="text-xs font-medium text-zinc-400 block">
                  จำนวนเงินที่ต้องการเติม (บาท)
                </label>
                <input
                  type="text"
                  inputMode="decimal"
                  value={customAmount}
                  onChange={(e) => {
                    // digits and a single dot, at most two decimals — so a
                    // number input's "e", "+", "-" and spinner quirks are
                    // gone and the amount always parses cleanly.
                    const cleaned = e.target.value
                      .replace(/[^\d.]/g, "")
                      .replace(/(\..*)\./g, "$1")
                      .replace(/^(\d*\.\d{0,2}).*$/, "$1")
                    setCustomAmount(cleaned)
                  }}
                  placeholder="0.00"
                  className="w-full h-12 bg-black/40 border border-white/10 rounded-2xl px-4 text-sm text-white focus:outline-none focus:border-[#23afdc] transition-all placeholder:text-zinc-600"
                />
              </div>
            )}

            {/* Total / Points preview */}
            <div className="flex items-center justify-between py-3 border-y border-white/[0.06]">
              <span className="text-xs text-zinc-400">ยอดที่จะได้รับ</span>
              <span className="text-xl font-bold text-white">{getCurrentTotal()}</span>
            </div>

            {/* Submit Button */}
            <button
              type="button"
              onClick={handleConfirmPayment}
              disabled={isSubmitting || !isReady}
              className={`w-full py-4 rounded-2xl font-semibold text-sm flex items-center justify-center gap-2 transition-all duration-300 cursor-pointer ${
                isReady && !isSubmitting
                  ? "btn-brand active:scale-[0.99]"
                  : "bg-white/10 text-zinc-500 cursor-not-allowed border border-white/5"
              }`}
            >
              {isSubmitting ? (
                <div className="w-5 h-5 border-2 border-black/30 border-t-black rounded-full animate-spin" />
              ) : (
                <>
                  <span>{selectedMethod === "gift" ? "ยืนยันเติมเงิน" : "สร้าง QR พร้อมเพย์"}</span>
                  <ArrowRight className="w-4 h-4" />
                </>
              )}
            </button>
          </StaggerItem>

        </Stagger>
      </main>

      {/* ══════════════════════════════════════════ */}
      {/* ══  PromptPay / Bank Transfer Modal  ══ */}
      {/* ══════════════════════════════════════════ */}
      <AnimatePresence>
        {bankInfo && (
          <div className="fixed inset-0 z-[9999] flex items-center justify-center p-4">
            <motion.div
              initial="hidden"
              animate="show"
              exit="exit"
              variants={overlayVariants}
              className="absolute inset-0 bg-black/85"
              onClick={closeBankModal}
            />

            <motion.div
              initial={{ opacity: 0, scale: 0.95, y: 15 }}
              animate={{ opacity: 1, scale: 1, y: 0 }}
              exit={{ opacity: 0, scale: 0.96, y: 10 }}
              transition={{ duration: 0.25, ease: EASE_OUT }}
              className="relative w-full max-w-md bg-[#0a0b0e] border border-white/15 rounded-3xl shadow-2xl shadow-black overflow-hidden font-sans"
            >
              {/* Top Accent Line */}
              <div className="h-1 bg-gradient-to-r from-white via-zinc-400 to-white/20" />

              <button
                onClick={closeBankModal}
                className="absolute top-4 right-4 w-8 h-8 rounded-full bg-white/[0.05] hover:bg-white/10 border border-white/10 flex items-center justify-center text-zinc-400 hover:text-white transition-colors z-10"
              >
                <X size={15} />
              </button>

              <div className="p-6 sm:p-7 space-y-5">
                {/* Header */}
                <div className="text-center space-y-1">
                  <div className="inline-flex items-center gap-1.5 bg-white/10 border border-white/20 rounded-full px-3 py-1 text-xs font-semibold text-white mb-1">
                    <QrCode size={13} />
                    <span>สแกน QR พร้อมเพย์</span>
                  </div>
                  <h3 className="text-lg font-bold text-white">ชำระเงินเพื่อเติมเงิน</h3>
                  <p className="text-xs text-zinc-400">กรุณาสแกนและโอนเงินตามยอดที่ระบุด้านล่างให้ถูกต้อง</p>
                </div>

                {/* QR Display */}
                {bankInfo.account.qrImage && (
                  <div className="flex justify-center">
                    <div className="bg-white p-3.5 rounded-2xl shadow-xl">
                      <img
                        src={bankInfo.account.qrImage}
                        alt="QR Code สำหรับชำระเงิน"
                        className="w-48 h-48 rounded-xl object-contain"
                      />
                    </div>
                  </div>
                )}

                {/* Exact Amount Highlight */}
                <div className="rounded-2xl border border-white/15 bg-white/[0.04] p-4 text-center space-y-2">
                  <div className="text-xs font-medium text-zinc-400">ยอดที่ต้องโอนชำระ (ห้ามปัดเศษ)</div>
                  <div className="flex items-center justify-center gap-2">
                    <span className="text-3xl font-extrabold text-white tracking-tight">
                      ฿{bankInfo.amount.toFixed(2)}
                    </span>
                    <button
                      onClick={() => copyText("amount", bankInfo.amount.toFixed(2))}
                      className="p-1.5 rounded-lg bg-white/10 hover:bg-white/20 text-zinc-300 hover:text-white transition-all"
                      title="คัดลอกยอดเงิน"
                    >
                      {copied === "amount" ? (
                        <Check size={16} className="text-emerald-400" />
                      ) : (
                        <Copy size={16} />
                      )}
                    </button>
                  </div>
                  <div className="flex items-center justify-center gap-1.5 text-[11px] font-medium text-amber-300/90 bg-amber-500/10 border border-amber-500/20 py-1.5 px-2.5 rounded-xl">
                    <AlertCircle size={13} className="shrink-0" />
                    <span>กรุณาโอนเศษสตางค์ .{bankInfo.amount.toFixed(2).split(".")[1]} ให้ตรงยอด</span>
                  </div>
                </div>

                {/* Bank maintenance window warning */}
                {bankMaintenanceWindow && (
                  <div className="flex items-start gap-2 text-[11px] font-medium text-red-300 bg-red-500/10 border border-red-500/25 py-2 px-3 rounded-xl">
                    <AlertCircle size={14} className="shrink-0 mt-0.5" />
                    <span>
                      ช่วงเวลา 00:00 - 02:00 น. เป็นเวลาปิดปรับปรุงระบบของธนาคาร
                      หากโอนในช่วงนี้เงินอาจไม่เข้าทันทีหรือรายการค้าง
                      แนะนำให้โอนหลัง 02:00 น. หรือเก็บสลิปไว้ติดต่อผู้ดูแลหากยอดไม่เข้า
                    </span>
                  </div>
                )}

                {/* Bank Account Details */}
                <div className="space-y-2 text-xs">
                  {[
                    { label: "ธนาคาร", value: bankInfo.account.bank, key: "bank", copyable: false },
                    { label: "ชื่อบัญชี", value: bankInfo.account.name, key: "name", copyable: false },
                    { label: "เลขบัญชี", value: bankInfo.account.number, key: "number", copyable: true },
                  ].filter((r) => r.value).map((row) => (
                    <div
                      key={row.key}
                      className="flex items-center justify-between rounded-xl bg-white/[0.03] border border-white/[0.06] px-3.5 py-2.5"
                    >
                      <span className="text-zinc-400 font-medium">{row.label}</span>
                      <div className="flex items-center gap-2">
                        <span className="font-semibold text-white">{row.value}</span>
                        {row.copyable && (
                          <button
                            onClick={() => copyText(row.key, row.value)}
                            className="p-1 rounded bg-white/5 hover:bg-white/15 text-zinc-400 hover:text-white transition-colors"
                          >
                            {copied === row.key ? (
                              <Check size={13} className="text-emerald-400" />
                            ) : (
                              <Copy size={13} />
                            )}
                          </button>
                        )}
                      </div>
                    </div>
                  ))}
                </div>

                {/* Timer & Status */}
                <div className="text-center space-y-2 pt-1">
                  <div
                    className={`inline-flex items-center gap-2 px-3.5 py-1.5 rounded-xl border text-xs font-semibold ${
                      bankLate
                        ? "bg-amber-500/10 border-amber-500/20 text-amber-300"
                        : "bg-white/10 border-white/20 text-white"
                    }`}
                  >
                    <Clock size={14} />
                    <span>
                      {bankLate ? "หมดเวลาแนะนำ (ยังสามารถโอนได้)" : `เวลาที่เหลือ ${formatCountdown(bankCountdown)}`}
                    </span>
                  </div>

                  <p className="flex items-center justify-center gap-2 text-xs text-zinc-500">
                    <span className="w-2.5 h-2.5 border-2 border-white/20 border-t-white rounded-full animate-spin" />
                    กำลังรอการชำระเงิน · ระบบตรวจจับอัตโนมัติ
                  </p>
                </div>

                <button
                  onClick={closeBankModal}
                  className="w-full py-3 rounded-xl bg-white/10 hover:bg-white/15 border border-white/10 text-xs font-semibold text-zinc-300 hover:text-white transition-colors"
                >
                  ปิดหน้าต่าง
                </button>
              </div>
            </motion.div>
          </div>
        )}
      </AnimatePresence>
    </>
  )
}
