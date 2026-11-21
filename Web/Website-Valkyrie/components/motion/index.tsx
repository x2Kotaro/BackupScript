"use client"

import * as React from "react"
import { motion } from "motion/react"
import {
    DURATION,
    EASE_OUT,
    revealVariants,
    riseVariants,
    staggerContainer,
    STAGGER_STEP,
} from "@/lib/motion"

/**
 * ══ Motion primitives ══
 * Framer Motion replacements for the old `data-reveal` / `.stagger` CSS system.
 *
 * - `<Reveal>`   — one element fades, unblurs and rises when it scrolls in.
 * - `<Stagger>`  — a container whose motion children arrive one after another.
 * - `<StaggerItem>` — the default child for a `<Stagger>`.
 *
 * A `<Stagger>` drives its children through variant context, so every direct
 * child that should move must itself be a motion component using
 * `riseVariants` — either a `<StaggerItem>` or a `motion.*` element with
 * `variants={riseVariants}`. Non-motion children simply render without
 * animating, which keeps table and grid markup intact.
 */

/** Tags these helpers can render as. Covers everything the app needs, including
    table internals where an extra wrapper div would be invalid markup. */
export type MotionTag =
    | "div" | "section" | "main" | "article" | "aside" | "header" | "footer"
    | "nav" | "ul" | "ol" | "li" | "span" | "p" | "h1" | "h2" | "h3"
    | "table" | "tbody" | "tr" | "td" | "form" | "label" | "figure"

type BaseProps = {
    as?: MotionTag
    className?: string
    style?: React.CSSProperties
    children?: React.ReactNode
    /** Replay every time the element re-enters the viewport. Default: once. */
    repeat?: boolean
    /** Fraction of the element that must be visible before it fires. */
    amount?: number
    /**
     * Start on mount instead of waiting for the viewport.
     *
     * Use it for anything above the fold: the IntersectionObserver only runs
     * after hydration, so scroll-triggered content sits invisible for an extra
     * beat even though its HTML arrived with the document.
     */
    immediate?: boolean
    id?: string
    role?: string
}

const VIEWPORT_MARGIN = "0px 0px -8% 0px"

export type RevealProps = BaseProps & {
    /** Extra delay in seconds before this element starts. */
    delay?: number
}

export function Reveal({
    as = "div",
    delay = 0,
    amount = 0.05,
    repeat = false,
    immediate = false,
    className,
    style,
    children,
    ...rest
}: RevealProps) {
    const Comp = motion[as] as any
    const ref = React.useRef<HTMLElement>(null)

    const trigger = immediate
        ? { animate: "show" as const }
        : {
            whileInView: "show" as const,
            viewport: { once: !repeat, amount, margin: VIEWPORT_MARGIN },
        }

    return (
        <Comp
            ref={ref}
            className={className}
            style={style}
            initial="hidden"
            {...trigger}
            variants={revealVariants}
            custom={delay}
            // Drop the leftover `filter: blur(0px)`: a filter — even a no-op one —
            // makes the element a containing block and would trap any
            // `position: fixed` descendant.
            onAnimationComplete={() => {
                if (ref.current) ref.current.style.filter = ""
            }}
            {...rest}
        >
            {children}
        </Comp>
    )
}

export type StaggerProps = BaseProps & {
    /** Gap between siblings, in seconds. */
    step?: number
    /** Delay before the first child starts, in seconds. */
    delay?: number
}

export function Stagger({
    as = "div",
    step = STAGGER_STEP,
    delay = 0,
    amount = 0.05,
    repeat = false,
    immediate = false,
    className,
    style,
    children,
    ...rest
}: StaggerProps) {
    const Comp = motion[as] as any

    const trigger = immediate
        ? { animate: "show" as const }
        : {
            whileInView: "show" as const,
            viewport: { once: !repeat, amount, margin: VIEWPORT_MARGIN },
        }

    return (
        <Comp
            className={className}
            style={style}
            initial="hidden"
            {...trigger}
            variants={staggerContainer(step, delay)}
            {...rest}
        >
            {children}
        </Comp>
    )
}

export type StaggerItemProps = Omit<BaseProps, "repeat" | "amount">

export function StaggerItem({
    as = "div",
    className,
    style,
    children,
    ...rest
}: StaggerItemProps) {
    const Comp = motion[as] as any

    return (
        <Comp className={className} style={style} variants={riseVariants} {...rest}>
            {children}
        </Comp>
    )
}

/** Standalone rise with no scroll trigger — for content that mounts already in
    view, such as a list that arrives after its fetch resolves. */
export function RiseIn({
    as = "div",
    delay = 0,
    className,
    style,
    children,
    ...rest
}: BaseProps & { delay?: number }) {
    const Comp = motion[as] as any

    return (
        <Comp
            className={className}
            style={style}
            initial="hidden"
            animate="show"
            variants={riseVariants}
            transition={{ duration: DURATION.slow, ease: EASE_OUT, delay }}
            {...rest}
        >
            {children}
        </Comp>
    )
}

export { motion }
