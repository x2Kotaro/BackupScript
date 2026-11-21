"use client"

import React, { useState, useEffect } from "react"
import Image from "next/image"
import Link from "next/link"
import { usePathname } from "next/navigation"
import {
    Wallet,
    FileCode2,
    History,
    LayoutDashboard,
    LogOut,
    Menu,
    X,
    ChevronDown,
    ChevronRight,
} from "lucide-react"
import { signIn, signOut, useSession } from "next-auth/react"
import { AnimatePresence, motion } from "motion/react"
import { dropdownVariants } from "@/lib/motion"

type NavItem = {
    label: string
    href: string
    icon?: React.ComponentType<{ className?: string }>
}

const navItems: NavItem[] = [
    { label: "หน้าหลัก", href: "/" },
    { label: "สินค้า", href: "/product" },
    { label: "เติมเงิน", href: "/topup" },
    { label: "สถานะโปรแกรม", href: "/runner-status" },
]

const accountItems: NavItem[] = [
    { label: "เติมเงินเครดิต", href: "/topup", icon: Wallet },
    { label: "ข้อมูลสคริปต์", href: "/account/kaitan", icon: FileCode2 },
    { label: "ประวัติการสั่งซื้อ", href: "/orders", icon: History },
]

// One neutral palette for the whole bar: white for emphasis, zinc for everything else.
const menuRow =
    "flex items-center gap-2.5 px-3 py-2.5 rounded-lg text-sm text-white/70 hover:text-white hover:bg-white/5 transition-colors"
const mobileRow = "flex items-center justify-between rounded-xl px-4 py-3 text-sm transition-colors"
const panel = "border border-white/[0.08] bg-[#0c0d10]"

function DiscordGlyph({ size }: { size: number }) {
    // The SVG is drawn in a light grey; invert it to sit on the white button.
    return <Image src="/images/design-mode/discord-login.svg" alt="" width={size} height={size} className="invert" />
}

