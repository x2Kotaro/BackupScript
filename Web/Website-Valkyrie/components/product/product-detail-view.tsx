"use client"

import { useState } from "react"
import { Check, Clock, Package, Star, Zap } from "lucide-react"
import Link from "next/link"
import { motion } from "motion/react"
import { PurchaseDialog } from "@/components/product/purchase-dialog"
import { Reveal, Stagger, StaggerItem } from "@/components/motion"
import { popStep, popVariants } from "@/lib/motion"
import type { ProductDetail } from "@/lib/shop"
import { purchaseTerms } from "@/lib/purchase-terms"
import { BrandSplit, LiveDot, ShopTag } from "@/components/product/shop-tag"

// Shared card hover across the shop: a 2% scale with a blue border and a
// black shadow. Tailwind v4 scales via the `scale`
// property, so that is what the transition names.
const CARD_HOVER =
    "transition-[scale,border-color,box-shadow] duration-200 ease-in-out hover:scale-[1.02] hover:border-[#23afdc]/45 hover:shadow-2xl hover:shadow-black"

/**
 * Product page: the art on the left, name / price / buy on the right, the
 * details under the price, then related products. Buying opens the purchase
 * dialog in place.
 */
export function ProductDetailView({ product }: { product: ProductDetail }) {
    const [purchaseOpen, setPurchaseOpen] = useState(false)
    const reviews = product.reviews

    const [selectedId, setSelectedId] = useState(
        () => (product.options.find((o) => o.stock > 0) ?? product.options[0]).id,
    )
    const selected = product.options.find((o) => o.id === selectedId) ?? product.options[0]

    const discount = selected.originalPrice && selected.originalPrice > selected.price
        ? Math.round(((selected.originalPrice - selected.price) / selected.originalPrice) * 100)
        : null
    const soldOut = selected.stock <= 0
    const hasDetails = !!product.description || product.features.length > 0
    const terms = purchaseTerms(product.terms)

    return (
        <>
            <div className="container mx-auto px-4 sm:px-6 py-8 max-w-5xl relative z-10 font-sans">
                <nav className="mb-6 flex flex-wrap items-center gap-1.5 text-xs text-zinc-500">
                    <Link href="/" className="no-underline hover:text-white transition-colors">หน้าแรก</Link>
                    <span className="text-zinc-700">/</span>
                    <Link href={`/product/category/${product.category.slug}`} className="no-underline hover:text-white transition-colors">
                        {product.category.name}
                    </Link>
                    <span className="text-zinc-700">/</span>
                    <span className="truncate max-w-[220px] sm:max-w-none text-zinc-300">{product.name}</span>
                </nav>

                <div className="grid grid-cols-1 lg:grid-cols-2 gap-6 lg:gap-8 items-start">
                    {/* Art */}
                    <Reveal immediate className="relative aspect-square w-full overflow-hidden rounded-2xl border border-white/[0.06] bg-[#0b0e16]/90">
                        {product.image ? (
                            <img
                                src={product.image}
                                alt={product.name}
                                className={`h-full w-full object-cover select-none ${product.totalStock <= 0 ? "grayscale opacity-50" : ""}`}
                            />
                        ) : (
                            <div className="flex h-full w-full items-center justify-center">
                                <Package className="w-12 h-12 text-zinc-700" />
                            </div>
                        )}
                    </Reveal>

                    {/* Info */}
                    <Stagger className="space-y-5" immediate>
                        <StaggerItem className="space-y-3">
                            <h1 className="text-2xl sm:text-4xl font-bold leading-tight tracking-tight text-white">
                                <BrandSplit text={product.name} />
                            </h1>
                            <div className="flex flex-wrap items-center gap-2">
                                <ShopTag icon={<LiveDot off={soldOut} />}>
                                    {soldOut ? "สินค้าหมด" : `มีของ ${selected.stock.toLocaleString()} ชิ้น`}
                                </ShopTag>
                                <ShopTag icon={<Zap className="h-3 w-3 text-zinc-400" />}>ส่งคีย์ทันที</ShopTag>
                                <ShopTag icon={<Clock className="h-3 w-3 text-zinc-400" />}>
                                    {selected.duration || "ถาวร"}
                                </ShopTag>
                            </div>
                        </StaggerItem>

                        {/* Price + buy */}
                        <StaggerItem className="rounded-2xl border border-white/[0.06] bg-[#0b0e16]/90 p-5 space-y-4">
                            {product.options.length > 1 && (
                                <div className="space-y-2">
                                    <h2 className="text-sm font-medium text-zinc-400">เลือกระยะเวลา</h2>
                                    <div className="grid grid-cols-2 sm:grid-cols-3 gap-2">
                                        {product.options.map((option) => {
                                            const active = option.id === selected.id
                                            const out = option.stock <= 0
                                            return (
                                                <button
                                                    key={option.id}
                                                    type="button"
                                                    onClick={() => setSelectedId(option.id)}
                                                    aria-pressed={active}
                                                    className={`rounded-xl border px-3 py-2.5 text-left transition-colors duration-150 cursor-pointer ${
                                                        active
                                                            ? "border-[#23afdc] bg-[#23afdc]/10"
                                                            : "border-white/10 hover:border-white/30"
                                                    } ${out ? "opacity-50" : ""}`}
                                                >
                                                    <span className="block text-sm font-semibold text-white">{option.duration || "ถาวร"}</span>
                                                    <span className="block text-xs text-zinc-400">
                                                        {out ? "สินค้าหมด" : `฿${option.price.toLocaleString("th-TH")}`}
                                                    </span>
                                                </button>
                                            )
                                        })}
                                    </div>
                                </div>
                            )}

                            <div className="flex items-baseline gap-2.5">
                                <span className="text-brand text-3xl font-extrabold tracking-tight">
                                    ฿{selected.price.toLocaleString("th-TH")}
                                </span>
                                {discount && (
                                    <span className="text-sm text-zinc-500">
                                        <span className="line-through">฿{selected.originalPrice!.toLocaleString("th-TH")}</span>
                                        <span className="ml-2 text-zinc-300">-{discount}%</span>
                                    </span>
                                )}
                            </div>

                            <button
                                onClick={() => setPurchaseOpen(true)}
                                disabled={soldOut}
                                className={`flex w-full items-center justify-between rounded-lg py-2.5 pl-5 pr-2 text-sm font-semibold transition-colors duration-200 ${
                                    soldOut
                                        ? "cursor-not-allowed bg-white/5 text-zinc-500"
                                        : "btn-buy cursor-pointer"
                                }`}
                            >
                                <span>{soldOut ? "สินค้าหมดชั่วคราว" : "สั่งซื้อ"}</span>
                                <span className={`rounded-md px-3 py-1 text-xs font-bold ${soldOut ? "bg-white/5" : "bg-black/10"}`}>
                                    ฿{selected.price.toLocaleString("th-TH")}
                                </span>
                            </button>
                        </StaggerItem>

                        {/* Details */}
                        <StaggerItem className="space-y-2.5">
                            <h2 className="text-sm font-medium text-zinc-400">รายละเอียดสินค้า</h2>
                            <div className="rounded-2xl border border-white/[0.06] bg-[#0b0e16]/90 p-5 space-y-4 text-sm leading-relaxed text-zinc-300">
                                {product.description && (
                                    <p className="whitespace-pre-line">{product.description}</p>
                                )}
                                {product.features.length > 0 && (
                                    <ul className="space-y-2">
                                        {product.features.map((feature, i) => (
                                            <li key={i} className="flex items-start gap-2.5">
                                                <Check className="mt-1 h-3.5 w-3.5 shrink-0 text-zinc-400" />
                                                <span>{feature}</span>
                                            </li>
                                        ))}
                                    </ul>
                                )}
                                {!hasDetails && (
                                    <p>จัดส่งคีย์ทันทีหลังชำระเงิน พร้อมคำแนะนำการใช้งาน</p>
                                )}

                                <div className="space-y-2 border-t border-white/[0.06] pt-4">
                                    <h3 className="text-xs font-semibold text-white">เงื่อนไขการสั่งซื้อ</h3>
                                    <ul className="space-y-1.5 text-xs text-zinc-400">
                                        {terms.map((line, i) => (
                                            <li key={i} className="flex items-start gap-2">
                                                <span className="mt-[7px] h-1 w-1 shrink-0 rounded-full bg-zinc-500" />
                                                <span>{line}</span>
                                            </li>
                                        ))}
                                    </ul>
                                </div>
                            </div>
                        </StaggerItem>
                    </Stagger>
                </div>

                {/* Reviews */}
                {reviews.length > 0 && (
                    <div className="mt-16">
                        <Reveal className="mb-5">
                            <h2 className="text-xl font-bold text-white">
                                รีวิวจากผู้ใช้งาน
                                <span className="ml-2 text-sm font-medium text-zinc-500">{reviews.length} รีวิว</span>
                            </h2>
                        </Reveal>

                        <Stagger step={popStep(reviews.length)} className="grid grid-cols-1 md:grid-cols-2 gap-4">
                            {reviews.map((rev, i) => (
                                <motion.div key={i} variants={popVariants} className="h-full">
                                    <div className="h-full space-y-3 rounded-2xl border border-white/[0.06] bg-[#0b0e16]/90 p-5">
                                        <div className="flex items-center justify-between gap-4">
                                            <div className="flex items-center gap-3">
                                                <div className="flex h-9 w-9 items-center justify-center rounded-full border border-white/10 bg-white/10 text-xs font-bold text-white">
                                                    {rev.customer.charAt(0)}
                                                </div>
                                                <div>
                                                    <div className="text-xs font-semibold text-white">{rev.customer}</div>
                                                    <div className="mt-0.5 flex gap-0.5">
                                                        {Array.from({ length: 5 }).map((_, si) => (
                                                            <Star
                                                                key={si}
                                                                className={`w-3 h-3 ${si < rev.rating ? "text-white fill-white" : "text-zinc-700"}`}
                                                            />
                                                        ))}
                                                    </div>
                                                </div>
                                            </div>
                                            <span className="text-[11px] text-zinc-500">
                                                {new Date(rev.date).toLocaleDateString("th-TH", { day: "numeric", month: "short" })}
                                            </span>
                                        </div>
                                        <p className="text-xs leading-relaxed text-zinc-300">{rev.comment}</p>
                                    </div>
                                </motion.div>
                            ))}
                        </Stagger>
                    </div>
                )}

                {/* Related */}
                {product.relatedProducts.length > 0 && (
                    <div className="mt-16">
                        <Reveal className="mb-5">
                            <h2 className="text-xl font-bold text-white">สินค้าที่คุณอาจสนใจ</h2>
                        </Reveal>
                        <Stagger step={popStep(product.relatedProducts.length)} className="grid grid-cols-2 lg:grid-cols-4 gap-4">
                            {product.relatedProducts.map((related) => (
                                <motion.div key={related.id} variants={popVariants} className="min-w-0">
                                    <Link
                                        href={`/product/${related.id}`}
                                        className={`block rounded-2xl border border-white/[0.06] bg-[#0b0e16]/90 p-1.5 no-underline ${CARD_HOVER}`}
                                    >
                                        <div className="relative aspect-square overflow-hidden rounded-xl bg-black/50">
                                            {related.image ? (
                                                <img
                                                    src={related.image}
                                                    alt={related.name}
                                                    loading="lazy"
                                                    decoding="async"
                                                    className={`h-full w-full object-cover ${related.stock <= 0 ? "grayscale opacity-50" : ""}`}
                                                />
                                            ) : (
                                                <div className="flex h-full w-full items-center justify-center">
                                                    <Package className="w-8 h-8 text-zinc-700" />
                                                </div>
                                            )}
                                        </div>
                                        <div className="px-2 pb-2 pt-3">
                                            <h3 className="mb-1 line-clamp-1 text-sm font-semibold text-white">{related.name}</h3>
                                            <div className="flex items-baseline gap-2">
                                                <span className="text-sm font-bold text-white">฿{related.price.toLocaleString("th-TH")}</span>
                                                {related.originalPrice && related.originalPrice > related.price && (
                                                    <span className="text-xs text-zinc-500 line-through">฿{related.originalPrice.toLocaleString("th-TH")}</span>
                                                )}
                                            </div>
                                        </div>
                                    </Link>
                                </motion.div>
                            ))}
                        </Stagger>
                    </div>
                )}
            </div>

            <PurchaseDialog
                product={{
                    id: selected.id,
                    name: selected.name,
                    image: product.image,
                    price: selected.price,
                    originalPrice: selected.originalPrice,
                    duration: selected.duration,
                    stock: selected.stock,
                    features: product.features,
                    terms: product.terms,
                }}
                open={purchaseOpen}
                onOpenChange={setPurchaseOpen}
            />
        </>
    )
}

export default ProductDetailView
