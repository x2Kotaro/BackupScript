import Link from "next/link"
import { permanentRedirect } from "next/navigation"
import { ArrowLeft, Package } from "lucide-react"
import { MovingGlow } from "@/components/motion/moving-glow"
import { ProductDetailView } from "@/components/product/product-detail-view"
import { getProductDetail } from "@/lib/shop"
import type { Metadata } from "next"

// Data caching lives in `getProductDetail` (60s). See app/product/page.tsx.
export const dynamic = "force-dynamic"

/** The URL segment as text; a malformed %-escape is just a key that matches nothing. */
function decodeKey(segment: string) {
    try {
        return decodeURIComponent(segment)
    } catch {
        return segment
    }
}

export async function generateMetadata(
    { params }: { params: Promise<{ slug: string }> }
): Promise<Metadata> {
    const { slug } = await params
    const product = await getProductDetail(decodeKey(slug))
    if (!product) return { title: "ไม่พบสินค้า - VALKYRIE HUB" }
    return {
        title: `${product.name} - VALKYRIE HUB`,
        description: product.description || "สินค้าจาก VALKYRIE HUB",
    }
}

/**
 * Server component: product, related items and reviews are read in two database
 * round trips and rendered into the first response. The old client version
 * fetched `/api/shop/[slug]` and `/api/shop/[slug]/reviews` after hydration and
 * showed a spinner for the whole trip.
 */
export default async function ProductDetailPage(
    { params }: { params: Promise<{ slug: string }> }
) {
    const { slug } = await params
    const key = decodeKey(slug)
    const product = await getProductDetail(key)

    // Product URLs are /product/<id>. An old /product/<slug> link still lands,
    // then moves to the id URL.
    if (product && product.id !== key) permanentRedirect(`/product/${product.id}`)

    if (!product) {
        return (
            <>
                <main className="pt-20 pb-20 min-h-screen text-white">
                    <MovingGlow />
                    <div className="flex flex-col items-center justify-center py-32 relative z-10">
                        <Package className="w-20 h-20 text-white/10 mb-6" />
                        <h1 className="text-2xl font-semibold text-white/60 mb-2">ไม่พบสินค้า</h1>
                        <p className="text-white/30 text-sm mb-8">สินค้าที่คุณค้นหาอาจถูกลบหรือไม่พร้อมจำหน่าย</p>
                        <Link
                            href="/product"
                            className="btn-bubble inline-flex items-center gap-2 px-6 py-3 text-sm no-underline"
                        >
                            <ArrowLeft className="w-4 h-4" />
                            กลับไปหน้าร้านค้า
                        </Link>
                    </div>
                </main>
            </>
        )
    }

    return (
        <>
            <main className="pt-20 pb-20 min-h-screen text-white">
                <MovingGlow />
                <ProductDetailView product={product} />
            </main>
        </>
    )
}