export function Navbar() {
    const { data: session, status } = useSession()
    const pathname = usePathname()
    const [menuOpen, setMenuOpen] = useState(false)
    const [isProfileOpen, setIsProfileOpen] = useState(false)
    const [balance, setBalance] = useState<number>(0)
    const [scrolled, setScrolled] = useState(false)

    useEffect(() => {
        const onScroll = () => setScrolled(window.scrollY > 12)
        onScroll()
        window.addEventListener("scroll", onScroll, { passive: true })
        return () => window.removeEventListener("scroll", onScroll)
    }, [])

    useEffect(() => {
        if (status === "authenticated") {
            if ((session?.user as any)?.balance !== undefined) {
                setBalance((session.user as any).balance)
            }

            fetch("/api/user/profile")
                .then((res) => res.json())
                .then((data) => {
                    if (data && typeof data.balance === "number") {
                        setBalance(data.balance)
                    }
                })
                .catch((err) => console.error("Error fetching balance:", err))
        }
    }, [status, session])

    const closeMenu = () => setMenuOpen(false)
    // A failed login lands back here as /?callbackUrl=...&error=...; strip those so
    // retrying doesn't nest the previous callbackUrl inside the new one.
    const handleLogin = () => {
        const url = new URL(window.location.href)
        url.searchParams.delete("callbackUrl")
        url.searchParams.delete("error")
        signIn("discord", { callbackUrl: url.toString() })
    }
    const handleLogout = () => {
        signOut()
        setIsProfileOpen(false)
        setMenuOpen(false)
    }

    const isActiveHref = (href: string) =>
        pathname === href || (href !== "/" && (pathname?.startsWith(href) ?? false))

    const isAdmin = Boolean((session?.user as any)?.isAdmin)
    const avatar = session?.user?.image || "/images/default-avatar.png"

    return (
        <nav className="navbar-drop fixed inset-x-0 top-0 z-50">
            {/* Full-width frosted bar once the page scrolls. The blur lives on its own
                layer: backdrop-filter on <nav> itself would make it the containing
                block for the fixed click-away overlays inside it. */}
            <div
                aria-hidden="true"
                className={`absolute inset-0 -z-10 border-b transition-all duration-300 ${
                    scrolled || menuOpen
                        ? "bg-[#070a12]/65 backdrop-blur-xl backdrop-saturate-150 border-white/[0.06]"
                        : "bg-transparent border-transparent"
                }`}
            />
            <div className="relative mx-auto flex w-full max-w-7xl items-center justify-between px-4 sm:px-6 lg:px-8 py-3.5">
                {/* Brand + links */}
                <div className="flex items-center gap-2">
                    <Link
                        href="/"
                        aria-label="VALKYRIE HUB หน้าหลัก"
                        onClick={closeMenu}
                        className="flex items-center gap-2.5 shrink-0 transition-transform hover:scale-[1.03]"
                    >
                        <Image
                            src="/images/logo-valkyrie.png"
                            alt="VALKYRIE HUB Logo"
                            width={36}
                            height={31}
                            className="h-[31px] w-9 object-contain"
                            priority
                        />
                        <span className="text-[15px] font-semibold tracking-wide text-white">
                            VALKYRIE <span className="text-brand">HUB</span>
                        </span>
                    </Link>

                    <div className="relative hidden md:flex items-center ml-4 gap-1">
                        {navItems.map(({ label, href }) => {
                            const active = isActiveHref(href)
                            return (
                                <Link
                                    key={href}
                                    href={href}
                                    className={`relative rounded-full px-3 py-2 text-sm transition-colors duration-200 ${
                                        active ? "text-white" : "text-white/60 hover:text-white"
                                    }`}
                                >
                                    {label}
                                    <span
                                        className={`absolute -bottom-0.5 left-1/2 h-1 w-1 -translate-x-1/2 rounded-full bg-[var(--brand)] transition-all duration-300 ${
                                            active ? "opacity-100 scale-100" : "opacity-0 scale-0"
                                        }`}
                                    />
                                </Link>
                            )
                        })}
                    </div>
                </div>

                {/* Right actions */}
                <div className="flex items-center gap-2 sm:gap-3">
                    {status === "loading" ? (
                        <div className="w-10 h-10 rounded-full bg-white/[0.06] animate-pulse" />
                    ) : session ? (
                        <>
                            <div className="relative">
                                <button
                                    type="button"
                                    aria-label="เมนูบัญชี"
                                    aria-expanded={isProfileOpen}
                                    onClick={() => setIsProfileOpen(!isProfileOpen)}
                                    className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 hover:bg-white/10 p-1 pr-3 transition-colors cursor-pointer"
                                >
                                    <span className="relative w-8 h-8 rounded-full overflow-hidden">
                                        <Image src={avatar} alt={session.user?.name || "User Avatar"} fill className="object-cover" />
                                    </span>
                                    <span className="hidden lg:block text-sm text-white/90 max-w-[110px] truncate">
                                        {session.user?.name}
                                    </span>
                                    <ChevronDown className={`w-3.5 h-3.5 text-white/50 transition-transform duration-200 ${isProfileOpen ? "rotate-180" : ""}`} />
                                </button>

                                <AnimatePresence>
                                    {isProfileOpen && (
                                        <>
                                            <div className="fixed inset-0 z-40" onClick={() => setIsProfileOpen(false)} />
                                            <motion.div
                                                initial="hidden"
                                                animate="show"
                                                exit="exit"
                                                variants={dropdownVariants}
                                                style={{ transformOrigin: "top right" }}
                                                className={`absolute right-0 mt-3 w-64 rounded-2xl ${panel} shadow-xl shadow-black/40 overflow-hidden z-50 p-2`}
                                            >
                                                <div className="flex items-center gap-3 px-3 py-2.5">
                                                    <span className="relative w-10 h-10 rounded-full overflow-hidden shrink-0">
                                                        <Image src={avatar} alt="" fill className="object-cover" />
                                                    </span>
                                                    <div className="min-w-0 flex-1">
                                                        <p className="text-sm font-semibold text-white truncate">{session.user?.name}</p>
                                                        <p className="text-xs text-white/40 truncate">{session.user?.email || "Discord User"}</p>
                                                    </div>
                                                </div>

                                                <div className="mx-1 mb-2 flex items-center justify-between rounded-lg bg-white/5 px-3 py-2 text-xs">
                                                    <span className="text-white/50">ยอดคงเหลือ</span>
                                                    <span className="font-semibold text-white tabular-nums">฿ {balance.toLocaleString()}</span>
                                                </div>

                                                <div className="space-y-0.5">
                                                    {accountItems.map(({ label, href, icon: Icon }) => (
                                                        <Link key={href} href={href} onClick={() => setIsProfileOpen(false)} className={menuRow}>
                                                            {Icon && <Icon className="w-4 h-4 text-white/40" />}
                                                            <span>{label}</span>
                                                        </Link>
                                                    ))}
                                                    {isAdmin && (
                                                        <Link href="/dashboard" onClick={() => setIsProfileOpen(false)} className={`${menuRow} justify-between`}>
                                                            <span className="flex items-center gap-2.5">
                                                                <LayoutDashboard className="w-4 h-4 text-white/40" />
                                                                <span>แดชบอร์ดจัดการ</span>
                                                            </span>
                                                            <span className="text-[10px] font-semibold tracking-wide text-white/50 border border-white/10 rounded px-1.5 py-0.5">
                                                                ADMIN
                                                            </span>
                                                        </Link>
                                                    )}
                                                </div>

                                                <div className="my-2 h-px bg-white/10" />
                                                <button type="button" onClick={handleLogout} className={`${menuRow} w-full cursor-pointer text-left`}>
                                                    <LogOut className="w-4 h-4 text-white/40" />
                                                    <span>ออกจากระบบ</span>
                                                </button>
                                            </motion.div>
                                        </>
                                    )}
                                </AnimatePresence>
                            </div>
                        </>
                    ) : (
                        <button
                            type="button"
                            onClick={handleLogin}
                            className="btn-brand hidden md:flex items-center gap-1.5 rounded-lg px-4 py-1.5 text-sm font-medium cursor-pointer"
                        >
                            <DiscordGlyph size={16} />
                            <span>เข้าสู่ระบบ</span>
                        </button>
                    )}

                    <button
                        type="button"
                        aria-label={menuOpen ? "ปิดเมนู" : "เปิดเมนู"}
                        aria-expanded={menuOpen}
                        onClick={() => setMenuOpen(!menuOpen)}
                        className="flex md:hidden items-center justify-center rounded-lg border border-white/10 bg-white/5 p-2 text-white/80 transition-all hover:text-white active:scale-95 cursor-pointer"
                    >
                        <span className="relative h-5 w-5">
                            <Menu className={`absolute inset-0 h-5 w-5 transition-all duration-200 ${menuOpen ? "opacity-0 rotate-90 scale-75" : "opacity-100"}`} />
                            <X className={`absolute inset-0 h-5 w-5 transition-all duration-200 ${menuOpen ? "opacity-100" : "opacity-0 -rotate-90 scale-75"}`} />
                        </span>
                    </button>
                </div>

                {/* Mobile panel */}
                {menuOpen && <div className="fixed inset-0 -z-10 md:hidden" onClick={closeMenu} />}
                <div
                    className={`absolute inset-x-4 top-full mt-2 origin-top rounded-2xl ${panel} p-3 shadow-xl shadow-black/40 transition-all duration-300 md:hidden ${
                        menuOpen ? "opacity-100 scale-100 translate-y-0" : "pointer-events-none -translate-y-2 opacity-0 scale-95"
                    }`}
                >
                    <div className="flex flex-col gap-1">
                        {navItems.map(({ label, href }) => {
                            const active = isActiveHref(href)
                            return (
                                <Link
                                    key={href}
                                    href={href}
                                    onClick={closeMenu}
                                    className={`${mobileRow} ${active ? "bg-white/5 text-white" : "text-white/60 hover:bg-white/5 hover:text-white"}`}
                                >
                                    {label}
                                    <ChevronRight className="w-4 h-4 opacity-50" />
                                </Link>
                            )
                        })}
                    </div>

                    <div className="my-3 h-px bg-white/10" />

                    {session ? (
                        <div className="flex flex-col gap-1">
                            <div className="flex items-center gap-3 px-4 pb-2">
                                <span className="relative w-9 h-9 rounded-full overflow-hidden shrink-0">
                                    <Image src={avatar} alt="" fill className="object-cover" />
                                </span>
                                <div className="min-w-0">
                                    <p className="text-sm font-semibold text-white truncate">{session.user?.name}</p>
                                    <p className="text-xs text-white/50 tabular-nums">฿ {balance.toLocaleString()}</p>
                                </div>
                            </div>
                            {accountItems.map(({ label, href }) => (
                                <Link key={href} href={href} onClick={closeMenu} className={`${mobileRow} text-white/60 hover:bg-white/5 hover:text-white`}>
                                    {label}
                                    <ChevronRight className="w-4 h-4 opacity-50" />
                                </Link>
                            ))}
                            {isAdmin && (
                                <Link href="/dashboard" onClick={closeMenu} className={`${mobileRow} text-white/60 hover:bg-white/5 hover:text-white`}>
                                    แดชบอร์ดจัดการ
                                    <span className="text-[10px] font-semibold tracking-wide text-white/50 border border-white/10 rounded px-1.5 py-0.5">ADMIN</span>
                                </Link>
                            )}
                            <button
                                type="button"
                                onClick={handleLogout}
                                className="mt-2 block w-full rounded-xl border border-white/10 bg-white/5 px-4 py-2.5 text-center text-sm text-white/80 hover:text-white transition-colors"
                            >
                                ออกจากระบบ
                            </button>
                        </div>
                    ) : (
                        <button
                            type="button"
                            onClick={handleLogin}
                            className="btn-brand flex w-full items-center justify-center gap-2 rounded-xl px-4 py-2.5 text-sm font-medium"
                        >
                            <DiscordGlyph size={16} />
                            <span>เข้าสู่ระบบ</span>
                        </button>
                    )}
                </div>
            </div>
        </nav>
    )
}
