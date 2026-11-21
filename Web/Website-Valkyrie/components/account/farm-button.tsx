"use client"

import { Loader2, Play, Square } from "lucide-react"

/** Start / stop farming on a Kaitan account (the script waits for this before it does anything). */
export function FarmButton({ farming, sending, onClick }: { farming: boolean; sending: boolean; onClick: () => void }) {
    return (
        <button
            onClick={onClick}
            disabled={sending}
            title={farming ? "หยุดฟาร์ม (กลับ lobby แล้วรอสั่งการ)" : "เริ่มฟาร์ม"}
            className={`flex items-center gap-1 px-3 py-2 rounded-lg text-xs transition-colors cursor-pointer shrink-0 disabled:opacity-60 disabled:cursor-default ${farming
                ? "bg-white/5 border border-[var(--ac-line)] hover:bg-white/10"
                : "btn-brand"
                }`}
        >
            {sending ? (
                <Loader2 className="w-3.5 h-3.5 animate-spin" />
            ) : farming ? (
                <Square className="w-3 h-3" />
            ) : (
                <Play className="w-3.5 h-3.5" />
            )}
            {sending ? "กำลังส่ง" : farming ? "หยุด" : "เริ่มฟาร์ม"}
        </button>
    )
}
