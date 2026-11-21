import { ProductHeader } from "@/components/product/product-header";
import { ProductGrid } from "@/components/product/product-grid";
import { MovingGlow } from "@/components/motion/moving-glow";
import { getShopCategories } from "@/lib/shop";
import type { Metadata } from "next";

export const metadata: Metadata = {
  title: "Product - VALKYRIE HUB",
  description: "เลือกซื้อสินค้าจาก VALKYRIE HUB พร้อมโปรโมชั่นสุดพิเศษ",
};

// Rendered per request, but `getShopCategories` is cached for 60s, so most
// visits never touch the (remote) database. Deliberately not route-level ISR:
// that would prerender at build time and make `next build` depend on the
// database being reachable from the build machine.
export const dynamic = "force-dynamic";

export default async function ProductPage() {
  const categories = await getShopCategories();

  return (
    <>
      <main className="pt-20 pb-20 min-h-screen text-white">
        <MovingGlow />
        <div className="container mx-auto px-4 py-12 relative z-10">
          <ProductHeader />
          <ProductGrid categories={categories} />
        </div>
      </main>
    </>
  );
}
