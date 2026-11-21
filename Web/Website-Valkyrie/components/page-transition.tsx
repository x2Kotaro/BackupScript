"use client"

import type React from "react"
import { usePathname } from "next/navigation"
import { motion } from "motion/react"
import { pageVariants } from "@/lib/motion"

/**
 * Route transition: the wrapper is keyed on the pathname, so the incoming page
 * replays its enter animation.
 *
 * There is deliberately no `AnimatePresence`/exit here. In the App Router the
 * new route already waits on its own server render; adding a blocking exit fade
 * (`mode="wait"`) stacked another ~200ms of dead time on top of that, which read
 * as the page being slow rather than as polish.
 *
 * It animates opacity only, also on purpose: a transform or filter would turn
 * the wrapper into a containing block and break every `position: fixed` child —
 * the navbar included.
 */
export function PageTransition({ children }: { children: React.ReactNode }) {
    const pathname = usePathname()

    return (
        <motion.div
            key={pathname}
            initial="hidden"
            animate="show"
            variants={pageVariants}
        >
            {children}
        </motion.div>
    )
}

export default PageTransition
