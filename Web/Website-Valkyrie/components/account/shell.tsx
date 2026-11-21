"use client"

import React from "react"
import Link from "next/link"
import Image from "next/image"
import { usePathname } from "next/navigation"
import { useSession, signOut } from "next-auth/react"
import { FileCode2, LayoutDashboard, LogOut, Menu, Settings, X } from "lucide-react"
import { BrandSplit } from "@/components/product/shop-tag"
import { AnimatePresence, motion } from "motion/react"
import { EASE_OUT } from "@/lib/motion"

/**
 * The frame every /account page sits in.
 *
 * Same dark, translucent surfaces as the storefront, with the brand blue
 * (--ac-accent) for the active nav item, primary buttons, switches and
 * progress. The tokens are declared here instead of in globals.css because
 * only this subtree uses them.
 */

export type AccountNavItem = {
    href: string
    label: string
    icon: React.ComponentType<{ className?: string }>
    exact: boolean
}

const NAV: AccountNavItem[] = [
    { href: "/account", label: "ภาพรวม", icon: LayoutDashboard, exact: true },
    { href: "/account/kaitan", label: "ข้อมูลสคริปต์", icon: FileCode2, exact: false },
    { href: "/account/settings", label: "ตั้งค่า", icon: Settings, exact: false },
]

