"use client"

import { useState } from "react"
import Image from "next/image"
import { Clock, ShoppingCart, Package, Flame, Star } from "lucide-react"
import { motion } from "motion/react"
import { PurchaseDialog } from "@/components/product/purchase-dialog"
import { Stagger, StaggerItem } from "@/components/motion"
import { POP_ENTER_DELAY, popHoverVariants, popStep, popVariants } from "@/lib/motion"
import type { CategoryProduct } from "@/lib/shop"

function PremiumProductCard({
  product,
  onBuy,
  priority,
}: {
  product: CategoryProduct
  onBuy: (product: CategoryProduct) => void
  priority?: boolean
}) {
  const cheapest = product.options[0]
  const discount = cheapest.originalPrice && cheapest.originalPrice > cheapest.price
    ? Math.round(((cheapest.originalPrice - cheapest.price) / cheapest.originalPrice) * 100)
    : 0
  const soldOut = product.totalStock <= 0
  const lowStock = !soldOut && product.totalStock <= 5

  return (
    <motion.div variants={popVariants} className="h-full">
    <motion.div
      variants={popHoverVariants}
      whileHover="hover"
      whileTap="tap"
      className="group relative flex flex-col h-full rounded-2xl overflow-hidden
        bg-[#090a0d]/90
        border border-white/10
        p-2.5 sm:p-3
        transition-colors duration-150
        hover:border-white/30
        hover:shadow-xl hover:shadow-black"
    >
      {/* Inner Separate Image Card Container */}
      <div className="relative aspect-[4/3] w-full rounded-xl overflow-hidden bg-black/60 border border-white/10 shadow-inner mb-3 flex items-center justify-center">
        {product.image ? (
          <motion.img
            src={product.image}
            alt={product.name}
            className={`w-full h-full object-cover rounded-xl select-none ${soldOut ? "grayscale opacity-40" : ""}`}
            style={{ borderRadius: "10px" }}
          />
        ) : (
          <Package className="w-8 h-8 text-zinc-700" />
        )}

        {/* Diagonal Corner Ribbon (Supermarket / Sale Sash Style) */}
        {discount > 0 && !soldOut ? (
          <div className="absolute top-0 right-0 w-16 h-16 overflow-hidden pointer-events-none z-10">
            <div className="absolute transform rotate-45 bg-gradient-to-r from-red-600 to-rose-600 text-white font-black text-[9px] py-0.5 right-[-34px] top-[14px] w-[110px] text-center shadow-md border-y border-white/20 tracking-wider">
              -{discount}%
            </div>
          </div>
        ) : null}

        {soldOut && (
          <div className="absolute top-0 right-0 w-16 h-16 overflow-hidden pointer-events-none z-10">
            <div className="absolute transform rotate-45 bg-zinc-800 text-zinc-400 font-bold text-[8px] py-0.5 right-[-34px] top-[14px] w-[110px] text-center shadow-md border-y border-white/10 tracking-widest">
              OUT
            </div>
          </div>
        )}
      </div>

      {/* Product Details Section Card */}
      <div className="flex flex-col flex-1 px-1">
        <h3 className="text-sm font-bold text-white mb-1.5 leading-snug line-clamp-1 group-hover:text-white transition-colors">
          {product.name}
        </h3>

        {/* Price Display */}
        <div className="flex items-baseline gap-1.5 mb-2.5">
          <span className="text-lg sm:text-xl font-extrabold text-white tracking-tight">
            ฿{cheapest.price.toLocaleString()}
          </span>
          {cheapest.originalPrice && cheapest.originalPrice > cheapest.price && (
            <span className="text-[11px] text-zinc-500 line-through font-medium">
              ฿{cheapest.originalPrice.toLocaleString()}
            </span>
          )}
        </div>

        {/* Stock & Duration Meta */}
        <div className="flex items-center justify-between text-[11px] text-zinc-400 mb-3 pt-2 border-t border-white/[0.06]">
          <span className="inline-flex items-center gap-1 font-normal truncate max-w-[55%]">
            <Clock className="w-3 h-3 text-zinc-500 shrink-0" />
            <span className="truncate">{product.options.map((o) => o.duration || "ถาวร").join(" · ")}</span>
          </span>
          <span className={`font-semibold px-1.5 py-0.5 rounded-md text-[10px] shrink-0 ${
            soldOut
              ? "text-zinc-500 bg-white/[0.03]"
              : lowStock
              ? "text-amber-300 bg-amber-500/10 border border-amber-500/20"
              : "text-emerald-400 bg-emerald-500/10 border border-emerald-500/20"
          }`}>
            {soldOut ? "หมด" : `เหลือ ${product.totalStock}`}
          </span>
        </div>

        {/* Action CTA Button */}
        <button
          onClick={() => onBuy(product)}
          disabled={soldOut}
          className={`mt-auto w-full py-2 px-3 rounded-lg font-semibold text-xs flex items-center justify-center gap-1.5 transition-all duration-200 cursor-pointer ${
            soldOut
              ? "bg-white/5 text-zinc-600 border border-white/5 cursor-not-allowed"
              : "bg-white text-black hover:bg-zinc-200 shadow-md shadow-white/5 active:scale-[0.98]"
          }`}
        >
          {soldOut ? (
            <span>สินค้าหมด</span>
          ) : (
            <>
              <ShoppingCart className="w-3.5 h-3.5" />
              <span>สั่งซื้อ</span>
            </>
          )}
        </button>
      </div>
    </motion.div>
    </motion.div>
  )
}

export function LicenseView({ products }: { products: CategoryProduct[] }) {
  const [selectedProduct, setSelectedProduct] = useState<CategoryProduct | null>(null)
  const [modalOpen, setModalOpen] = useState(false)

  const handleBuy = (product: CategoryProduct) => {
    // Several plans: the choice lives on the product page.
    if (product.options.length > 1) {
      window.location.href = `/product/${product.id}`
      return
    }
    setSelectedProduct(product)
    setModalOpen(true)
  }

  return (
    <>
      {/* Page Header */}
      <Stagger className="text-left mb-8 space-y-2.5 max-w-7xl mx-auto" immediate>
        <StaggerItem as="h1" className="text-2xl sm:text-4xl font-bold tracking-tight text-white">
          รายการสินค้าทั้งหมด
        </StaggerItem>
        <StaggerItem as="p" className="text-zinc-400 text-sm sm:text-base leading-relaxed font-normal">
          เลือกแพ็กเกจที่เหมาะสมกับคุณ เพื่อปลดล็อกความสามารถเต็มรูปแบบของ VALKYRIE HUB
        </StaggerItem>
      </Stagger>

      <Stagger
        step={popStep(products.length)}
        delay={POP_ENTER_DELAY}
        className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 gap-3.5 sm:gap-4 w-full"
        immediate
      >
        {products.map((product, i) => (
          <PremiumProductCard
            key={product.id}
            product={product}
            onBuy={handleBuy}
            priority={i < 5}
          />
        ))}
      </Stagger>

      {/* Purchase Detail Modal */}
      <PurchaseDialog product={selectedProduct} open={modalOpen} onOpenChange={setModalOpen} />
    </>
  )
}

export default LicenseView

