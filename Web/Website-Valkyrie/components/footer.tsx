"use client"

import Link from "next/link"
import { usePathname } from "next/navigation"
import { ArrowUp, Heart, Shield, MessageCircle, Mail, ExternalLink, Sparkles } from "lucide-react"
import { motion } from "motion/react"
import Image from "next/image"

export function Footer() {
  const pathname = usePathname()

  // Hide footer on dashboard and account subpages
  if (
    pathname?.startsWith("/dashboard") ||
    pathname?.startsWith("/account/kaitan") ||
    pathname?.startsWith("/account/settings")
  ) {
    return null
  }

  const scrollToTop = () => {
    if (typeof window !== "undefined") {
      window.scrollTo({ top: 0, behavior: "smooth" })
    }
  }

  const currentYear = new Date().getFullYear()

  return (
    // Transparent on purpose: the page grid background shows through.
    <footer className="w-full bg-transparent border-t border-white/[0.08] pt-16 pb-12 text-zinc-400 relative overflow-hidden font-sans">

      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 relative z-10">
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-8 lg:gap-12 pb-10 border-b border-white/[0.06]">
          {/* Column 1 & 2: Branding & Socials */}
          <div className="lg:col-span-2 space-y-4">
            <Link href="/" className="inline-flex items-center gap-3 group">
              <Image
                src="/images/logo-valkyrie.png"
                alt="VALKYRIE HUB Logo"
                width={40}
                height={35}
                className="h-[35px] w-10 object-contain"
              />
              <div className="flex flex-col font-normal leading-none">
                <span className="text-lg tracking-wider text-white flex items-center gap-1.5">
                  VALKYRIE <span className="text-brand">HUB</span>
                  <span className="inline-block w-1.5 h-1.5 rounded-full bg-[var(--brand)]" />
                </span>
              </div>
            </Link>

            <p className="text-sm text-zinc-400 max-w-sm leading-relaxed font-normal">
              สคริปต์ยุคใหม่ที่สร้างขึ้นด้วยความใส่ใจ มอบคุณภาพและความคุ้มค่าขั้นสุด อัปเดตฟรีตลอดชีพ พร้อมทีมงานที่พร้อมรับฟังความคิดเห็นคุณเสมอ
            </p>
            
          </div>

          {/* Column 3: Navigation Links */}
          <div>
            <p className="text-xs font-semibold text-white uppercase tracking-wider mb-4">หน้าเพจ</p>
            <ul className="space-y-2.5 text-sm">
              <li>
                <Link href="/" className="hover:text-white transition-colors">
                  หน้าหลัก
                </Link>
              </li>
              <li>
                <Link href="/product" className="hover:text-white transition-colors">
                  สินค้าทั้งหมด
                </Link>
              </li>
              <li>
                <Link href="/topup" className="hover:text-white transition-colors">
                  เติมเงินเครดิต
                </Link>
              </li>
              <li>
                <Link href="/runner-status" className="hover:text-white transition-colors">
                  สถานะโปรแกรม
                </Link>
              </li>
            </ul>
          </div>

          {/* Column 4: Account & Support */}
          <div>
            <p className="text-xs font-semibold text-white uppercase tracking-wider mb-4">ติดต่อเรา</p>
            <ul className="space-y-2.5 text-sm">
              <li>
                <a
                  href="https://discord.gg/PNnMkTRnuB"
                  target="_blank"
                  rel="noopener noreferrer"
                  className="hover:text-white transition-colors flex items-center gap-1.5"
                >
                  <span>ติดต่อเราคลิกที่นี่</span>
                  <ExternalLink className="w-3 h-3 text-zinc-500" />
                </a>
              </li>
            </ul>
          </div>
        </div>

        {/* Bottom Legal & Copyright Bar */}
        <div className="pt-8 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs text-zinc-500">
          <p>
            © {currentYear} VALKYRIE HUB — All Rights Reserved.
          </p>

          <div className="flex items-center gap-1.5 text-zinc-400">
            <span>Developer By</span>
            <span>Phoenix • Powered by VALKYRIE HUB</span>
          </div>
        </div>
      </div>
    </footer>
  )
}
