"use client"

import { useEffect, useRef } from "react"

/**
 * Call `tick` every `ms` while the tab is visible.
 *
 * A background tab stops polling entirely (each poll is an authenticated API
 * call, and people leave the Kaitan pages open for hours), and catches up with
 * one immediate tick when it becomes visible again. `tick` may change between
 * renders without restarting the timer.
 */
export function usePolling(tick: () => void, ms: number, enabled = true) {
    const latest = useRef(tick)
    latest.current = tick

    useEffect(() => {
        if (!enabled) return

        const run = () => {
            if (!document.hidden) latest.current()
        }
        const timer = setInterval(run, ms)
        const onVisible = () => {
            if (!document.hidden) latest.current()
        }

        document.addEventListener("visibilitychange", onVisible)
        return () => {
            clearInterval(timer)
            document.removeEventListener("visibilitychange", onVisible)
        }
    }, [ms, enabled])
}
