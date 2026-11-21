import { unstable_cache } from "next/cache"
import { prisma } from "@/lib/prisma"

/**
 * ══ Storefront data access ══
 *
 * Server-side readers for the shop pages. Pages call these directly instead of
 * fetching their own `/api/shop*` routes: a client-side fetch costs an extra
 * browser round trip *plus* a second hop from the Next server to the database,
 * and the database is remote, so that hop is the expensive part.
 *
 * Every reader uses an explicit `select`. `Product.image` and
 * `ProductCategory.image` are `@db.LongText`, so a bare `include` drags every
 * image blob of every product into memory and down the wire — the shop index
 * only ever renders category covers.
 *
 * Results go through `unstable_cache` rather than a route-level `revalidate`.
 * Both cache for the same 60s, but route-level ISR would also prerender these
 * pages at build time, which makes `next build` fail whenever the database is
 * unreachable from the build machine. This keeps the cache and drops that
 * dependency.
 */

const CACHE_SECONDS = 60

/** Fields the purchase dialog needs, shared by every product-shaped payload. */
const productCardSelect = {
    id: true,
    name: true,
    slug: true,
    description: true,
    image: true,
    price: true,
    originalPrice: true,
    stock: true,
    status: true,
    duration: true,
    features: true,
    terms: true,
} as const

const VISIBLE_PRODUCT = { isVisible: true, status: "active" } as const

/** What the buyer picks between on the product page. See Product.parentId. */
const planSelect = {
    id: true,
    name: true,
    price: true,
    originalPrice: true,
    stock: true,
    duration: true,
} as const

const visiblePlans = {
    where: VISIBLE_PRODUCT,
    select: planSelect,
} as const

export type ProductOption = {
    id: string
    name: string
    price: number
    originalPrice: number | null
    stock: number
    duration: string | null
}

/**
 * Folds a product and its plans into `options`, cheapest first. The product's
 * own `id`, `price` and `stock` stay those of its own plan, so anything buying
 * must go through an option, and anything summing up reads `totalStock`.
 */
function withOptions<T extends ProductOption & { plans: ProductOption[] }>(product: T) {
    const { plans, ...own } = product
    const { id, name, price, originalPrice, stock, duration } = own
    const options: ProductOption[] = [{ id, name, price, originalPrice, stock, duration }, ...plans]
        .sort((a, b) => a.price - b.price)
    return { ...own, options, totalStock: options.reduce((sum, o) => sum + o.stock, 0) }
}

type RawProduct = {
    features: string | null
    [key: string]: unknown
}

/** `features` is stored as a JSON string; every caller wants the array. */
function parseFeatures<T extends RawProduct>(product: T) {
    return {
        ...product,
        features: product.features ? (JSON.parse(product.features) as string[]) : [],
    }
}

export type ShopCategory = {
    id: string
    name: string
    slug: string
    description: string | null
    image: string | null
}

/**
 * Shop index. Categories only — no products.
 *
 * The grid renders a name, a blurb and a cover, so pulling each category's
 * products (and their LongText images) would multiply the payload by the size
 * of the whole catalogue for data that never reaches the screen.
 */
export const getShopCategories = unstable_cache(
    async function getShopCategories(): Promise<ShopCategory[]> {
        return prisma.productCategory.findMany({
            where: { status: "visible" },
            orderBy: { sortOrder: "asc" },
            select: {
                id: true,
                name: true,
                slug: true,
                description: true,
                image: true,
            },
        })
    },
    ["shop-categories"],
    { revalidate: CACHE_SECONDS, tags: ["shop"] },
)

/** One category with its visible products. Returns null for hidden/missing. */
async function readCategoryBySlug(slug: string) {
    const category = await prisma.productCategory.findUnique({
        where: { slug },
        select: {
            id: true,
            name: true,
            slug: true,
            description: true,
            status: true,
            products: {
                where: { ...VISIBLE_PRODUCT, parentId: null },
                orderBy: { sortOrder: "asc" },
                select: { ...productCardSelect, plans: visiblePlans },
            },
        },
    })

    if (!category || category.status !== "visible") return null

    const recent = await recentSalesByProduct(
        category.products.flatMap((p) => [p.id, ...p.plans.map((plan) => plan.id)]),
    )
    const ranked = category.products
        .map((p, i) => {
            const product = withOptions(parseFeatures(p))
            const recentSales = product.options.reduce((sum, o) => sum + (recent.get(o.id) ?? 0), 0)
            return { ...product, recentSales, order: i }
        })
        // In-stock before sold out, then the best sellers of the last two weeks,
        // then the dashboard order.
        .sort((a, b) =>
            Number(a.totalStock <= 0) - Number(b.totalStock <= 0)
            || b.recentSales - a.recentSales
            || a.order - b.order)

    return {
        ...category,
        products: ranked.map(({ order, ...p }, i) => ({
            ...p,
            // Sold-out items sort last, so the top BEST_SELLER_COUNT are in stock.
            bestSeller: i < BEST_SELLER_COUNT && p.totalStock > 0 && p.recentSales >= BEST_SELLER_MIN_SALES,
        })),
    }
}

