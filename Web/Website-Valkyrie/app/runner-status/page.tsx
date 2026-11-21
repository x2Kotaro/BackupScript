"use client"

import React, { useEffect, useState, useMemo } from "react"
import { motion, AnimatePresence } from "motion/react"
import { useSession } from "next-auth/react"
import {
    Search,
    Copy,
    Check,
    Globe,
    MessageSquare,
    ShoppingBag,
    Info,
    RefreshCw,
    Power,
    Download,
    XCircle,
    MoreVertical,
} from "lucide-react"
import { MovingGlow } from "@/components/motion/moving-glow"
import { Stagger } from "@/components/motion"
import { POP_ENTER_DELAY, popStep, riseVariants } from "@/lib/motion"
import { Dropdown } from "@/components/ui/dropdown"

interface Exploit {
    _id: string
    title: string
    version?: string
    updatedDate?: string
    uncStatus?: boolean
    free?: boolean
    detected?: boolean
    rbxversion?: string
    updateStatus?: boolean
    websitelink?: string
    discordlink?: string
    purchaselink?: string
    platform?: string
    extype?: string
    cost?: string
    decompiler?: boolean
    multiInject?: boolean
    suncPercentage?: number
    uncPercentage?: number
    keysystem?: boolean
    clientmods?: boolean
    raknet?: boolean
    hidden?: boolean
    isDisabledByAdmin?: boolean
}

interface VersionData {
    current: {
        Windows?: string
        WindowsDate?: string
        Mac?: string
        MacDate?: string
        Android?: string
        AndroidDate?: string
        iOS?: string
        iOSDate?: string
    } | null
    future: {
        Windows?: string
        WindowsDate?: string
        Mac?: string
        MacDate?: string
    } | null
    exploits: Exploit[]
    fetchedAt: string
}

