"use client"

import { useRouter } from "next/navigation"
import { PackageOpen } from "lucide-react"
import { motion } from "motion/react"
import { Stagger } from "@/components/motion"
import { POP_ENTER_DELAY, popStep, popVariants } from "@/lib/motion"
import type { ShopCategory } from "@/lib/shop"

/**
 * Categories arrive as a prop from the server component — no client fetch, so
 * the grid is in the first HTML response instead of three round trips later.
 */
export function ProductGrid({ categories }: { categories: ShopCategory[] }) {
  const router = useRouter()

  const handleCardClick = (link: string) => {
    router.push(link)
  }

  if (categories.length === 0) {
    return (
      <div className="max-w-md mx-auto text-center py-20">
        <div className="w-14 h-14 rounded-2xl bg-white/[0.04] border border-white/[0.08] flex items-center justify-center mx-auto mb-5">
          <PackageOpen className="w-6 h-6 text-zinc-500" />
        </div>
        <h3 className="text-lg font-bold text-white mb-1.5">ยังไม่มีหมวดหมู่สินค้า</h3>
        <p className="text-sm text-zinc-400">โปรดกลับมาตรวจสอบอีกครั้งในภายหลัง</p>
      </div>
    )
  }

  return (
    <Stagger
      step={popStep(categories.length)}
      delay={POP_ENTER_DELAY}
      immediate
      className="grid grid-cols-1 md:grid-cols-2 gap-4 sm:gap-5 max-w-5xl mx-auto"
    >
      {categories.map((category) => {
        const link = `/product/category/${category.slug}`

        // Banner tile: the art sits inset in the card frame with its own
        // rounded corners, so it never touches the card edge. Only the card
        // reacts to hover -- a 2% scale, a blue border and a black shadow,
        // in the brand blue, on a 200ms ease-in-out. Tailwind v4 scales through the `scale`
        // property, not `transform`, so that is what the transition must name.
        return (
          <motion.div key={category.id} variants={popVariants} className="min-w-0">
            <div
              role="link"
              tabIndex={0}
              aria-label={category.name}
              onClick={() => handleCardClick(link)}
              onKeyDown={(e) => {
                if (e.key === "Enter" || e.key === " ") {
                  e.preventDefault()
                  handleCardClick(link)
                }
              }}
              className="group relative block w-full rounded-2xl cursor-pointer p-1.5
                bg-[#0b0e16]/90 border border-white/[0.06]
                transition-[scale,border-color,box-shadow] duration-200 ease-in-out
                hover:scale-[1.02] hover:border-[#23afdc]/45 hover:shadow-2xl hover:shadow-black
                focus:outline-none focus-visible:ring-2 focus-visible:ring-white/40"
            >
              <div className="relative aspect-[3/1] w-full overflow-hidden rounded-xl bg-black/50">
                <img
                  src={category.image || "/placeholder.svg"}
                  alt={category.name}
                  className="absolute inset-0 h-full w-full object-cover select-none"
                />
              </div>
            </div>
          </motion.div>
        )
      })}
    </Stagger>
  )
}

