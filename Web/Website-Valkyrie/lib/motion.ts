import type { Transition, Variants } from "motion/react"

/**
 * ══ Motion tokens ══
 * Single source of truth for every animation in the app. The curves and
 * durations here are the ones the old CSS keyframes used, so the site keeps its
 * feel now that Framer Motion drives the movement instead of `@keyframes`.
 */

/** Decelerating curve used by every entrance. */
export const EASE_OUT: [number, number, number, number] = [0.22, 1, 0.36, 1]
/** Accelerating curve for exits — things leave faster than they arrive. */
export const EASE_IN: [number, number, number, number] = [0.7, 0, 0.84, 0]
/** Softer overshoot-free curve for hover/press feedback. */
export const EASE_SOFT: [number, number, number, number] = [0.23, 1, 0.32, 1]

export const DURATION = {
    fast: 0.2,
    base: 0.34,
    slow: 0.5,
    reveal: 0.85,
} as const

/** Gap between siblings in a staggered group. Matches the pop cadence below so
    every staggered list on the site deals its items out at the same beat. */
export const STAGGER_STEP = 0.1

/** Shared default — MotionConfig hands this to anything without its own. */
export const baseTransition: Transition = {
    duration: DURATION.base,
    ease: EASE_OUT,
}

export const softSpring: Transition = {
    type: "spring",
    stiffness: 320,
    damping: 32,
    mass: 0.85,
}

/**
 * Route change. Opacity only, deliberately: a transform or filter on the
 * wrapper would make it a containing block and break every `position: fixed`
 * child (the navbar).
 */
export const pageVariants: Variants = {
    hidden: { opacity: 0 },
    show: { opacity: 1, transition: { duration: DURATION.base, ease: EASE_OUT } },
    exit: { opacity: 0, transition: { duration: 0.18, ease: EASE_IN } },
}

/**
 * Scroll reveal: fade + blur + rise. `custom` carries the delay in seconds.
 * The blur resolves earlier than the movement so text is readable while it
 * is still settling.
 */
export const revealVariants: Variants = {
    hidden: { opacity: 0, y: 28, scale: 0.985, filter: "blur(12px)" },
    show: (delay = 0) => ({
        opacity: 1,
        y: 0,
        scale: 1,
        filter: "blur(0px)",
        transition: {
            duration: DURATION.reveal,
            ease: EASE_OUT,
            delay,
            filter: { duration: DURATION.slow, ease: EASE_OUT, delay },
        },
    }),
}

/** Single element rise — the item half of a staggered group. Same 20px /
    0.25s pop as the shop grids, so headers, rows and cards all move alike. */
export const riseVariants: Variants = {
    hidden: { opacity: 0, y: 20 },
    show: { opacity: 1, y: 0, transition: { duration: 0.25, ease: "easeOut" } },
}

/** Container that walks its motion children in one after another. */
export const staggerContainer = (
    step: number = STAGGER_STEP,
    delayChildren = 0,
): Variants => ({
    hidden: {},
    show: { transition: { staggerChildren: step, delayChildren } },
})

/** Card lift on hover — replaces `hover:-translate-y-*` utility classes.
    Inline transforms from Motion outrank Tailwind's, so the lift has to
    live here once an element becomes a motion component. */
export const cardHover = {
    y: -6,
    scale: 1.015,
    transition: { duration: DURATION.slow, ease: EASE_OUT },
}

export const cardTap = {
    y: -2,
    scale: 0.99,
    transition: { duration: 0.15, ease: EASE_SOFT },
}

/** Subtler lift for dense grids where a big move reads as jitter. */
export const tileHover = {
    y: -4,
    transition: { duration: DURATION.slow, ease: EASE_OUT },
}

/**
 * Card that both arrives in a stagger and reacts to pointer input.
 *
 * The states are named rather than inline so they propagate: a motion child
 * (a cover image, a glow overlay) only hears about the parent's hover when the
 * parent switches to a *label*, never when it animates a raw object.
 */
