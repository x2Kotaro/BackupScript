"use client"

import React, { useState, useEffect } from "react"
import Image from "next/image"
import Link from "next/link"
import {
  ShoppingBag,
  ShieldCheck,
  ChevronRight,
  ExternalLink,
  Plus,
  Sparkles,
  Zap,
  Layout,
  Cpu,
  Shield,
  ArrowRight,
  Play
} from "lucide-react"
import { AnimatePresence, motion } from "motion/react"

// Components
import { RecentPurchasesDomino } from "@/components/recent-purchases-domino"
import { TrustedBrands } from "@/components/trusted-brands"
import { Stagger, StaggerItem } from "@/components/motion"
import { riseVariants } from "@/lib/motion"

const SHOWCASE_ID = "QTLsVEc1RP8"

/**
 * YouTube facade: a still and a play button until the visitor clicks. The
 * real embed pulls ~1MB of player script and keeps the main thread busy,
 * so it only loads once someone actually wants to watch.
 */
function ShowcaseVideo() {
  const [playing, setPlaying] = useState(false)
  if (playing) {
    return (
      <iframe
        src={`https://www.youtube.com/embed/${SHOWCASE_ID}?autoplay=1`}
        title="VALKYRIE HUB Showcase"
        className="w-full h-full border-none"
        allow="autoplay; encrypted-media; picture-in-picture; fullscreen"
        allowFullScreen
      />
    )
  }
  return (
    <button
      type="button"
      onClick={() => setPlaying(true)}
      aria-label="เล่นวิดีโอ VALKYRIE HUB Showcase"
      className="group absolute inset-0 h-full w-full cursor-pointer"
    >
      <img
        src={`https://i.ytimg.com/vi_webp/${SHOWCASE_ID}/maxresdefault.webp`}
        alt=""
        loading="lazy"
        decoding="async"
        className="absolute inset-0 h-full w-full object-cover"
      />
      <span className="absolute inset-0 bg-black/20 transition-colors duration-200 group-hover:bg-black/10" />
      <span className="absolute left-1/2 top-1/2 flex h-16 w-16 -translate-x-1/2 -translate-y-1/2 items-center justify-center rounded-full bg-white text-black transition-[scale] duration-200 ease-in-out group-hover:scale-105">
        <Play className="ml-1 h-7 w-7 fill-current" />
      </span>
    </button>
  )
}

