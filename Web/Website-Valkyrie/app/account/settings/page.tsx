"use client"

import React from "react"
import { Bell, Check, Copy, Eye, EyeOff, Info, Key, Loader2, Send } from "lucide-react"
import { AccountShell } from "@/components/account/shell"
import { Section } from "@/components/account/bits"

const WEBHOOK_STORAGE_KEY = "valkyrie.kaitan.webhook"

export default function AccountSettingsPage() {
    const [apiKey, setApiKey] = React.useState("")
    const [loading, setLoading] = React.useState(true)
    const [testing, setTesting] = React.useState(false)
    const [revealed, setRevealed] = React.useState(false)
    const [copied, setCopied] = React.useState<string | null>(null)
    const [message, setMessage] = React.useState<{ kind: "ok" | "error"; text: string } | null>(null)
    const [webhookUrl, setWebhookUrl] = React.useState("")
    const [origin, setOrigin] = React.useState("https://your-site")

    React.useEffect(() => {
        setOrigin(window.location.origin)

        try {
            setWebhookUrl(localStorage.getItem(WEBHOOK_STORAGE_KEY) ?? "")
        } catch {

        }

        fetch("/api/kaitan/settings")
            .then((res) => (res.ok ? res.json() : null))
            .then((data) => data?.apiKey && setApiKey(data.apiKey))
            .finally(() => setLoading(false))
    }, [])

    const rememberWebhook = (value: string) => {
        setWebhookUrl(value)

        try {
            if (value.trim() === "") localStorage.removeItem(WEBHOOK_STORAGE_KEY)
            else localStorage.setItem(WEBHOOK_STORAGE_KEY, value.trim())
        } catch {
            // nothing to do; the value still works for this visit
        }
    }

    const flash = (kind: "ok" | "error", text: string) => {
        setMessage({ kind, text })
        setTimeout(() => setMessage(null), 4000)
    }

    const copy = (text: string, tag: string) => {
        navigator.clipboard.writeText(text)
        setCopied(tag)
        setTimeout(() => setCopied(null), 1500)
    }

    const test = async () => {
        setTesting(true)

        try {
            const res = await fetch("/api/kaitan/settings", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ action: "test", webhookUrl }),
            })

            const data = await res.json()

            flash(res.ok ? "ok" : "error", res.ok ? "ส่งข้อความทดสอบแล้ว เช็คใน Discord" : data?.error ?? "ส่งไม่สำเร็จ")
        } finally {
            setTesting(false)
        }
    }

    const config = (masked: boolean) => `Web = {
    Url   = "${origin}/api/kaitan/report",
    Key   = "",
    Every = 15,
    Idle  = 60,
},

Discord = {
    Webhook    = "${webhookUrl.trim() === "" ? "" : masked && !revealed ? "•".repeat(20) : webhookUrl.trim()}",
    Milestones = { 25, 50, 75, 100 },
},`

    return (
        <AccountShell title="ตั้งค่า" subtitle="API Key และการแจ้งเตือน">
            {loading ? (
                <div className="flex items-center justify-center py-24 text-[var(--ac-muted)]">
                    <Loader2 className="w-5 h-5 animate-spin" />
                </div>
            ) : (
                <div className="space-y-6 max-w-3xl">
                    {message && (
                        <div
                            className={`ac-card px-4 py-3 text-sm ${message.kind === "ok" ? "border-white/30" : "border-white/30 border-dashed"
                                }`}
                        >
                            {message.text}
                        </div>
                    )}

                    {/* ── notifications ── */}
                    <Section
                        title="แจ้งเตือน Discord"
                        hint="สคริปต์ส่งเองเมื่อผ่านและตอนทำครบทุกเป้าหมาย"
                    >
                        <div className="py-2 space-y-5">
                            <div>
                                <label className="flex items-center gap-2 text-xs text-[var(--ac-dim)] mb-2">
                                    <Bell className="w-3.5 h-3.5" />
                                    Discord Webhook URL
                                </label>
                                <input
                                    value={webhookUrl}
                                    onChange={(e) => rememberWebhook(e.target.value)}
                                    placeholder="https://discord.com/api/webhooks/..."
                                    className="w-full px-3 py-2 rounded-lg text-xs bg-black/40 border border-[var(--ac-line)] outline-none focus:border-white/40 transition-colors"
                                />
                                <p className="mt-2 text-[11px] text-[var(--ac-muted)]">
                                    Discord: Server Settings → Integrations → Webhooks → New Webhook → Copy Webhook URL
                                </p>
                            </div>

                            <button
                                onClick={test}
                                disabled={testing || webhookUrl.trim() === ""}
                                className="flex items-center gap-2 px-4 py-2 rounded-lg text-xs bg-white/5 border border-[var(--ac-line)] hover:bg-white/10 transition-colors cursor-pointer disabled:opacity-40"
                            >
                                {testing ? <Loader2 className="w-3.5 h-3.5 animate-spin" /> : <Send className="w-3.5 h-3.5" />}
                                ทดสอบส่ง
                            </button>
                        </div>
                    </Section>
                </div>
            )}
        </AccountShell>
    )
}
