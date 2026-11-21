import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";

/**
 * Recent purchases ticker on the landing page.
 *
 * This route is polled by every visitor, so its payload is multiplied by
 * traffic — it is the single largest contributor to origin transfer. Two rules
 * keep it cheap:
 *
 *  1. Return only the fields <RecentPurchasesDomino> renders. `purchasedReview`,
 *     `purchasedRating` and especially `purchasedReviewImages` (LongText holding
 *     base64 image data) are not rendered here, so they must never be selected.
 *  2. Look up only the products actually referenced by the returned rows.
 *     `product.findMany()` with no filter drags every product's base64
 *     `image` LongText into a response that needs at most 15 of them.
 *
 * The response is cached at the edge; the ticker is decorative and a minute of
 * staleness is invisible, while an uncached response costs one origin hit per
 * visitor per poll.
 */

const PRODUCT_NAME_PREFIX = "ซื้อสินค้า: ";

export async function GET() {
  try {
    const recentPurchases = await prisma.transaction.findMany({
      where: {
        type: "purchase",
        status: "success",
      },
      select: {
        id: true,
        detail: true,
        amount: true,
        createdAt: true,
        user: { select: { name: true } },
      },
      orderBy: [{ purchasedReview: "desc" }, { createdAt: "desc" }],
      take: 15,
    });

    const productNames = Array.from(
      new Set(
        recentPurchases.map((purchase) =>
          (purchase.detail || "").replace(PRODUCT_NAME_PREFIX, ""),
        ),
      ),
    );

    const products = productNames.length
      ? await prisma.product.findMany({
          where: { name: { in: productNames } },
          select: { name: true, image: true },
        })
      : [];

    const imageByName = new Map(products.map((p) => [p.name, p.image]));

    const formattedPurchases = recentPurchases.map((purchase) => {
      const name = purchase.user?.name || "Anonymous";
      const maskedName = name.length >= 2 ? name.slice(0, 2) + "***" : name + "***";
      const productName = (purchase.detail || "").replace(PRODUCT_NAME_PREFIX, "");

      return {
        id: purchase.id,
        customer: maskedName,
        product: productName,
        productImage: imageByName.get(productName) || null,
        amount: purchase.amount,
        createdAt: purchase.createdAt,
      };
    });

    return NextResponse.json(formattedPurchases, {
      headers: { "Cache-Control": "public, s-maxage=60, stale-while-revalidate=300" },
    });
  } catch (error) {
    console.error("Error fetching recent purchases:", error);
    return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
  }
}
