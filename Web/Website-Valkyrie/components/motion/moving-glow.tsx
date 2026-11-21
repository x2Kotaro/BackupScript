"use client"

import { motion } from "motion/react"

/**
 * The slow radial drift behind the storefront pages. Used to be the
 * `slow-drift` CSS keyframe on `.moving-glow`; the class now only carries the
 * gradient and blur while Motion owns the movement.
 */
export function MovingGlow() {
    return (
        <motion.div
            className="moving-glow"
            aria-hidden
            animate={{
                x: ["-5%", "5%", "-5%"],
                y: ["-5%", "5%", "5%"],
                scale: [1, 1.1, 1],
            }}
            transition={{
                duration: 20,
                ease: "easeInOut",
                repeat: Infinity,
                repeatType: "mirror",
            }}
        />
    )
}

export default MovingGlow
