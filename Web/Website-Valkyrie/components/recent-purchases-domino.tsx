"use client"

import React, { useState, useEffect } from "react"
import Image from "next/image"
import { motion } from "motion/react"
import { ShoppingBag } from "lucide-react"
import { POP_STEP, popVariants, staggerContainer } from "@/lib/motion"

interface PurchaseItem {
    id: string
    customer: string
    product: string
    productImage?: string | null
    amount: number
    createdAt: string
}

interface RecentPurchasesDominoProps {
    items: PurchaseItem[]
    displayCount?: number
}

export function RecentPurchasesDomino({
    items,
    displayCount = 4,
}: RecentPurchasesDominoProps) {
    const [displayItems, setDisplayItems] = useState<PurchaseItem[]>([])

    useEffect(() => {
        if (!items || items.length === 0) return

        // Shuffle / pick random 4 items from recent purchases
        const shuffled = [...items].sort(() => 0.5 - Math.random())
        setDisplayItems(shuffled.slice(0, displayCount))
    }, [items, displayCount])

    if (!items || items.length === 0 || displayItems.length === 0) return null

    const timeAgo = (date: string) => {
        const now = new Date()
        const then = new Date(date)
        const diff = now.getTime() - then.getTime()
        const minutes = Math.floor(diff / 60000)
        const hours = Math.floor(minutes / 60)

        if (hours > 0) return `${hours} ชม. ที่แล้ว`
        if (minutes > 0) return `${minutes} นาทีที่แล้ว`
        return "เมื่อสักครู่"
    }

    return (
        <div className="w-full max-w-5xl mx-auto px-4">
            <motion.div
                variants={staggerContainer(POP_STEP, 0.15)}
                initial="hidden"
                whileInView="show"
                viewport={{ once: true, amount: 0.2 }}
                className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4"
            >
                {displayItems.map((item, idx) => (
                    <motion.div
                        key={`${item.id}-${idx}`}
                        variants={popVariants}
                        className="group relative bg-[#090a0d] border border-white/10 rounded-2xl p-5 shadow-2xl cursor-default overflow-hidden"
                    >
                        {/* Accent line on top */}
                        <div className="absolute top-0 left-0 right-0 h-[2px] bg-gradient-to-r from-transparent via-white/30 to-transparent" />

                        <div className="flex items-start gap-4">
                            <div className="relative w-12 h-12 rounded-xl overflow-hidden flex-shrink-0 bg-white/5 border border-white/10 flex items-center justify-center shadow-inner">
                                {item.productImage ? (
                                    <Image
                                        src={item.productImage}
                                        alt={item.product}
                                        fill
                                        className="object-cover"
                                    />
                                ) : (
                                    <ShoppingBag className="w-5 h-5 text-white/50" />
                                )}
                            </div>

                            <div className="flex-1 min-w-0">
                                <div className="flex items-center justify-between gap-2 mb-1">
                                    <span className="text-sm font-medium text-white truncate">
                                        {item.customer}
                                    </span>
                                    <span className="text-xs font-medium text-emerald-400 bg-emerald-950/40 px-2 py-0.5 rounded-full border border-emerald-500/20">
                                        ฿{item.amount.toLocaleString()}
                                    </span>
                                </div>
                                <p className="text-xs font-medium text-white/60 truncate mb-2">
                                    {item.product}
                                </p>

                                <div className="flex items-center gap-1.5">
                                    <span className="relative flex h-2 w-2">
                                        <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75"></span>
                                        <span className="relative inline-flex rounded-full h-2 w-2 bg-emerald-500"></span>
                                    </span>
                                    <span className="text-[10px] text-white/40 font-medium">
                                        {timeAgo(item.createdAt)}
                                    </span>
                                </div>
                            </div>
                        </div>
                    </motion.div>
                ))}
            </motion.div>
        </div>
    )
}

export default RecentPurchasesDomino