export function AccountShell({
    title,
    subtitle,
    action,
    nav = NAV,
    children,
}: {
    title: string
    subtitle?: string
    action?: React.ReactNode
    /** the menu; the admin view of an account page swaps in its own */
    nav?: AccountNavItem[]
    children: React.ReactNode
}) {
    const pathname = usePathname()
    const { data: session } = useSession()
    const [drawerOpen, setDrawerOpen] = React.useState(false)

    const isActive = (href: string, exact: boolean) =>
        exact ? pathname === href : pathname === href || (pathname?.startsWith(href + "/") ?? false)

    // The active highlight is one shared element that slides between items
    // (layoutId). Desktop sidebar and mobile drawer each get their own id so
    // the two lists never hand the highlight to each other.
    const links = (where: "side" | "drawer") => (
        <nav className="space-y-1">
            {nav.map(({ href, label, icon: Icon, exact }) => {
                const active = isActive(href, exact)

                return (
                    <Link
                        key={href}
                        href={href}
                        onClick={() => setDrawerOpen(false)}
                        className={`relative flex items-center gap-3 px-3 py-2 rounded-md text-sm transition-colors duration-200 ${active
                            ? "text-[var(--ac-text)]"
                            : "text-[var(--ac-dim)] hover:text-[var(--ac-text)] hover:bg-[var(--ac-hover)]"
                            }`}
                    >
                        {active && (
                            <motion.span
                                layoutId={`ac-nav-${where}`}
                                className="absolute inset-0 rounded-md bg-[var(--ac-active)] shadow-[inset_2px_0_0_var(--ac-accent)]"
                                transition={{ type: "spring", stiffness: 520, damping: 40 }}
                            />
                        )}
                        <Icon className="relative w-4 h-4 shrink-0" />
                        <span className="relative">{label}</span>
                    </Link>
                )
            })}
        </nav>
    )

    const profile = (
        <div className="border-t border-[var(--ac-line)] p-4">
            <div className="flex items-center gap-3">
                {session?.user?.image ? (
                    <Image
                        src={session.user.image}
                        alt=""
                        width={32}
                        height={32}
                        className="rounded-full shrink-0"
                        unoptimized
                    />
                ) : (
                    <div className="w-8 h-8 rounded-full bg-[var(--ac-active)] shrink-0" />
                )}
                <div className="min-w-0 flex-1">
                    <div className="text-sm text-[var(--ac-text)] truncate">{session?.user?.name ?? "-"}</div>
                    <div className="text-[10px] uppercase tracking-tight text-[var(--ac-muted)]">
                        {(session?.user as any)?.role ?? "user"}
                    </div>
                </div>
                <button
                    onClick={() => signOut({ callbackUrl: "/" })}
                    title="ออกจากระบบ"
                    className="text-[var(--ac-dim)] hover:text-[var(--ac-text)] transition-colors cursor-pointer"
                >
                    <LogOut className="w-4 h-4" />
                </button>
            </div>
        </div>
    )

    return (
        <div className="account-shell min-h-screen flex bg-[var(--ac-bg)] text-[var(--ac-text)] antialiased">
            <style>{`
                .account-shell {
                    /* Transparent, not a flat panel colour: this lets the same
                       black body + .grid-background pattern from the homepage
                       show through behind the content, instead of the account
                       area looking like a different, flatter product. Every
                       surface below is the same translucent-white-on-black
                       vocabulary the landing page cards use (bg-white/[x%] +
                       backdrop-blur + border-white/10) rather than the old
                       flat hex greys, so a card here and a card on / read as
                       the same material. */
                    --ac-bg: transparent;
                    --ac-panel: #070a12;
                    --ac-card: rgba(255, 255, 255, 0.03);
                    --ac-hover: rgba(35, 175, 220, 0.06);
                    --ac-active: rgba(35, 175, 220, 0.12);
                    --ac-line: #141a2a;
                    --ac-accent: #23afdc;
                    --ac-text: #ffffff;
                    --ac-dim: #a1a1aa;
                    --ac-muted: #71717a;
                }
                .account-shell ::-webkit-scrollbar { width: 8px; height: 8px; }
                .account-shell ::-webkit-scrollbar-track { background: transparent; }
                .account-shell ::-webkit-scrollbar-thumb {
                    background: rgba(255,255,255,0.12); border-radius: 4px;
                }
                .ac-card {
                    background: var(--ac-card);
                    backdrop-filter: blur(20px);
                    -webkit-backdrop-filter: blur(20px);
                    border: 1px solid var(--ac-line);
                    border-radius: 12px;
                    /* Cards rise in one after another (by position in their
                       grid/list), and pick up a blue edge on hover. */
                    animation: ac-rise 0.45s cubic-bezier(0.22, 1, 0.36, 1) both;
                    transition: border-color 0.2s ease-in-out, background-color 0.2s ease-in-out;
                }
                .ac-card:hover { border-color: rgba(35, 175, 220, 0.35); }
                .ac-card:nth-child(2) { animation-delay: 0.05s; }
                .ac-card:nth-child(3) { animation-delay: 0.1s; }
                .ac-card:nth-child(4) { animation-delay: 0.15s; }
                .ac-card:nth-child(5) { animation-delay: 0.2s; }
                .ac-card:nth-child(6) { animation-delay: 0.25s; }
                .ac-card:nth-child(n+7) { animation-delay: 0.3s; }
                @keyframes ac-rise {
                    from { opacity: 0; transform: translateY(8px); }
                    to { opacity: 1; transform: none; }
                }
                @media (prefers-reduced-motion: reduce) {
                    .ac-card { animation: none; }
                }
            `}</style>

            {/* Desktop sidebar */}
            <aside className="w-60 shrink-0 border-r border-[var(--ac-line)] bg-[var(--ac-panel)] hidden md:flex flex-col justify-between">
                <div className="flex flex-col min-h-0">
                    <Link
                        href="/"
                        className="h-16 px-5 flex items-center gap-2 border-b border-[var(--ac-line)] text-sm text-[var(--ac-dim)] hover:text-[var(--ac-text)] transition-colors"
                    >
                        <Image src="/images/logo-valkyrie.png" alt="" width={26} height={22} className="h-[22px] w-[26px] object-contain" />
                        <span className="tracking-tight font-semibold text-white">VALKYRIE <span className="text-brand">HUB</span></span>
                    </Link>
                    <div className="p-4 flex-1 overflow-y-auto">{links("side")}</div>
                </div>
                {profile}
            </aside>

            {/* Mobile drawer */}
            <AnimatePresence>
            {drawerOpen && (
                <div className="fixed inset-0 z-50 md:hidden">
                    <motion.div
                        className="absolute inset-0 bg-black/70"
                        onClick={() => setDrawerOpen(false)}
                        initial={{ opacity: 0 }}
                        animate={{ opacity: 1 }}
                        exit={{ opacity: 0 }}
                        transition={{ duration: 0.2 }}
                    />
                    <motion.aside
                        initial={{ x: "-100%" }}
                        animate={{ x: 0 }}
                        exit={{ x: "-100%" }}
                        transition={{ duration: 0.28, ease: EASE_OUT }}
                        className="absolute left-0 top-0 bottom-0 w-64 bg-[var(--ac-panel)] border-r border-[var(--ac-line)] flex flex-col justify-between"
                    >
                        <div>
                            <div className="h-16 px-5 flex items-center justify-between border-b border-[var(--ac-line)]">
                                <span className="text-sm tracking-tight font-semibold">VALKYRIE <span className="text-brand">HUB</span></span>
                                <button onClick={() => setDrawerOpen(false)} className="cursor-pointer">
                                    <X className="w-4 h-4 text-[var(--ac-dim)]" />
                                </button>
                            </div>
                            <div className="p-4">{links("drawer")}</div>
                        </div>
                        {profile}
                    </motion.aside>
                </div>
            )}
            </AnimatePresence>

            {/* Content */}
            <div className="flex-1 min-w-0 flex flex-col">
                <header className="h-16 shrink-0 border-b border-[var(--ac-line)] px-4 sm:px-6 flex items-center gap-4">
                    <button
                        onClick={() => setDrawerOpen(true)}
                        className="md:hidden text-[var(--ac-dim)] hover:text-[var(--ac-text)] cursor-pointer"
                    >
                        <Menu className="w-5 h-5" />
                    </button>
                    <div className="min-w-0 flex-1">
                        <h1 className="text-base sm:text-lg tracking-tight truncate"><BrandSplit text={title} /></h1>
                        {subtitle && (
                            <p className="text-xs text-[var(--ac-muted)] truncate">{subtitle}</p>
                        )}
                    </div>
                    {action}
                </header>

                <main className="flex-1 overflow-y-auto p-4 sm:p-6">
                    {/* Each page's content rises in when the route changes. */}
                    <motion.div
                        key={pathname}
                        initial={{ opacity: 0, y: 10 }}
                        animate={{ opacity: 1, y: 0 }}
                        transition={{ duration: 0.35, ease: EASE_OUT }}
                    >
                        {children}
                    </motion.div>
                </main>
            </div>
        </div>
    )
}
