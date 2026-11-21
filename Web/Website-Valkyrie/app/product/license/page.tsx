import { MovingGlow } from "@/components/motion/moving-glow"
import { LicenseView } from "@/components/product/license-view"
import { getCategoryBySlug } from "@/lib/shop"
import type { Metadata } from "next"

export const metadata: Metadata = {
  title: "License - VALKYRIE HUB",
  description: "เลือกแพลนที่เหมาะสมกับคุณ เพื่อปลดล็อคความสามารถทั้งหมดของ VALKYRIE HUB",
}

// Data caching lives in `getCategoryBySlug` (60s). See app/product/page.tsx.
export const dynamic = "force-dynamic"

export default async function LicensePage() {
  // Was fetching /api/shop — the entire catalogue, every category, every
  // product image — and then discarding all but this one category.
  const category = await getCategoryBySlug("license")

  return (
    <>
      <main className="pt-20 pb-20 min-h-screen text-white relative">
        {/* Background Effects */}
        <MovingGlow />

        <div className="container mx-auto px-4 py-12 max-w-5xl relative z-10">
          <LicenseView products={category?.products ?? []} />
        </div>
      </main>
    </>
  )
}
