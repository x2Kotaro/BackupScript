"use client"

import { usePathname } from "next/navigation"
import { Navbar } from "@/components/navbar"

// These areas render their own chrome (account shell, admin dashboard).
const HIDDEN_PREFIXES = ["/account", "/dashboard"]

/**
 * The navbar lives in the root layout, outside <PageTransition>, so it stays
 * mounted across route changes: the page content fades in, the bar does not
 * flash or replay its entrance on every navigation.
 */
export function SiteNavbar() {
    const pathname = usePathname() ?? "/"
    if (HIDDEN_PREFIXES.some((p) => pathname === p || pathname.startsWith(`${p}/`))) return null
    return <Navbar />
}
