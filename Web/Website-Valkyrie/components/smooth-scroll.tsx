"use client"

import { useEffect } from "react"
import { usePathname } from "next/navigation"

const EASE = 0.11 // fraction of the remaining distance consumed per 60Hz frame
const FRAME_MS = 1000 / 60
const LINE_HEIGHT = 16 // px per line for deltaMode === DOM_DELTA_LINE

/**
 * Wheel inertia in the spirit of Lenis, without the dependency.
 *
 * It only ever calls `window.scrollTo`, so `position: fixed` keeps working —
 * transform-based smooth scrollers are what break sticky navbars. Native
 * scrolling is left alone for touch, reduced motion, the back office, and any
 * wheel event over a nested scroller that can still move.
 */
export function SmoothScroll() {
    const pathname = usePathname()

    useEffect(() => {
        if (typeof window === "undefined") return
        if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return
        // Touch scrolling already has momentum; hijacking it feels worse, not better.
        if (!window.matchMedia("(hover: hover) and (pointer: fine)").matches) return
        // The dashboard is a dense app surface with its own scroll panes.
        if (pathname?.startsWith("/dashboard")) return

        let target = window.scrollY
        let raf = 0
        let animating = false
        let last = 0

        const maxScroll = () =>
            Math.max(0, document.documentElement.scrollHeight - window.innerHeight)

        /** True when a scrollable ancestor of `node` can still move in `dir`. */
        const nestedScrollerHandles = (node: EventTarget | null, dir: number) => {
            let el = node instanceof HTMLElement ? node : null
            while (el && el !== document.body && el !== document.documentElement) {
                const overflowY = getComputedStyle(el).overflowY
                const scrollable =
                    (overflowY === "auto" || overflowY === "scroll") &&
                    el.scrollHeight > el.clientHeight + 1
                if (scrollable) {
                    const atTop = el.scrollTop <= 0
                    const atBottom = el.scrollTop + el.clientHeight >= el.scrollHeight - 1
                    if (!((dir < 0 && atTop) || (dir > 0 && atBottom))) return true
                }
                el = el.parentElement
            }
            return false
        }

        // Time-based so the glide feels the same on 60Hz and 120Hz screens:
        // the per-frame fraction is rescaled by the real frame gap.
        const step = (now: number) => {
            const dt = last ? Math.min(now - last, 64) : FRAME_MS
            last = now
            const current = window.scrollY
            const diff = target - current
            if (Math.abs(diff) < 0.4) {
                window.scrollTo(0, target)
                animating = false
                raf = 0
                last = 0
                return
            }
            const k = 1 - Math.pow(1 - EASE, dt / FRAME_MS)
            window.scrollTo(0, current + diff * k)
            raf = requestAnimationFrame(step)
        }

        const onWheel = (e: WheelEvent) => {
            if (e.ctrlKey || e.metaKey || e.defaultPrevented) return // pinch zoom / browser zoom
            const delta = e.deltaMode === 1 ? e.deltaY * LINE_HEIGHT : e.deltaY
            if (delta === 0) return
            if (nestedScrollerHandles(e.target, delta)) return

            e.preventDefault()
            if (!animating) target = window.scrollY
            target = Math.min(Math.max(target + delta, 0), maxScroll())
            if (!animating) {
                animating = true
                raf = requestAnimationFrame(step)
            }
        }

        // Anchor jumps, keyboard, scrollbar drags: resync so the next wheel tick
        // continues from where the page actually is.
        const onScroll = () => {
            if (!animating) target = window.scrollY
        }

        window.addEventListener("wheel", onWheel, { passive: false })
        window.addEventListener("scroll", onScroll, { passive: true })

        return () => {
            window.removeEventListener("wheel", onWheel)
            window.removeEventListener("scroll", onScroll)
            if (raf) cancelAnimationFrame(raf)
        }
    }, [pathname])

    return null
}

export default SmoothScroll