export const cardVariants: Variants = {
    hidden: { opacity: 0, y: 14, scale: 0.985 },
    show: {
        opacity: 1,
        y: 0,
        scale: 1,
        transition: { duration: DURATION.slow, ease: EASE_OUT },
    },
    hover: { y: -8, scale: 1.015, transition: { duration: DURATION.slow, ease: EASE_OUT } },
    tap: { y: -2, scale: 0.99, transition: { duration: 0.15, ease: EASE_SOFT } },
}

/**
 * ══ Domino ══
 * Cards tip forward from their own top edge and land one after the next. This
 * is the entrance the recent-purchases row uses; the section grids share it so
 * the landing page reads as one motion language instead of four.
 *
 * Two requirements the variants cannot express on their own:
 *  - the container needs a perspective (`DOMINO_PERSPECTIVE`), or `rotateX`
 *    flattens into a vertical squash
 *  - each card needs `dominoCardStyle`, which pins the hinge to its top edge
 */
export const DOMINO_STEP = 0.18

/** Class for the container that holds domino children. */
export const DOMINO_PERSPECTIVE = "[perspective:1000px]"

/** Longest a cascade may run end to end, in seconds. */
export const DOMINO_MAX_TOTAL = 1.6

/**
 * Head start for a cascade that fires on mount instead of on scroll.
 *
 * `PageTransition` fades the whole route in over `DURATION.base`. Without this
 * delay the cards finish falling while the page is still translucent, so the
 * grid looks like it was simply there and the animation reads as broken. Sits
 * just past the fade so the first card lands on a fully opaque page.
 */
export const DOMINO_ENTER_DELAY = DURATION.base + 0.08

/**
 * Spacing for a domino group of `count` items.
 *
 * A four-card row gets the full 0.18s beat. A thirty-product grid would take
 * 5.2s at that spacing — long enough that the last card lands after the reader
 * has already scrolled past — so past eight items the step compresses to keep
 * the whole cascade inside `DOMINO_MAX_TOTAL`.
 */
export const dominoStep = (count: number) =>
    count <= 1 ? DOMINO_STEP : Math.min(DOMINO_STEP, DOMINO_MAX_TOTAL / (count - 1))

export const dominoCardStyle = {
    transformStyle: "preserve-3d",
    transformOrigin: "top center",
} as const

export const dominoVariants: Variants = {
    hidden: { opacity: 0, y: -50, rotateX: -75, scale: 0.88, filter: "blur(10px)" },
    show: {
        opacity: 1,
        y: 0,
        rotateX: 0,
        scale: 1,
        filter: "blur(0px)",
        transition: {
            type: "spring",
            stiffness: 110,
            damping: 15,
            mass: 0.9,
            // Opacity and blur get their own tweens. On the spring they resolve
            // in the first ~120ms, so the card is solid and sharp before it has
            // finished falling and the arrival reads as a snap rather than a
            // fade. The blur clears a touch ahead of the fall so the card is
            // legible while it is still settling.
            opacity: { duration: 0.45, ease: EASE_OUT },
            filter: { duration: 0.5, ease: EASE_OUT },
        },
    },
    hover: { y: -8, scale: 1.015, transition: { duration: DURATION.slow, ease: EASE_OUT } },
    tap: { y: -2, scale: 0.99, transition: { duration: 0.15, ease: EASE_SOFT } },
}

/** Domino with a shorter fall — for full-width rows, where the big rotation of
    `dominoVariants` reads as the whole page tipping over. */
export const dominoRowVariants: Variants = {
    ...dominoVariants,
    hidden: { opacity: 0, y: -26, rotateX: -42, scale: 0.96, filter: "blur(8px)" },
    hover: { y: -3, transition: { duration: DURATION.slow, ease: EASE_OUT } },
}

/**
 * ══ Pop ══
 * Plain fade-and-rise, one card at a time: each card lifts 20px into place over
 * 0.25s, the next starting 0.1s later. Flatter and quicker than the domino, so a
 * grid reads as "dealt out" rather than tipping over. Used by the shop grids.
 */
export const POP_STEP = 0.1

