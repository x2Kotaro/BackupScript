import Link from "next/link"
import { ArrowLeft, PackageOpen } from "lucide-react"
import { MovingGlow } from "@/components/motion/moving-glow"
import { CategoryView } from "@/components/product/category-view"
import { getCategoryBySlug } from "@/lib/shop"
import type { Metadata } from "next"

// Data caching lives in `getCategoryBySlug` (60s). See app/product/page.tsx.
export const dynamic = "force-dynamic"

export async function generateMetadata(
    { params }: { params: Promise<{ slug: string }> }
): Promise<Metadata> {
    const { slug } = await params
    const category = await getCategoryBySlug(slug)
    if (!category) return { title: "ไม่พบหมวดหมู่ - VALKYRIE HUB" }
    return {
        title: `${category.name} - VALKYRIE HUB`,
        description: category.description || "เลือกสินค้าที่คุณต้องการจากหมวดหมู่นี้",
    }
}

/**
 * Server component: the category is read straight from the database and ships
 * inside the first HTML response. The previous version was a client component
 * that mounted, hydrated, then fetched `/api/shop/category/[slug]` — three
 * serial round trips before a single card could paint.
 */
export default async function CategoryPage({ params }: { params: Promise<{ slug: string }> }) {
    const { slug } = await params
    const category = await getCategoryBySlug(slug)

    if (!category) {
        return (
            <>
                <main className="pt-20 pb-20 min-h-screen text-white relative">
                    <MovingGlow />
                    <div className="text-center py-40 px-4">
                        <div className="w-14 h-14 rounded-2xl bg-white/[0.04] border border-white/[0.08] flex items-center justify-center mx-auto mb-5">
                            <PackageOpen className="w-6 h-6 text-white/30" />
                        </div>
                        <h1 className="text-2xl font-semibold mb-2">ไม่พบหมวดหมู่สินค้า</h1>
                        <p className="text-sm text-white/40 mb-6">หมวดหมู่นี้อาจถูกลบหรือย้ายไปแล้ว</p>
                        <Link
                            href="/product"
                            className="btn-bubble inline-flex items-center gap-2 px-5 py-2.5 text-sm no-underline"
                        >
                            <ArrowLeft className="w-4 h-4" />
                            กลับไปที่ร้านค้า
                        </Link>
                    </div>
                </main>
            </>
        )
    }

    return (
        <>
            <main className="pt-20 pb-20 min-h-screen text-white relative">
                <MovingGlow />

                <div className="container mx-auto px-4 py-12 max-w-7xl relative z-10">
                    <CategoryView category={category} />
                </div>
            </main>
        </>
    )
}
