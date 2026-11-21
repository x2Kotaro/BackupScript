"use client"

import React from "react"
import { Check, Copy, KeyRound, XCircle } from "lucide-react"

const TEXT = {
    en: {
        title: "Valkyrie Script",
        hint: "Tap a button to copy, then paste it into your executor.",
        copyScript: "Copy Script",
        copyKey: "Copy Key Only",
        copied: "Copied",
        failed: "Could not copy - press and hold the text below to copy it",
        expiredTitle: "Link Expired",
        expired: "This link works for 10 minutes. Press Get Script in Discord again for a new one.",
        keepSafe: "Do not share your license key with anyone.",
    },
    th: {
        title: "สคริปต์ Valkyrie",
        hint: "กดปุ่มเพื่อคัดลอก แล้วนำไปวางใน executor",
        copyScript: "คัดลอกสคริปต์",
        copyKey: "คัดลอกเฉพาะคีย์",
        copied: "คัดลอกแล้ว",
        failed: "คัดลอกไม่ได้ - กดค้างที่ข้อความด้านล่างเพื่อคัดลอกเอง",
        expiredTitle: "ลิงก์หมดอายุ",
        expired: "ลิงก์นี้ใช้ได้ 10 นาที กด Get Script ใน Discord อีกครั้งเพื่อรับลิงก์ใหม่",
        keepSafe: "ห้ามให้คีย์กับคนอื่น",
    },
}

/** Clipboard API first; the textarea fallback is for in-app browsers (Discord's) without it. */
async function copyText(text: string): Promise<boolean> {
    try {
        if (navigator.clipboard?.writeText) {
            await navigator.clipboard.writeText(text)
            return true
        }
    } catch { /* fall through */ }
    try {
        const area = document.createElement("textarea")
        area.value = text
        area.setAttribute("readonly", "")
        area.style.position = "fixed"
        area.style.opacity = "0"
        document.body.appendChild(area)
        area.select()
        area.setSelectionRange(0, text.length)
        const ok = document.execCommand("copy")
        document.body.removeChild(area)
        return ok
    } catch {
        return false
    }
}

export default function CopyPanel({
    language,
    token,
    script,
}: {
    language: "en" | "th"
    token: string | null
    script: string | null
}) {
    const t = TEXT[language]
    const [state, setState] = React.useState<{ which: "script" | "key"; ok: boolean } | null>(null)

    const copy = async (which: "script" | "key", text: string) => {
        setState({ which, ok: await copyText(text) })
    }

    return (
        <main className="min-h-screen bg-[var(--bg-background)] text-[var(--text-primary)] flex items-center justify-center px-4 py-10">
            <div className="w-full max-w-md rounded-2xl border border-[var(--border-color)] bg-[var(--bg-surface)] p-6 space-y-5">
                {!token || !script ? (
                    <div className="text-center space-y-3">
                        <XCircle className="w-10 h-10 mx-auto text-red-400" />
                        <h1 className="text-xl font-semibold">{t.expiredTitle}</h1>
                        <p className="text-sm text-[var(--text-secondary)]">{t.expired}</p>
                    </div>
                ) : (
                    <>
                        <div>
                            <h1 className="text-xl font-semibold">{t.title}</h1>
                            <p className="text-sm text-[var(--text-secondary)] mt-1">{t.hint}</p>
                        </div>

                        <button
                            onClick={() => copy("script", script)}
                            className="btn-bubble w-full flex items-center justify-center gap-2 py-4 text-base font-semibold"
                        >
                            {state?.which === "script" && state.ok ? <Check className="w-5 h-5" /> : <Copy className="w-5 h-5" />}
                            {state?.which === "script" && state.ok ? t.copied : t.copyScript}
                        </button>
                        <button
                            onClick={() => copy("key", token)}
                            className="btn-bubble w-full flex items-center justify-center gap-2 py-3 text-sm"
                        >
                            {state?.which === "key" && state.ok ? <Check className="w-4 h-4" /> : <KeyRound className="w-4 h-4" />}
                            {state?.which === "key" && state.ok ? t.copied : t.copyKey}
                        </button>

                        {state && !state.ok && <p className="text-xs text-amber-400">{t.failed}</p>}

                        <pre className="rounded-lg border border-[var(--border-color)] bg-[var(--bg-background)] p-3 text-xs whitespace-pre-wrap break-all select-all">
                            {script}
                        </pre>
                        <p className="text-xs text-[var(--text-secondary)]">{t.keepSafe}</p>
                    </>
                )}
            </div>
        </main>
    )
}