export default function Home() {
  const [openFaqIndex, setOpenFaqIndex] = useState<number | null>(0)
  const [mounted, setMounted] = useState(false)
  const [recentPurchases, setRecentPurchases] = useState<any[]>([])
  const [siteStats, setSiteStats] = useState<{ customers: number; months: number } | null>(null)

  useEffect(() => {
    setMounted(true)

    // Real counters, not marketing numbers — see app/api/stats/route.ts.
    fetch('/api/stats')
      .then((res) => (res.ok ? res.json() : null))
      .then((data) => {
        if (data && typeof data.customers === 'number') setSiteStats(data)
      })
      .catch((error) => console.error('Failed to fetch site stats:', error))

    const fetchRecentPurchases = async () => {
      try {
        const res = await fetch('/api/recent-purchases')
        if (res.ok) {
          const data = await res.json()
          setRecentPurchases(data)
        }
      } catch (error) {
        console.error('Failed to fetch recent purchases:', error)
      }
    }

    fetchRecentPurchases()
    const interval = setInterval(fetchRecentPurchases, 300000)
    return () => clearInterval(interval)
  }, [])

  const executors = [
    { name: "Wave", image: "/images/wave.png" },
    { name: "Seliware", image: "/images/seliware.jpg" },
    { name: "Delta", image: "/images/delta.png" },
    { name: "Potassium", image: "/images/Potassium.png" },
  ]

  // Rendered only once /api/stats answers, so the page never shows a
  // placeholder number that the real one then contradicts. The age stat reads
  // in months until the first anniversary, then switches to years on its own.
  const ageStat =
    siteStats && siteStats.months >= 12
      ? { value: `${Math.floor(siteStats.months / 12)}+`, title: "ปีที่เปิดให้บริการ" }
      : { value: `${siteStats?.months ?? 0}`, title: "เดือนที่เปิดให้บริการ" }

  const stats = siteStats
    ? [
      { value: siteStats.customers.toLocaleString(), title: "ผู้ใช้งานทั้งหมด", color: "text-white" },
      { value: ageStat.value, title: ageStat.title, color: "text-white" },
    ]
    : []

  const faqs = [
    {
      question: "ทำไมต้องเลือกใช้เรา?",
      answer: "เพราะเราใส่ใจทุกรายละเอียดรับฟังปัญหาของทุกคนพร้อมที่จะแก้ไขปัญหาทุกอย่างและราคาคุ้มค่าต่อการซื้อ",
    },
    {
      question: "ใช้งานในโทรศัพท์ได้ไหม?",
      answer: "คำตอบคือ ได้ครับเรารับรองทุกแพลตฟอร์มเพื่อสะดวกต่อการใช้งานของทุกคน",
    },
    {
      question: "ต้องใช้เงินเท่าไหร่ในการเริ่มต้นซื้อโปร?",
      answer: "โปรเริ่มต้นที่ราคา 99 บาทเท่านั้นเอง",
    },
    {
      question: "โอกาสโดนแบนหรือไม่หากใช้สคริปต์เรา?",
      answer: "การที่เราใช้สคริปต์มันมีโอกาสโดนแบนอยู่แล้วครับผม แต่ทางเรามีระบบป้องกัน Anti-Cheat ที่แน่นหนา (ใช้ต้องระวังโดนอัดคลิป)",
    },
    {
      question: "สามารถรับสคริปต์ได้ที่ไหน?",
      answer: "ทุกคนสามารถซื้อและมารับได้ Discord Server ได้เลย",
    },
    {
      question: "มีแอดมินคอยช่วยเหลือไหม?",
      answer: "ทางค่ายของเรามีแอดมินคอยช่วยเหลือตลอด อาจจะไม่ได้ช่วย 24 ชั่วโมงแต่ก็จะพยายามตอบให้อย่างไวที่สุดครับผม",
    },
  ]

  // Split on real spaces only. Thai has no word breaks, so the sentence is
  // authored as space-separated phrases and each phrase is one reveal chunk.
  const quoteWords = "สคริปต์ยุคใหม่ที่สร้างขึ้นด้วยความใส่ใจ มอบคุณภาพและความคุ้มค่าขั้นสุด อัปเดตฟรีตลอดชีพ พร้อมทีมงานที่พร้อมรับฟังความคิดเห็นคุณเสมอ".split(" ")

  return (
    <div className="min-h-screen bg-transparent text-zinc-100 relative overflow-x-hidden font-sans">

      <main className="relative z-10 pt-28 pb-20">
        {/* ==================== HERO SECTION ==================== */}
        <section className="relative py-12 md:py-20 text-center px-4 overflow-hidden">
          <Stagger immediate className="max-w-4xl mx-auto space-y-6 sm:space-y-8">
            {/* Main Headline */}
            <StaggerItem as="h1" className="text-5xl sm:text-6xl md:text-7xl lg:text-8xl font-bold tracking-tight leading-[1.1] text-white">
              VALKYRIE <span className="text-brand">HUB</span>
            </StaggerItem>

            {/* Subtitle */}
            <StaggerItem as="p" className="text-base sm:text-xl md:text-2xl text-zinc-400 max-w-2xl mx-auto font-normal leading-relaxed px-2">
              โปร Roblox ค่ายเปิดใหม่มาพร้อมคุณภาพฟังก์ชั่นสุดโกงหลากหลาย อัพเดทฟรีไม่ต้องเสียเงินเพิ่ม มีแอดมินคอยตอบไวทันใจแน่นอน
            </StaggerItem>

            {/* Action Buttons */}
            <StaggerItem className="flex flex-wrap items-center justify-center gap-4 pt-2">
              <Link
                href="/product"
                className="btn-brand group h-12 sm:h-13 px-8 text-sm sm:text-base flex items-center justify-center gap-2.5 font-bold rounded-xl hover:scale-[1.02] active:scale-[0.98] no-underline"
              >
                <ShoppingBag className="w-4 h-4 sm:w-5 sm:h-5" />
                <span>ซื้อเลย</span>
              </Link>

              <a
                href="https://discord.gg/PNnMkTRnuB"
                target="_blank"
                rel="noopener noreferrer"
                className="h-12 sm:h-13 px-7 text-sm sm:text-base flex items-center justify-center gap-2 rounded-xl border border-white/15 bg-white/[0.04] hover:bg-white/[0.08] hover:border-[#6ec8d2]/50 text-white font-semibold backdrop-blur-md transition-all duration-200 hover:scale-[1.02] active:scale-[0.98] no-underline"
              >
                <span>สอบถามเพิ่มเติม</span>
              </a>
            </StaggerItem>
          </Stagger>

          {/* Video Showcase Card */}
          <div className="mt-14 sm:mt-20 max-w-4xl mx-auto relative px-2">

            <motion.div
              initial="hidden"
              whileInView="show"
              viewport={{ once: true, amount: 0.2 }}
              variants={riseVariants}
              className="relative rounded-2xl sm:rounded-3xl border border-white/10 bg-[#0c0d10]/90 overflow-hidden shadow-2xl p-2 sm:p-3"
            >
              <div className="relative aspect-video w-full rounded-xl overflow-hidden bg-black/60 shadow-inner">
                <ShowcaseVideo />
              </div>
            </motion.div>
          </div>
        </section>

        {/* ==================== INTRO & STATS SECTION ==================== */}
        <section className="py-16 sm:py-24 relative overflow-hidden">
          {/* Header */}
          <div className="text-center mb-10 sm:mb-12 px-4">
            <h2 className="text-3xl sm:text-5xl font-bold text-white tracking-tight flex flex-col sm:flex-row items-center justify-center gap-1 sm:gap-3">
              <span>ทำความรู้จักกับ</span>
              <span>
                VALKYRIE <span className="text-brand">HUB</span>
              </span>
            </h2>
          </div>

          {/* Quote Card */}
          <div className="max-w-3xl mx-auto px-4 flex justify-center">
            <div className="w-full space-y-4 bg-zinc-900/30 backdrop-blur-xl p-6 sm:p-10 rounded-3xl border border-white/10 relative overflow-hidden shadow-2xl">
              <div className="text-4xl sm:text-6xl text-white/40 leading-none select-none -mb-3">
                ❝
              </div>

              <motion.p
                initial="hidden"
                whileInView="show"
                viewport={{ once: true, amount: 0.2 }}
                variants={riseVariants}
                className="text-base sm:text-2xl font-normal text-zinc-200 leading-relaxed"
              >
                {quoteWords.join(" ")}
              </motion.p>
            </div>
          </div>

          {/* Symmetrical Stats Counter */}
          {stats.length > 0 && (
            <div className="max-w-xl mx-auto px-4 mt-12 sm:mt-16">
              <div className="grid grid-cols-2 divide-x divide-white/10 text-center rounded-2xl bg-white/[0.02] border border-white/[0.06] p-4 sm:p-6 backdrop-blur-md">
                {stats.map((stat) => (
                  <div key={stat.title} className="space-y-1 sm:space-y-2 px-4">
                    <h3 className={`text-3xl sm:text-5xl font-bold ${stat.color}`}>
                      {stat.value}
                    </h3>
                    <p className="text-xs sm:text-sm text-white font-medium">
                      {stat.title}
                    </p>
                  </div>
                ))}
              </div>
            </div>
          )}
        </section>

        {/* ==================== FEATURES SECTION (SYMMETRICAL 2-COLUMN) ==================== */}
        <section id="features" className="py-16 sm:py-24 relative overflow-hidden">
          <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="text-center max-w-2xl mx-auto mb-12 sm:mb-16 space-y-3">
              <h2 className="text-3xl sm:text-5xl font-bold text-white tracking-tight">
                ทำไมต้องเลือก{" "}
                <span className="text-brand">ค่ายเรา?</span>
              </h2>
              <p className="text-sm sm:text-base text-zinc-400">
                สิ่งที่ทำให้ลูกค้าเลือกอยู่กับเรา ไม่ใช่แค่ราคา
              </p>
            </div>

            {/* Symmetrical 2-Column Feature Cards */}
            <Stagger className="grid grid-cols-1 md:grid-cols-2 gap-6 sm:gap-8 max-w-4xl mx-auto">
              {/* Feature 1 */}
              <motion.div
                variants={riseVariants}
                className="bg-zinc-900/30 backdrop-blur-xl p-6 sm:p-8 rounded-3xl border border-white/10 hover:border-[#23afdc]/40 transition-all duration-300 shadow-xl flex flex-col justify-between"
              >
                <div className="space-y-4">
                  <Zap className="w-7 h-7 text-[#6ec8d2]" />
                  <h3 className="text-xl sm:text-2xl font-bold text-white">
                    ราคาคุ้มค่า & ฟังก์ชันครบ
                  </h3>
                  <p className="text-zinc-400 text-sm sm:text-base leading-relaxed">
                    สคริปต์ของเรามีคุณภาพและราคาคุ้มค่าสำหรับคนที่ต้องการความคุ้มค่าสูงสุด พร้อมฟังก์ชันหลากหลายและอัปเดตฟรีตลอดการใช้งาน
                  </p>
                </div>

                <div className="mt-8 pt-5 border-t border-white/[0.06] flex items-center justify-between text-xs text-zinc-400">
                  <span>คุ้มค่า คุ้มราคา</span>
                  <span className="text-brand font-semibold">Best Value</span>
                </div>
              </motion.div>

              {/* Feature 2 */}
              <motion.div
                variants={riseVariants}
                className="bg-zinc-900/30 backdrop-blur-xl p-6 sm:p-8 rounded-3xl border border-white/10 hover:border-[#23afdc]/40 transition-all duration-300 shadow-xl flex flex-col justify-between"
              >
                <div className="space-y-4">
                  <Shield className="w-7 h-7 text-[#6ec8d2]" />
                  <h3 className="text-xl sm:text-2xl font-bold text-white">
                    บริการซัพพอร์ตตลอดชีพ
                  </h3>
                  <p className="text-zinc-400 text-sm sm:text-base leading-relaxed">
                    ค่ายของเรามีบริการหลังการขาย มีแอดมินคอยช่วยเหลือ ให้คำแนะนำ และแก้ไขปัญหาอย่างรวดเร็ว
                  </p>
                </div>

                <div className="mt-8 pt-5 border-t border-white/[0.06] flex items-center justify-between text-xs text-zinc-400">
                  <span>Support Team</span>
                  <span className="text-brand font-semibold">Fast Response</span>
                </div>
              </motion.div>
            </Stagger>
          </div>
        </section>

        {/* ==================== TRUSTED INFRASTRUCTURE ==================== */}
        <div className="relative left-1/2 w-screen -translate-x-1/2">
          <TrustedBrands />
        </div>

        {/* ==================== RECENT PURCHASES ==================== */}
        {mounted && recentPurchases.length > 0 && (
          <section className="py-14 sm:py-20 overflow-hidden">
            <div className="text-center mb-10 sm:mb-12 px-4 space-y-2">
              <h2 className="text-2xl sm:text-4xl font-bold text-white">
                การสั่งซื้อ <span className="text-brand">ล่าสุด</span> จากลูกค้า
              </h2>
              <p className="text-zinc-400 text-xs sm:text-sm">
                รายการที่เพิ่งซื้อไปสดๆ อัปเดตอัตโนมัติ
              </p>
            </div>
            <RecentPurchasesDomino items={recentPurchases} />
          </section>
        )}

        {/* ==================== FAQ SECTION (2-COL NERO STYLE) ==================== */}
        <section id="faq" className="py-16 sm:py-24 relative">
          <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-12 items-start">
              {/* Left Column (Sticky) */}
              <div className="lg:col-span-5 lg:sticky lg:top-28 space-y-3 sm:space-y-4">
                <h2 className="text-3xl sm:text-5xl font-bold text-white tracking-tight leading-tight">
                  คำถามที่ <span className="text-brand">พบบ่อย</span>
                </h2>
                <p className="text-zinc-400 text-sm sm:text-base">
                  รวมคำถามที่ลูกค้าถามเข้ามาบ่อยที่สุด แตะเพื่อดูคำตอบ
                </p>
              </div>

              {/* Right Column (Accordion List) */}
              <Stagger className="lg:col-span-7 divide-y divide-white/10">
                {faqs.map((faq, index) => {
                  const isOpen = openFaqIndex === index
                  return (
                    <motion.div key={index} variants={riseVariants} className="py-2 group">
                      <button
                        type="button"
                        onClick={() => setOpenFaqIndex(isOpen ? null : index)}
                        className="w-full py-5 flex items-start justify-between text-left cursor-pointer border-none bg-transparent"
                      >
                        <span
                          className={`text-base sm:text-lg font-bold transition-colors duration-200 pr-4 ${
                            isOpen ? "text-white" : "text-zinc-400 group-hover:text-white"
                          }`}
                        >
                          {faq.question}
                        </span>
                        <motion.div
                          animate={{ rotate: isOpen ? 45 : 0 }}
                          className={`mt-0.5 flex-shrink-0 ml-2 transition-colors ${
                            isOpen ? "text-[#23afdc]" : "text-zinc-400"
                          }`}
                        >
                          <Plus className="w-5 h-5" />
                        </motion.div>
                      </button>

                      <AnimatePresence>
                        {isOpen && (
                          <motion.div
                            initial={{ height: 0, opacity: 0 }}
                            animate={{ height: "auto", opacity: 1 }}
                            exit={{ height: 0, opacity: 0 }}
                            transition={{ duration: 0.25, ease: "easeInOut" }}
                            className="overflow-hidden"
                          >
                            <p className="pb-5 text-zinc-400 text-sm sm:text-base leading-relaxed pr-6">
                              {faq.answer}
                            </p>
                          </motion.div>
                        )}
                      </AnimatePresence>
                    </motion.div>
                  )
                })}
              </Stagger>
            </div>
          </div>
        </section>

      </main>
    </div>
  )
}
