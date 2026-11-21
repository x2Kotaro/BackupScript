import type React from "react"
import { Flame } from "lucide-react"

/**
 * The shop's own tag, black/white only.
 *
 *   glass  -- frosted chip: a faint top-lit gradient, hairline inner border and
 *             a highlight along the top edge. For plain facts (duration, ...).
 *   solid  -- a lit white-to-silver chip for emphasis.
 *
 * The gradients and inset highlights are inline styles on purpose: they are
 * what makes it read as a crafted tag rather than a flat utility pill.
 */
const STYLES = {
    glass: {
        background: "linear-gradient(180deg, rgba(255,255,255,0.09) 0%, rgba(255,255,255,0.025) 100%)",
        boxShadow:
            "inset 0 0 0 1px rgba(255,255,255,0.08), inset 0 1px 0 rgba(255,255,255,0.14), 0 6px 14px -8px rgba(0,0,0,0.9)",
    },
    solid: {
        background: "linear-gradient(180deg, #ffffff 0%, #d4d4d8 100%)",
        boxShadow:
            "inset 0 -1px 0 rgba(0,0,0,0.18), inset 0 1px 0 rgba(255,255,255,0.9), 0 6px 16px -8px rgba(255,255,255,0.35)",
    },
} as const

export function ShopTag({
    children,
    variant = "glass",
    icon,
    size = "md",
}: {
    children: React.ReactNode
    variant?: keyof typeof STYLES
    icon?: React.ReactNode
    size?: "sm" | "md"
}) {
    return (
        <span
            style={STYLES[variant]}
            className={`inline-flex shrink-0 items-center gap-1.5 rounded-[7px] font-semibold leading-none tracking-wide ${
                size === "sm" ? "px-1.5 py-[3px] text-[10px]" : "px-2.5 py-[5px] text-[11px]"
            } ${variant === "solid" ? "text-black" : "text-zinc-200"}`}
        >
            {icon}
            {children}
        </span>
    )
}

/** A white status dot with a slow ripple, for "in stock". */
export function LiveDot({ off = false }: { off?: boolean }) {
    if (off) return <span className="h-1.5 w-1.5 rounded-full bg-zinc-600" />
    return (
        <span className="relative flex h-1.5 w-1.5">
            <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-[#23afdc] opacity-60 [animation-duration:1.8s]" />
            <span className="relative inline-flex h-1.5 w-1.5 rounded-full bg-[#23afdc]" />
        </span>
    )
}

/** "ขายดี" -- the lit brand tag for the current best sellers (lib/shop.ts
 *  ranks them from the last two weeks of sales). */
export function BestSellerTag() {
    return (
        <span
            style={{
                background: "linear-gradient(135deg, #6ec8d2 0%, #23afdc 50%, #415faa 100%)",
                boxShadow: "inset 0 1px 0 rgba(255,255,255,0.3)",
            }}
            className="inline-flex shrink-0 items-center gap-1 rounded-[7px] px-2 py-[4px] text-[11px] font-bold leading-none text-white"
        >
            <Flame className="h-3 w-3" strokeWidth={2.5} />
            ขายดี
        </span>
    )
}

/**
 * A title split in two colours, the site's heading style: everything up to the
 * last word stays white, the last word takes the brand gradient
 * ("Valkyrie <Script>"). A one-word title is left white.
 */
export function BrandSplit({ text }: { text: string }) {
    const i = text.trim().lastIndexOf(" ")
    if (i <= 0) return <>{text}</>
    return (
        <>
            {text.slice(0, i + 1)}
            <span className="text-brand">{text.slice(i + 1)}</span>
        </>
    )
}