export default function RunnerStatusPage() {
    const { data: session } = useSession()
    const isAdmin = (session?.user as any)?.isAdmin

    const [data, setData] = useState<VersionData | null>(null)
    const [loading, setLoading] = useState(true)
    const [error, setError] = useState<string | null>(null)
    const [refreshing, setRefreshing] = useState(false)
    const [copiedKey, setCopiedKey] = useState<string | null>(null)

    const [disabledMap, setDisabledMap] = useState<Record<string, boolean>>({})

    const [searchQuery, setSearchQuery] = useState("")
    const [platformFilter, setPlatformFilter] = useState("Windows")
    const [statusFilter, setStatusFilter] = useState("All")
    const [priceFilter, setPriceFilter] = useState("All")
    const [detectionFilter, setDetectionFilter] = useState("All")

    const [expandedCards, setExpandedCards] = useState<Record<string, boolean>>({})

    const fetchData = async (isSilent = false) => {
        if (isSilent) setRefreshing(true)
        else setLoading(true)
        setError(null)
        try {
            // No `?` + Date.now() cache-buster: a unique URL per request misses
            // the edge cache every time, so each poll from each tab became a
            // fresh origin hit. The route already revalidates every 60s.
            const res = await fetch("/api/runner-status")
            if (!res.ok) throw new Error("Failed to fetch")
            const json: VersionData = await res.json()
            setData(json)

            const map: Record<string, boolean> = {}
            json.exploits?.forEach((e) => {
                if (e.isDisabledByAdmin) map[e.title] = true
            })
            setDisabledMap(map)
        } catch {
            setError("ไม่สามารถดึงข้อมูลได้ กรุณาลองใหม่อีกครั้ง")
        } finally {
            setLoading(false)
            setRefreshing(false)
        }
    }

    useEffect(() => {
        fetchData()
        const interval = setInterval(() => fetchData(true), 300000)
        return () => clearInterval(interval)
    }, [])

    const handleCopy = (text: string, key: string) => {
        navigator.clipboard.writeText(text)
        setCopiedKey(key)
        setTimeout(() => setCopiedKey(null), 2000)
    }

    const toggleExpand = (title: string) => {
        setExpandedCards((prev) => ({ ...prev, [title]: !prev[title] }))
    }

    const handleAdminToggle = async (title: string, currentDisabled: boolean) => {
        const nextDisabled = !currentDisabled
        setDisabledMap((prev) => ({ ...prev, [title]: nextDisabled }))

        try {
            await fetch("/api/runner-status", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ exploitTitle: title, isDisabled: nextDisabled }),
            })
        } catch {
            setDisabledMap((prev) => ({ ...prev, [title]: currentDisabled }))
        }
    }

    const filteredExploits = useMemo(() => {
        if (!data?.exploits) return []
        return data.exploits.filter((e) => {
            if (e.hidden) return false

            // Only Executors (Exclude External tools/cheats like extype: 'wexternal', 'mexternal', etc.)
            const extype = (e.extype || "").toLowerCase()
            if (extype.includes("external")) return false

            if (platformFilter !== "All") {
                const plat = (e.platform || "").toLowerCase()
                if (platformFilter === "Windows" && !plat.includes("windows")) return false
                if (platformFilter === "Mac" && !plat.includes("mac")) return false
                if (platformFilter === "Android" && !plat.includes("android")) return false
                if (platformFilter === "iOS" && !plat.includes("ios")) return false
            }

            if (searchQuery.trim()) {
                const q = searchQuery.toLowerCase()
                if (!e.title.toLowerCase().includes(q) && !(e.version && e.version.toLowerCase().includes(q))) {
                    return false
                }
            }

            const isWorking = e.updateStatus && !disabledMap[e.title]
            if (statusFilter === "Updated" && !isWorking) return false
            if (statusFilter === "Outdated" && isWorking) return false
            
            // Price & Key System Filter
            if (priceFilter === "Free" && (!e.free || e.keysystem)) return false
            if (priceFilter === "KeySystem" && (!e.free || !e.keysystem)) return false
            if (priceFilter === "Paid" && e.free) return false

            if (detectionFilter === "Undetected" && e.detected) return false
            if (detectionFilter === "Detected" && !e.detected) return false

            return true
        })
    }, [data, searchQuery, platformFilter, statusFilter, priceFilter, detectionFilter, disabledMap])

    return (
        <div className="min-h-screen text-white relative overflow-x-hidden">

            <main className="relative z-10 pt-28 pb-20 px-4 sm:px-6 max-w-5xl mx-auto w-full">
                <MovingGlow />
                {/* 1. Roblox Versions Container */}
                <div className="rounded-2xl border border-zinc-800/80 bg-[#121417] p-5 sm:p-6 mb-8 shadow-xl relative overflow-hidden">
                    <div className="flex items-center justify-between mb-4">
                        <div className="flex items-center gap-3">
                            <div className="w-8 h-8 rounded-xl bg-white/10 flex items-center justify-center border border-white/10">
                                <svg viewBox="0 0 24 24" className="w-5 h-5 fill-white">
                                    <path d="M18.847 24L0 18.847 5.153 0 24 5.153 18.847 24zM7.228 11.23l5.541 1.517 1.517-5.541-5.541-1.517-1.517 5.541z" />
                                </svg>
                            </div>
                            <h2 className="text-xl font-semibold tracking-tight text-white">Roblox</h2>
                        </div>
                        <button
                            onClick={() => fetchData(true)}
                            disabled={refreshing || loading}
                            className="text-xs text-zinc-400 hover:text-white flex items-center gap-1.5 transition-colors px-2.5 py-1 rounded-lg bg-zinc-800/50 hover:bg-zinc-800 border border-zinc-700/50"
                        >
                            <RefreshCw className={`w-3.5 h-3.5 ${refreshing ? "animate-spin" : ""}`} />
                            {refreshing ? "กำลังอัปเดต..." : "รีเฟรช"}
                        </button>
                    </div>

                    <div className="space-y-3">
                        {/* Windows Version */}
                        <div className="rounded-xl border border-zinc-800/80 bg-[#171a1e] p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3 transition-colors hover:border-zinc-700/80">
                            <div>
                                <div className="flex items-center gap-2 font-medium text-sm text-zinc-200">
                                    <svg viewBox="0 0 88 88" className="w-4 h-4 fill-sky-400">
                                        <path d="M0 12.402l35.687-4.86.016 34.423-35.67.243zm35.67 33.328l.029 34.526-35.7-4.877-.002-29.408zm4.326-39.025L88 0v41.212l-48.004.308zm48.004 39.467L88 88l-48.004-6.772V46.015z" />
                                    </svg>
                                    Windows Version
                                </div>
                                <div className="text-[11px] text-zinc-400 mt-1 flex items-center gap-2">
                                    <span>Last Updated: {data?.current?.WindowsDate || "7/28/2026, 4:00:28 PM UTC"}</span>
                                    <a
                                        href="https://weao.xyz/api/versions/past"
                                        target="_blank"
                                        rel="noopener noreferrer"
                                        className="text-zinc-400 hover:text-zinc-200 flex items-center gap-1 underline transition-colors"
                                    >
                                        <RefreshCw className="w-3 h-3" /> Download Previous Version
                                    </a>
                                </div>
                            </div>

                            <div className="flex items-center gap-2 self-start sm:self-auto">
                                <div className="font-semibold text-xs font-semibold px-3 py-1.5 rounded-lg bg-black/60 border border-zinc-800 text-zinc-300 flex items-center gap-2">
                                    <span>{data?.current?.Windows || "version-145f189a6a974303"}</span>
                                    <button
                                        onClick={() => handleCopy(data?.current?.Windows || "version-145f189a6a974303", "win")}
                                        className="text-zinc-500 hover:text-white transition-colors"
                                        title="Copy Hash"
                                    >
                                        {copiedKey === "win" ? <Check className="w-3.5 h-3.5 text-emerald-400" /> : <Copy className="w-3.5 h-3.5" />}
                                    </button>
                                </div>
                            </div>
                        </div>

                        {/* Mac Version */}
                        <div className="rounded-xl border border-zinc-800/80 bg-[#171a1e] p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3 transition-colors hover:border-zinc-700/80">
                            <div>
                                <div className="flex items-center gap-2 font-medium text-sm text-zinc-200">
                                    <svg viewBox="0 0 170 170" className="w-4 h-4 fill-zinc-300">
                                        <path d="M150.37 130.25c-2.45 5.66-5.35 10.87-8.71 15.66-4.58 6.53-8.33 11.05-11.22 13.56-4.48 4.12-9.28 6.23-14.42 6.35-3.69 0-8.14-1.05-13.32-3.18-5.19-2.12-9.97-3.17-14.34-3.17-4.58 0-9.49 1.05-14.75 3.17-5.26 2.13-9.5 3.24-12.74 3.35-4.34.13-9.14-1.9-14.4-6.1-3.67-2.91-7.77-7.78-12.28-14.6-6.85-10.42-12.18-21.84-15.99-34.27-3.81-12.43-5.72-24.16-5.72-35.19 0-14.61 3.7-26.69 11.1-36.24 7.4-9.55 16.73-14.46 27.99-14.73 4.58 0 9.83 1.25 15.75 3.75 5.92 2.5 10.05 3.75 12.39 3.75 1.9 0 6.07-1.25 12.51-3.75 6.44-2.5 11.45-3.63 15.04-3.39 12.63.78 22.42 5.56 29.37 14.34-11.05 6.72-16.44 16.08-16.17 28.08.27 9.4 3.97 17.24 11.1 23.53 7.13 6.29 15.54 9.77 25.23 10.44-2.45 7.15-5.69 14.31-9.72 21.48zM119.22 31.06c0-6.72 2.45-13.29 7.35-19.71 4.9-6.42 11.1-10.55 18.6-12.39.27 1.05.41 2.04.41 2.97 0 6.72-2.5 13.3-7.51 19.74-5.01 6.44-11.23 10.45-18.67 12.03-.09-.85-.18-1.72-.18-2.64z" />
                                    </svg>
                                    Mac Version
                                </div>
                                <div className="text-[11px] text-zinc-400 mt-1">
                                    Last Updated: {data?.current?.MacDate || "7/28/2026, 4:00:35 PM UTC"}
                                </div>
                            </div>

                            <div className="flex items-center gap-2 self-start sm:self-auto">
                                <div className="font-semibold text-xs font-semibold px-3 py-1.5 rounded-lg bg-black/60 border border-zinc-800 text-zinc-300 flex items-center gap-2">
                                    <span>{data?.current?.Mac || "version-d2cc326811844e9e"}</span>
                                    <button
                                        onClick={() => handleCopy(data?.current?.Mac || "version-d2cc326811844e9e", "mac")}
                                        className="text-zinc-500 hover:text-white transition-colors"
                                        title="Copy Hash"
                                    >
                                        {copiedKey === "mac" ? <Check className="w-3.5 h-3.5 text-emerald-400" /> : <Copy className="w-3.5 h-3.5" />}
                                    </button>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>

                {/* 2. Section Header & Filter Toolbar */}
                <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 mb-6">
                    <h1 className="text-xl sm:text-2xl font-semibold text-white tracking-tight">
                        {platformFilter} Script Executor Exploits
                    </h1>

                    <div className="flex items-center gap-2.5 flex-wrap">
                        <div className="relative flex-1 sm:w-64">
                            <Search className="w-4 h-4 text-zinc-400 absolute left-3 top-1/2 -translate-y-1/2" />
                            <input
                                type="text"
                                value={searchQuery}
                                onChange={(e) => setSearchQuery(e.target.value)}
                                placeholder="Search exploits..."
                                className="w-full bg-[#121417] border border-zinc-800 rounded-xl py-2 pl-9 pr-4 text-xs text-white placeholder:text-zinc-500 focus:outline-none focus:border-zinc-600 transition-colors"
                            />
                        </div>

                        <div className="flex items-center p-1 rounded-xl bg-[#121417] border border-zinc-800 text-xs">
                            {["Windows", "Mac", "Android", "iOS"].map((p) => (
                                <button
                                    key={p}
                                    onClick={() => setPlatformFilter(p)}
                                    className={`px-3 py-1.5 rounded-lg transition-all font-medium ${platformFilter === p ? "bg-zinc-800 text-white font-semibold shadow-sm" : "text-zinc-400 hover:text-zinc-200"}`}
                                >
                                    {p}
                                </button>
                            ))}
                        </div>
                    </div>
                </div>

                {/* Filter Badges Row */}
                <div className="flex items-center gap-2 mb-6 flex-wrap text-xs text-zinc-400">
                    <span className="text-[11px] font-semibold text-zinc-500 uppercase tracking-wide">Filters:</span>

                    <Dropdown
                        size="sm"
                        aria-label="Filter by status"
                        value={statusFilter}
                        onChange={setStatusFilter}
                        options={[
                            { value: "All", label: "Status: All" },
                            { value: "Updated", label: "🟢 Updated Only" },
                            { value: "Outdated", label: "🔴 Outdated Only" },
                        ]}
                    />

                    <Dropdown
                        size="sm"
                        aria-label="Filter by price"
                        value={priceFilter}
                        onChange={setPriceFilter}
                        options={[
                            { value: "All", label: "Price: All" },
                            { value: "Free", label: "Free (No Key)" },
                            { value: "KeySystem", label: "Free (Key System)" },
                            { value: "Paid", label: "Paid" },
                        ]}
                    />

                    <Dropdown
                        size="sm"
                        aria-label="Filter by detection"
                        value={detectionFilter}
                        onChange={setDetectionFilter}
                        options={[
                            { value: "All", label: "Detection: All" },
                            { value: "Undetected", label: "Undetected" },
                            { value: "Detected", label: "Detected" },
                        ]}
                    />

                    {filteredExploits.length > 0 && (
                        <span className="ml-auto text-xs text-zinc-500 font-sembold">
                            Found {filteredExploits.length} items
                        </span>
                    )}
                </div>

                {/* 3. Exploits List */}
                {loading ? (
                    <div className="space-y-3">
                        {[...Array(5)].map((_, i) => (
                            <div key={i} className="h-20 rounded-2xl bg-[#121417] border border-zinc-800 animate-pulse" />
                        ))}
                    </div>
                ) : filteredExploits.length === 0 ? (
                    <div className="rounded-2xl border border-zinc-800 bg-[#121417] p-12 text-center text-zinc-400">
                        No exploits found matching criteria.
                    </div>
                ) : (
                    <Stagger immediate step={popStep(filteredExploits.length)} delay={POP_ENTER_DELAY} className="space-y-3">
                        {filteredExploits.map((exploit) => {
                            const isWorking = exploit.updateStatus && !disabledMap[exploit.title]
                            const isExpanded = expandedCards[exploit.title] ?? false

                            return (
                                <motion.div
                                    key={exploit._id}
                                    variants={riseVariants}
                                    className="relative rounded-2xl border border-zinc-800/90 bg-[#121417] overflow-hidden shadow-lg transition-colors hover:border-zinc-700/90"
                                >
                                    {/* Left Status Bar Indicator (Fixed CSS, no scale/motion to eliminate flicker) */}
                                    <div
                                        className={`absolute left-0 top-0 bottom-0 w-1.5 z-10 ${isWorking ? "bg-[#10b981]" : "bg-[#ef4444]"}`}
                                    />

                                    {/* Collapsed Header Bar */}
                                    <div
                                        onClick={() => toggleExpand(exploit.title)}
                                        className="pl-5 pr-5 py-4 sm:pl-6 sm:pr-6 flex flex-col gap-2 cursor-pointer select-none group"
                                    >
                                        <div className="flex items-center justify-between gap-3 flex-wrap">
                                            <div className="flex items-center gap-2.5 flex-wrap">
                                                {/* Dots Icon */}
                                                <div className="text-zinc-500 group-hover:text-zinc-300 transition-colors p-1 -ml-1 flex items-center justify-center">
                                                    <MoreVertical className="w-4 h-4" />
                                                </div>

                                                {/* Title */}
                                                <h3 className="text-lg font-semibold text-white tracking-tight group-hover:text-emerald-400 transition-colors">
                                                    {exploit.title}
                                                </h3>

                                                {/* Version Badge */}
                                                {exploit.version && (
                                                    <span className="text-[11px] font-medium px-2.5 py-0.5 rounded-full bg-[#1e2025] text-zinc-300 border border-zinc-700/60 font-mono">
                                                        {exploit.version}
                                                    </span>
                                                )}

                                                {/* sUNC Tag */}
                                                {exploit.suncPercentage !== undefined && (
                                                    <span className="text-[11px] font-medium px-2.5 py-0.5 rounded-full bg-[#1e2025] text-zinc-300 border border-zinc-700/60">
                                                        s<span className="uppercase">UNC</span>
                                                    </span>
                                                )}

                                                {/* Price Badge */}
                                                {exploit.free ? (
                                                    exploit.keysystem ? (
                                                        <span className="text-xs font-medium px-3 py-1 rounded-full bg-amber-600/90 text-white shadow-sm">
                                                            Free (Key System)
                                                        </span>
                                                    ) : (
                                                        <span className="text-xs font-medium px-3 py-1 rounded-full bg-emerald-600 text-white shadow-sm">
                                                            Free
                                                        </span>
                                                    )
                                                ) : (
                                                    <span className="text-xs font-medium px-3 py-1 rounded-full bg-[#2563eb] text-white shadow-sm">
                                                        {exploit.cost || "$5.99 Weekly"}
                                                    </span>
                                                )}
                                            </div>

                                            {/* Status Pill Badge */}
                                            <div className="flex items-center gap-2">
                                                {isAdmin && (
                                                    <button
                                                        onClick={(e) => {
                                                            e.stopPropagation()
                                                            handleAdminToggle(exploit.title, !!disabledMap[exploit.title])
                                                        }}
                                                        className={`px-2.5 py-1 rounded-lg text-xs font-semibold flex items-center gap-1.5 border transition-all ${disabledMap[exploit.title]
                                                            ? "bg-red-950/60 border-red-800 text-red-300"
                                                            : "bg-emerald-950/60 border-emerald-800 text-emerald-300"
                                                            }`}
                                                    >
                                                        <Power className="w-3 h-3" />
                                                        {disabledMap[exploit.title] ? "Disabled" : "Enabled"}
                                                    </button>
                                                )}

                                                <div
                                                    className={`px-3.5 py-1.5 rounded-full text-xs font-medium tracking-wide flex items-center gap-1.5 shadow-md ${isWorking
                                                        ? "bg-[#22c55e] text-black"
                                                        : "bg-red-500/20 border border-red-500/40 text-red-400"
                                                        }`}
                                                >
                                                    {isWorking ? "Updated" : "Outdated"}
                                                </div>
                                            </div>
                                        </div>

                                        {/* Timestamp line */}
                                        <div className="text-xs text-zinc-400 flex items-center gap-2">
                                            <span>Last updated: {exploit.updatedDate || "07/29/2026 at 10:38 AM UTC"}</span>
                                        </div>
                                    </div>

                                    {/* Smooth CSS Grid Expand Container (Eliminates height calculation lag & flicker) */}
                                    <div
                                        className={`grid transition-[grid-template-rows,opacity] duration-300 ease-out border-t border-zinc-800/80 bg-[#0f1114] ${isExpanded ? "grid-rows-[1fr] opacity-100" : "grid-rows-[0fr] opacity-0"
                                            }`}
                                    >
                                        <div className="overflow-hidden">
                                            <div className="p-5 sm:p-6 space-y-4">
                                                {/* Callout Warning if applicable */}
                                                {exploit.clientmods && (
                                                    <div className="rounded-xl border border-purple-800/40 bg-[#1e1735]/80 p-3.5 text-xs text-purple-200 flex items-start gap-2.5 shadow-sm">
                                                        <Info className="w-4 h-4 text-purple-400 shrink-0 mt-0.5" />
                                                        <span>
                                                            This exploit bypasses client modification bans but potentially could cause bans in banwaves
                                                        </span>
                                                    </div>
                                                )}

                                                {/* Action Buttons Row */}
                                                <div className="flex items-center gap-2 flex-wrap">
                                                    {exploit.websitelink && (
                                                        <a
                                                            href={exploit.websitelink}
                                                            target="_blank"
                                                            rel="noopener noreferrer"
                                                            className="px-3.5 py-1.5 rounded-lg bg-zinc-800/80 hover:bg-zinc-700 border border-zinc-700/60 text-xs font-semibold text-zinc-200 hover:text-white transition-all flex items-center gap-1.5 hover:scale-105 active:scale-95"
                                                        >
                                                            <Globe className="w-3.5 h-3.5 text-zinc-400" /> Website
                                                        </a>
                                                    )}

                                                    {exploit.discordlink && (
                                                        <a
                                                            href={exploit.discordlink}
                                                            target="_blank"
                                                            rel="noopener noreferrer"
                                                            className="px-3.5 py-1.5 rounded-lg bg-zinc-800/80 hover:bg-zinc-700 border border-zinc-700/60 text-xs font-semibold text-zinc-200 hover:text-white transition-all flex items-center gap-1.5 hover:scale-105 active:scale-95"
                                                        >
                                                            <MessageSquare className="w-3.5 h-3.5 text-indigo-400" /> Discord
                                                        </a>
                                                    )}

                                                    {exploit.purchaselink ? (
                                                        <a
                                                            href={exploit.purchaselink}
                                                            target="_blank"
                                                            rel="noopener noreferrer"
                                                            className="px-3.5 py-1.5 rounded-lg bg-zinc-800/80 hover:bg-zinc-700 border border-zinc-700/60 text-xs font-semibold text-zinc-200 hover:text-white transition-all flex items-center gap-1.5 hover:scale-105 active:scale-95"
                                                        >
                                                            <ShoppingBag className="w-3.5 h-3.5 text-emerald-400" /> Purchase
                                                        </a>
                                                    ) : (
                                                        <a
                                                            href={exploit.websitelink || "#"}
                                                            target="_blank"
                                                            rel="noopener noreferrer"
                                                            className="px-3.5 py-1.5 rounded-lg bg-zinc-800/80 hover:bg-zinc-700 border border-zinc-700/60 text-xs font-semibold text-zinc-200 hover:text-white transition-all flex items-center gap-1.5 hover:scale-105 active:scale-95"
                                                        >
                                                            <Download className="w-3.5 h-3.5 text-sky-400" /> Download
                                                        </a>
                                                    )}
                                                </div>

                                                {/* Footer Tech Specs Line */}
                                                <div className="pt-3 border-t border-zinc-800/80 flex items-center gap-4 flex-wrap text-xs text-zinc-300 font-medium">
                                                    <div>
                                                        sUNC: <span className="font-medium text-white">{exploit.suncPercentage ?? 100}%</span>
                                                    </div>
                                                    <div>
                                                        UNC: <span className="font-medium text-white">{exploit.uncPercentage ?? 99}%</span>
                                                    </div>
                                                    <div className="flex items-center gap-1">
                                                        Decompiler: {exploit.decompiler ? <Check className="w-3.5 h-3.5 text-emerald-400 stroke-[3]" /> : <XCircle className="w-3.5 h-3.5 text-zinc-500" />}
                                                    </div>
                                                    <div className="flex items-center gap-1">
                                                        Multi-Instance: {exploit.multiInject ? <Check className="w-3.5 h-3.5 text-emerald-400 stroke-[3]" /> : <XCircle className="w-3.5 h-3.5 text-zinc-500" />}
                                                    </div>
                                                    <div className="flex items-center gap-1">
                                                        Raknet Library: {exploit.raknet !== false ? <Check className="w-3.5 h-3.5 text-emerald-400 stroke-[3]" /> : <XCircle className="w-3.5 h-3.5 text-zinc-500" />}
                                                    </div>
                                                </div>
                                            </div>
                                        </div>
                                    </div>
                                </motion.div>
                            )
                        })}
                    </Stagger>
                )}
            </main>
        </div>
    )
}
