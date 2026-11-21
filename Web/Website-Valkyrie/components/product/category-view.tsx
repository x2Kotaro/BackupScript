"use client"

import Link from "next/link"
import { motion } from "motion/react"
import { Clock, PackageOpen, Package } from "lucide-react"
import { Reveal, Stagger } from "@/components/motion"
import { POP_ENTER_DELAY, popStep, popVariants } from "@/lib/motion"
import type { CategoryDetail, CategoryProduct } from "@/lib/shop"
import { BestSellerTag, BrandSplit } from "@/components/product/shop-tag"

function PremiumProductCard({
    product,
    priority,
}: {
    product: CategoryProduct
    priority?: boolean
}) {
    const cheapest = product.options[0]
    const hasPlans = product.options.length > 1
    const discount = cheapest.originalPrice && cheapest.originalPrice > cheapest.price
        ? Math.round(((cheapest.originalPrice - cheapest.price) / cheapest.originalPrice) * 100)
        : 0
    const soldOut = product.totalStock <= 0
    const hot = product.bestSeller && !soldOut

    // Wide card: copy on the left, the product art on the right. Black and
    // the brand blues on hover; the current best sellers get a lit blue frame
    // so they stand out at the top of the list.
    // Hover matches the category list: a 2% scale (200ms ease-in-out; Tailwind
    // v4 scales via the `scale` property, so that is what the transition names).
    return (
        <motion.div variants={popVariants} className="h-full min-w-0">
            <Link
                href={`/product/${product.id}`}
                className={`group relative flex w-full no-underline h-[150px] sm:h-[168px] overflow-hidden rounded-2xl
                    border
                    transition-[scale,border-color,box-shadow] duration-200 ease-in-out
                    focus:outline-none focus-visible:ring-2 focus-visible:ring-white/40
                    cursor-pointer hover:scale-[1.02] hover:shadow-2xl
                    ${hot
                        ? "border-[#23afdc]/45 bg-[linear-gradient(110deg,rgba(35,175,220,0.16)_0%,rgba(65,95,170,0.10)_35%,rgba(10,13,20,0.92)_65%)] hover:border-[#6ec8d2]/70 hover:shadow-black"
                        : "border-white/[0.06] bg-[#0b0e16]/90 hover:border-[#23afdc]/45 hover:shadow-black"}`}
            >
                {/* Copy */}
                <div className="relative z-10 flex min-w-0 flex-1 flex-col justify-center pl-5 sm:pl-7 pr-2">
                    <h3 className="text-lg sm:text-2xl font-bold leading-tight tracking-tight text-white line-clamp-1">
                        {product.name}
                    </h3>
                    <div className="mt-2 flex min-w-0 items-center gap-2">
                        {hot && <BestSellerTag />}
                        <span className="inline-flex min-w-0 items-center gap-1.5 text-sm sm:text-base font-semibold text-zinc-100">
                            <Clock className={`h-4 w-4 shrink-0 ${hot ? "text-[#6ec8d2]" : "text-zinc-400"}`} />
                            <span className="truncate">{product.options.map((o) => o.duration || "ถาวร").join(" · ")}</span>
                        </span>
                    </div>

                    <div className="mt-3 flex items-baseline gap-2.5">
                        <span className={`text-lg sm:text-xl font-extrabold tracking-tight ${soldOut ? "text-zinc-500" : "text-white"}`}>
                            {hasPlans && <span className="mr-1.5 text-xs font-medium text-zinc-400">เริ่มต้น</span>}
                            ฿{cheapest.price.toLocaleString()}
                        </span>
                        {discount > 0 && !soldOut && (
                            <span className="text-[11px] text-zinc-500">
                                <span className="line-through">฿{cheapest.originalPrice!.toLocaleString()}</span>
                                <span className="ml-1.5 text-zinc-300">-{discount}%</span>
                            </span>
                        )}
                    </div>
                    <span className={`mt-1 inline-flex items-center gap-1.5 text-xs font-medium ${soldOut ? "text-zinc-500" : "text-zinc-400"}`}>
                        <span className={`h-1.5 w-1.5 rounded-full ${soldOut ? "bg-zinc-600" : "bg-[#23afdc]"}`} />
                        {soldOut ? "สินค้าหมด" : `คงเหลือ ${product.totalStock.toLocaleString()} ชิ้น`}
                    </span>
                </div>

                {/* Art */}
                <div className="relative flex w-[38%] sm:w-[36%] shrink-0 items-center justify-center pr-4 sm:pr-6">
                    {product.image ? (
                        <img
                                src={product.image}
                                alt={product.name}
                                loading={priority ? "eager" : "lazy"}
                                className={`relative h-[104px] w-[104px] sm:h-[120px] sm:w-[120px] rounded-xl object-cover select-none
                                    ring-1 ring-white/10 shadow-xl shadow-black/60
                                    ${soldOut ? "grayscale opacity-40" : ""}`}
                            />
                    ) : (
                        <Package className="w-10 h-10 text-zinc-700" />
                    )}
                </div>

            </Link>
        </motion.div>
    )
}

export function CategoryView({ category }: { category: CategoryDetail }) {
    return (
        <>
            <Reveal className="mb-8 max-w-5xl mx-auto" immediate>
                <div className="text-left space-y-2">
                    <h1 className="text-2xl sm:text-4xl font-bold tracking-tight text-white">
                        <BrandSplit text={category.name} />
                    </h1>
                    <p className="text-zinc-400 text-sm sm:text-base leading-relaxed font-normal">
                        {category.description || "เลือกแพ็กเกจที่คุณต้องการ รับคีย์ทันทีหลังชำระเงิน"}
                    </p>
                </div>
            </Reveal>

            {category.products.length > 0 ? (
                <Stagger
                    step={popStep(category.products.length)}
                    delay={POP_ENTER_DELAY}
                    immediate
                    className="grid grid-cols-1 md:grid-cols-2 gap-4 sm:gap-5 w-full max-w-5xl mx-auto"
                >
                    {category.products.map((product, i) => (
                        <PremiumProductCard
                            key={product.id}
                            product={product}
                            priority={i < 4}
                        />
                    ))}
                </Stagger>
            ) : (
                <div className="text-center py-20 bg-white/[0.02] border border-white/[0.06] rounded-3xl max-w-md mx-auto p-8">
                    <div className="w-14 h-14 rounded-2xl bg-white/[0.04] border border-white/[0.08] flex items-center justify-center mx-auto mb-4">
                        <PackageOpen className="w-6 h-6 text-zinc-500" />
                    </div>
                    <h3 className="text-lg font-bold text-white mb-1.5">ยังไม่มีสินค้าในหมวดหมู่นี้</h3>
                    <p className="text-sm text-zinc-400 mb-6">สินค้ากำลังเตรียมลงระบบ โปรดกลับมาตรวจสอบอีกครั้ง</p>
                    <Link
                        href="/product"
                        className="btn-brand inline-flex items-center gap-2 px-4 py-2.5 rounded-xl font-semibold text-xs shadow-md"
                    >
                        ดูหมวดหมู่อื่นๆ
                    </Link>
                </div>
            )}
        </>
    )
}

export default CategoryView