/** How far back "selling well right now" looks. Sold keys are pruned after 30
 *  days (lib/product-key-retention.ts), so this must stay under that. */
const BEST_SELLER_DAYS = 14
/** How many of the top sellers get the highlighted card. */
const BEST_SELLER_COUNT = 3
/** Sales in the window needed to count as a best seller at all, so one stray
 *  sale in a quiet fortnight does not earn the gold card. */
const BEST_SELLER_MIN_SALES = 5

/** Keys sold per product in the last BEST_SELLER_DAYS (uses the status+soldAt index). */
async function recentSalesByProduct(productIds: string[]): Promise<Map<string, number>> {
    if (productIds.length === 0) return new Map()
    const rows = await prisma.productKey.groupBy({
        by: ["productId"],
        where: {
            status: "sold",
            soldAt: { gte: new Date(Date.now() - BEST_SELLER_DAYS * 86_400_000) },
            productId: { in: productIds },
        },
        _count: { _all: true },
    })
    return new Map(rows.map((r) => [r.productId, r._count._all]))
}

/**
 * Deliberately uncached, unlike every other reader in this file.
 *
 * `products.image` is `@db.LongText`, and a category can hold enough products
 * that their images alone push the payload past 2MB — Next's data cache
 * hard-rejects anything over that, which used to throw an unhandled cache-write
 * rejection on every request for a large category (visible in prod as a
 * repeating "items over 2MB can not be cached" error) without ever actually
 * caching it. Since caching it was never going to work, this just reads
 * straight from the database instead of paying for a cache attempt that always
 * fails.
 */
export const getCategoryBySlug = readCategoryBySlug

/**
 * Product detail: the product, its siblings and its reviews.
 *
 * `key` is the product id -- what the storefront links to (/product/<id>) --
 * or, for links shared before that, its slug; the page redirects a slug to
 * the id URL. A plan's id lands on its parent the same way.
 *
 * Related products and reviews are issued together once the product is known,
 * so the page costs two database round trips instead of three.
 */
async function readProductDetail(key: string) {
    const product = await prisma.product.findFirst({
        where: { OR: [{ id: key }, { slug: key }] },
        select: {
            ...productCardSelect,
            isVisible: true,
            categoryId: true,
            parentId: true,
            category: { select: { id: true, name: true, slug: true } },
            plans: visiblePlans,
        },
    })

    if (product?.parentId) return readProductDetail(product.parentId)

    if (!product || !product.isVisible || product.status !== "active") return null

    const [related, reviews] = await Promise.all([
        prisma.product.findMany({
            where: {
                categoryId: product.categoryId,
                id: { not: product.id },
                parentId: null,
                ...VISIBLE_PRODUCT,
            },
            take: 4,
            orderBy: { sortOrder: "asc" },
            select: {
                ...planSelect,
                slug: true,
                image: true,
                plans: visiblePlans,
            },
        }),
        getProductReviews(product.name),
    ])

    return {
        ...withOptions(parseFeatures(product)),
        relatedProducts: related.map((p) => {
            const { id, name, slug, image, options, totalStock } = withOptions(p)
            return {
                id, name, slug, image,
                price: options[0].price,
                originalPrice: options[0].originalPrice,
                stock: totalStock,
            }
        }),
        reviews,
    }
}

export const getProductDetail = unstable_cache(
    readProductDetail,
    ["shop-product"],
    { revalidate: CACHE_SECONDS, tags: ["shop"] },
)

export type ProductReview = {
    customer: string
    rating: number
    comment: string
    date: string
}

/**
 * Reviews live on Transaction rows, matched by the product name embedded in
 * `detail`. The leading wildcard means MySQL cannot use an index here, so the
 * row cap is doing the real work of keeping this cheap — do not raise it
 * without moving reviews onto their own table with a `productId` column.
 */
export async function getProductReviews(productName: string): Promise<ProductReview[]> {
    const rows = await prisma.$queryRaw<
        { purchasedReview: string; purchasedRating: number; createdAt: Date; userName: string | null }[]
    >`
        SELECT t.purchasedReview, t.purchasedRating, t.createdAt, u.name AS userName
        FROM Transaction t
        JOIN User u ON t.userId = u.id
        WHERE t.status = 'success'
          AND t.purchasedReview IS NOT NULL
          AND t.detail LIKE ${`%ซื้อสินค้า: ${productName}%`}
        ORDER BY t.createdAt DESC
        LIMIT 10
    `

    return rows.map((r) => ({
        customer: r.userName
            ? r.userName.length >= 2
                ? r.userName.slice(0, 2) + "***"
                : r.userName + "***"
            : "Anonymous",
        rating: r.purchasedRating,
        comment: r.purchasedReview,
        date: r.createdAt.toISOString(),
    }))
}

export type CategoryDetail = NonNullable<Awaited<ReturnType<typeof readCategoryBySlug>>>
export type ProductDetail = NonNullable<Awaited<ReturnType<typeof readProductDetail>>>
export type CategoryProduct = CategoryDetail["products"][number]
