import type React from "react"
import type { Metadata } from "next"
import { Footer } from "@/components/footer"
import { SessionProvider } from "@/components/providers/session-provider"
import { lineSeedSans } from "./fonts"
import { ToastProvider } from "@/components/Toast"
import { PageTransition } from "@/components/page-transition"
import { SiteNavbar } from "@/components/site-navbar"
import { MotionProvider } from "@/components/motion/motion-provider"
import { SmoothScroll } from "@/components/smooth-scroll"
import { ChunkErrorReload } from "@/components/chunk-error-reload"
import "./globals.css"

export const metadata: Metadata = {
  title: "Home - VALKYRIE HUB",
  description: "โปร Roblox ค่ายเปิดใหม่มาพร้อมคุณภาพฟังก์ชั่นสุดโกงหลากหลายอัพเดทฟรีไม่ต้องเสียเงินเพิ่มมีแอดมินคอยตอบไวทันใจแน่นอน",
  generator: "v0.app",
}

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode
}>) {
  return (
    <html lang="th" className={lineSeedSans.variable}>
      <body className="font-prompt antialiased relative">
        <div className="grid-background" />
        <ChunkErrorReload />
        <SmoothScroll />
        <MotionProvider>
          <SessionProvider>
            <ToastProvider>
              <SiteNavbar />
              <PageTransition>{children}</PageTransition>
            </ToastProvider>
          </SessionProvider>
          <Footer />
        </MotionProvider>
      </body>
    </html>
  )
}
