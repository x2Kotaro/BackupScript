"use client"

import type React from "react"
import { MotionConfig } from "motion/react"
import { baseTransition } from "@/lib/motion"

/**
 * App-wide Framer Motion defaults.
 *
 * `reducedMotion="user"` follows the OS setting: transform and layout
 * animations are skipped while opacity still cross-fades, which is what the old
 * `@media (prefers-reduced-motion: reduce)` block in globals.css used to do by
 * hand.
 */
export function MotionProvider({ children }: { children: React.ReactNode }) {
    return (
        <MotionConfig reducedMotion="user" transition={baseTransition}>
            {children}
        </MotionConfig>
    )
}

export default MotionProvider