/** Longest a pop cascade may run end to end, in seconds. */
export const POP_MAX_TOTAL = 1.5

/** Spacing for `count` cards: the full beat, compressed for long grids so the
    last card still lands within `POP_MAX_TOTAL`. */
export const popStep = (count: number) =>
    count <= 1 ? POP_STEP : Math.min(POP_STEP, POP_MAX_TOTAL / (count - 1))

/** Small head start so the first card rises on an already-visible page. */
export const POP_ENTER_DELAY = 0.12

/**
 * Entrance only. Put it on a wrapper with no gestures, and the hover on an inner
 * element with `popHoverVariants`: an element with `whileHover`/`whileTap`
 * labels controls its own variants, so it stops inheriting `hidden`/`show` from
 * the <Stagger> and would simply appear without animating.
 */
export const popVariants: Variants = {
    hidden: { opacity: 0, y: 20 },
    show: { opacity: 1, y: 0, transition: { duration: 0.25, ease: "easeOut" } },
}

/** Hover/press for the inner layer of a pop card. */
export const popHoverVariants: Variants = {
    hover: { y: -4, scale: 1.01, transition: { duration: 0.15, ease: "easeOut" } },
    tap: { y: -2, scale: 0.99, transition: { duration: 0.15, ease: EASE_SOFT } },
}

/** Same, with a smaller travel — for tight grids. */
export const tileVariants: Variants = {
    ...cardVariants,
    hover: { y: -4, scale: 1.005, transition: { duration: DURATION.slow, ease: EASE_OUT } },
}

/** Cover image that zooms while its card is hovered. Pair with `cardVariants`. */
export const mediaZoom: Variants = {
    hidden: {},
    show: {},
    hover: { scale: 1.06, transition: { duration: 0.7, ease: EASE_SOFT } },
}

/** Overlay/glow that fades in with its card's hover. */
export const hoverGlow: Variants = {
    hidden: { opacity: 0 },
    show: { opacity: 0 },
    hover: { opacity: 1, transition: { duration: DURATION.slow, ease: EASE_OUT } },
}

/** Dimmer behind drawers and menus. */
export const overlayVariants: Variants = {
    hidden: { opacity: 0 },
    show: { opacity: 1, transition: { duration: DURATION.base, ease: EASE_OUT } },
    exit: { opacity: 0, transition: { duration: DURATION.fast, ease: EASE_IN } },
}

/** Right-hand mobile drawer. */
export const drawerVariants: Variants = {
    hidden: { x: "100%" },
    show: { x: 0, transition: softSpring },
    exit: { x: "100%", transition: { duration: 0.25, ease: EASE_IN } },
}

/** Popovers anchored to their trigger — they grow out of the top edge. */
export const dropdownVariants: Variants = {
    hidden: { opacity: 0, y: -8, scale: 0.96 },
    show: { opacity: 1, y: 0, scale: 1, transition: { duration: 0.22, ease: EASE_OUT } },
    exit: { opacity: 0, y: -6, scale: 0.97, transition: { duration: 0.14, ease: EASE_IN } },
}

/** Toast stack — enters from the right with depth, leaves blurred. */
export const toastVariants: Variants = {
    hidden: { opacity: 0, x: 40, y: -10, scale: 0.9, filter: "blur(10px)" },
    show: {
        opacity: 1,
        x: 0,
        y: 0,
        scale: 1,
        filter: "blur(0px)",
        transition: { duration: 0.6, ease: [0.16, 1, 0.3, 1] },
    },
    exit: {
        opacity: 0,
        x: 80,
        scale: 0.8,
        filter: "blur(20px)",
        transition: { duration: DURATION.slow, ease: EASE_IN },
    },
}

/** Accordion panel — height "auto" is measured by Motion each open. */
export const collapseVariants: Variants = {
    hidden: { height: 0, opacity: 0, transition: { duration: 0.3, ease: EASE_IN } },
    show: { height: "auto", opacity: 1, transition: { duration: 0.35, ease: EASE_SOFT } },
}
