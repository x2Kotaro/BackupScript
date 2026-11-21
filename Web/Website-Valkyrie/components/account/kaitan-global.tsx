"use client"

import React from "react"
import { Check, Crosshair, Dices, Hammer, Loader2, Monitor, RotateCcw, Settings2, Sparkles, Swords, Users, X } from "lucide-react"
import { swalConfirm } from "@/lib/swal"

/**
 * Global Settings for Kaitan (ไก่ตัน): one set of values per game that every
 * account of this owner running that game picks up on its next report (≤15 s)
 * and keeps in its own file.
 *
 * The server holds them in memory only, so the page keeps its own copy in
 * localStorage and sends it again whenever the server has an older one (or
 * none, after a restart). The newest `at` wins everywhere.
 */

interface AnimeZero {
    Slots: string[]
    Farm: { Height: number; Radius: number; Speed: number; Ultimate: "Boss" | "Always" | "Never"; CollectCash: boolean }
    Raid: { MinLevel: number; MaxWait: number }
    Trait: { Keep: string[] }
    Summon: { SpinBatch: number }
    Craft: { Enabled: boolean; Farm: boolean; Head: boolean; Face: boolean; Neck: boolean; Back: boolean }
    Performance: { Boost: boolean; WhiteScreen: boolean; FpsCap: number }
    HideName: boolean
}

type GearSlot = "Head" | "Face" | "Neck" | "Back"

// same as lib/kaitan-settings.ts ANIME_ZERO_DEFAULTS (= the script's own defaults)
const DEFAULTS: AnimeZero = {
    Slots: ["Cursed King", "Sung Jinwoo", "Hu Tao", "LYTH", "Frieren", "Ye Shunguang"],
    Farm: { Height: 5, Radius: 8, Speed: 10, Ultimate: "Boss", CollectCash: false },
    Raid: { MinLevel: 40, MaxWait: 60 },
    Trait: { Keep: ["Supernova", "Deadeye", "Ferocity"] },
    Summon: { SpinBatch: 10 },
    Craft: { Enabled: true, Farm: true, Head: true, Face: true, Neck: true, Back: true },
    Performance: { Boost: true, WhiteScreen: true, FpsCap: 30 },
    HideName: true,
}

// best piece of each slot as the script picks it (highest tier, then Damage %) - accessoryConfig 2026-10-11
const GEAR: [GearSlot, string, string][] = [
    ["Head", "หัว", "Blast Archer Crown · Tier 4 · Damage +20%"],
    ["Face", "หน้า", "Panther Hollow Mask · Tier 2 · Damage +12%"],
    ["Neck", "คอ", "Capsule Scarf · Tier 1 · Damage +4%"],
    ["Back", "หลัง", "Blast Archer Wings · Tier 4 · Damage +16% HP +14%"],
]

const SLOT_HINTS = [
    "สุ่ม Lucky Spin จนได้ (ใส่ได้หลายตัวคั่นด้วย | เช่น Cursed King|Mythic)",
    "ตัวจาก Raid: Sung Jinwoo = Shadow Gate",
    "ตัวจาก Raid: Hu Tao = Spirit's Bathtub",
    "ช่วงจบเกม: Normal Spin หา (LYTH = Zenless ใดก็ได้)",
    "ตัวจาก Trials: Frieren = ผ่าน Room 125",
    "ตัวจาก Trials: Ye Shunguang = ผ่าน Room 325",
]
// the game has 15 character slots (update 3) - same as MAX_SLOTS in lib/kaitan-settings.ts
const MAX_SLOTS = 15
const SLOT_OPTIONS = [
    "Cursed King", "Divine Emperor", "Mochi Commander", "Lights of Divinity", "Dragon Eclipse",
    "Immortal Sovereign", "Sung Jinwoo", "Hu Tao", "Frieren", "Ye Shunguang", "Cataclysm", "Mythic", "Arcane", "LYTH",
]
const TRAITS = ["Supernova", "Deadeye", "Ferocity", "Sniper", "Hunter"]
const STORAGE_KEY = "kaitan-global:anime-zero"

function readLocal(): { values: AnimeZero; at: number } | null {
    try {
        const raw = window.localStorage.getItem(STORAGE_KEY)
        const data = raw ? JSON.parse(raw) : null
        return data && typeof data.at === "number" && data.values ? data : null
    } catch {
        return null
    }
}

function writeLocal(values: AnimeZero, at: number) {
    try {
        window.localStorage.setItem(STORAGE_KEY, JSON.stringify({ values, at }))
    } catch {
        // private window / blocked storage: the server copy still works until a restart
    }
}

async function push(values: AnimeZero, at: number): Promise<{ values: AnimeZero; at: number } | null> {
    const res = await fetch("/api/kaitan/global", {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ game: "anime-zero", values, at }),
    })
    if (!res.ok) return null
    const data = await res.json()
    return data?.settings ?? null
}

export function KaitanGlobalSettings() {
    const [open, setOpen] = React.useState(false)
    const [pageIndex, setPageIndex] = React.useState(0)
    const [values, setValues] = React.useState<AnimeZero>(DEFAULTS)
    const [savedAt, setSavedAt] = React.useState<number>(0)
    const [dirty, setDirty] = React.useState(false)
    const [saving, setSaving] = React.useState(false)
    const [error, setError] = React.useState<string | null>(null)

    // load: server copy vs our own, newest wins; re-seed the server when ours is newer
    React.useEffect(() => {
        let cancelled = false
        ;(async () => {
            const local = readLocal()
            let server: { values: AnimeZero; at: number } | null = null
            try {
                const res = await fetch("/api/kaitan/global?game=anime-zero")
                if (res.ok) server = (await res.json())?.settings ?? null
            } catch {
                // offline: show the local copy
            }
            let best = server
            if (local && (!server || local.at > server.at)) {
                best = local
                try {
                    best = (await push(local.values, local.at)) ?? local
                } catch {
                    best = local
                }
            }
            if (cancelled || !best) return
            setValues(withDefaults(best.values))
            setSavedAt(best.at)
            writeLocal(best.values, best.at)
        })()
        return () => {
            cancelled = true
        }
    }, [])

    const update = (fn: (v: AnimeZero) => AnimeZero) => {
        setValues((v) => fn(structuredClone(v)))
        setDirty(true)
        setError(null)
    }

    const save = async () => {
        setSaving(true)
        setError(null)
        const at = Date.now()
        try {
            const stored = await push(values, at)
            if (!stored) throw new Error()
            setValues(withDefaults(stored.values))
            setSavedAt(stored.at)
            writeLocal(stored.values, stored.at)
            setDirty(false)
        } catch {
            setError("บันทึกไม่สำเร็จ ลองใหม่อีกครั้ง")
        } finally {
            setSaving(false)
        }
    }

    const reset = () => update(() => structuredClone(DEFAULTS))

    const close = React.useCallback(async () => {
        if (dirty && !(await swalConfirm({ title: "ยังไม่ได้บันทึก", text: "ปิดแล้วค่าที่แก้จะหายไป", danger: true, confirmText: "ปิดเลย" }))) return
        if (dirty) {
            const local = readLocal()
            setValues(local ? withDefaults(local.values) : DEFAULTS)
            setDirty(false)
        }
        setError(null)
        setOpen(false)
    }, [dirty])

    React.useEffect(() => {
        if (!open) return
        const onKey = (event: KeyboardEvent) => event.key === "Escape" && close()
        window.addEventListener("keydown", onKey)
        return () => window.removeEventListener("keydown", onKey)
    }, [open, close])

    const savedText = savedAt > 0
        ? `บันทึกล่าสุด ${new Date(savedAt).toLocaleString("th-TH", { hour: "2-digit", minute: "2-digit", day: "2-digit", month: "short" })}`
        : "ยังใช้ค่าเริ่มต้นของสคริปต์"

    const pages: { name: string; icon: React.ReactNode; sections: { name: string; hint?: string; rows: React.ReactNode[] }[] }[] = [
        {
            name: "ตัวละคร",
            icon: <Users className="w-4 h-4 shrink-0" />,
            sections: [{
                name: "ตัวละครแต่ละช่อง",
                hint: "ชื่อตัว / id / ระดับ (Mythic = Mythic ขึ้นไป) · ว่าง = ไม่ยุ่งช่องนั้น",
                rows: [
                    ...values.Slots.map((slot, index) => (
                        <Row key={index} name={`Slot ${index + 1}`} desc={SLOT_HINTS[index]}>
                            <input
                                list="kaitan-slot-options"
                                value={slot}
                                maxLength={60}
                                onChange={(e) => update((v) => { v.Slots[index] = e.target.value; return v })}
                                className="w-40 sm:w-48 bg-white/5 border border-white/10 rounded-md text-xs px-2.5 py-1.5 outline-none focus:border-white/30"
                            />
                        </Row>
                    )),
                    <Row key="count" name="จำนวนช่อง" desc={`สคริปต์ปลดล็อกช่องเฉพาะที่ตั้งไว้ (สูงสุด ${MAX_SLOTS})`}>
                        <div className="flex items-center gap-1.5">
                            <button
                                type="button"
                                disabled={values.Slots.length <= 1}
                                onClick={() => update((v) => { v.Slots.pop(); return v })}
                                className="px-2.5 py-1 rounded-md border border-white/10 text-xs disabled:opacity-40 hover:bg-white/5"
                            >
                                ลบช่อง
                            </button>
                            <button
                                type="button"
                                disabled={values.Slots.length >= MAX_SLOTS}
                                onClick={() => update((v) => { v.Slots.push(""); return v })}
                                className="px-2.5 py-1 rounded-md border border-white/10 text-xs disabled:opacity-40 hover:bg-white/5"
                            >
                                เพิ่มช่อง
                            </button>
                        </div>
                    </Row>,
                ],
            }],
        },
        {
            name: "การฟาร์ม",
            icon: <Crosshair className="w-4 h-4 shrink-0" />,
            sections: [
                {
                    name: "Orbit",
                    hint: "วนรอบเป้าหมาย",
                    rows: [
                        <Row key="h" name="Orbit Height" desc="ความสูงเหนือเป้าหมาย">
                            <NumberField value={values.Farm.Height} min={0} max={25} onChange={(n) => update((v) => { v.Farm.Height = n; return v })} />
                        </Row>,
                        <Row key="r" name="Radius" desc="รัศมีวง">
                            <NumberField value={values.Farm.Radius} min={0} max={25} onChange={(n) => update((v) => { v.Farm.Radius = n; return v })} />
                        </Row>,
                        <Row key="s" name="Speed" desc="ความเร็ววน">
                            <NumberField value={values.Farm.Speed} min={0} max={50} onChange={(n) => update((v) => { v.Farm.Speed = n; return v })} />
                        </Row>,
                    ],
                },
                {
                    name: "การต่อสู้",
                    rows: [
                        <Row key="u" name="อัลติ" desc="ใช้ท่าอัลติเมื่อไหร่">
                            <Choice value={values.Farm.Ultimate}
                                options={[["Boss", "เฉพาะบอส"], ["Always", "ทุกครั้ง"], ["Never", "ไม่ใช้"]]}
                                onChange={(o) => update((v) => { v.Farm.Ultimate = o as AnimeZero["Farm"]["Ultimate"]; return v })} />
                        </Row>,
                        <Row key="c" name="เดินเก็บเงินที่ตก" desc="ปิด = ไปต่อเลยไม่แวะเก็บ">
                            <Switch on={values.Farm.CollectCash} onClick={() => update((v) => { v.Farm.CollectCash = !v.Farm.CollectCash; return v })} />
                        </Row>,
                    ],
                },
            ],
        },
        {
            name: "Raid",
            icon: <Swords className="w-4 h-4 shrink-0" />,
            sections: [{
                name: "เข้า Raid",
                hint: "เข้า raid เมื่อตัวหลักถึงเลเวลขั้นต่ำ และ evo ultimate แล้ว (หรือถึงเลเวลที่ไม่รอ evo)",
                rows: [
                    <Row key="m" name="เลเวลขั้นต่ำ">
                        <NumberField value={values.Raid.MinLevel} min={0} max={110} onChange={(n) => update((v) => { v.Raid.MinLevel = n; return v })} />
                    </Row>,
                    <Row key="w" name="ไม่รอ evo ถ้าถึงเลเวล">
                        <NumberField value={values.Raid.MaxWait} min={0} max={110} onChange={(n) => update((v) => { v.Raid.MaxWait = n; return v })} />
                    </Row>,
                ],
            }],
        },
        {
            name: "Trait",
            icon: <Sparkles className="w-4 h-4 shrink-0" />,
            sections: [{
                name: "Trait ที่เก็บไว้",
                hint: "สุ่ม trait จนได้ตัวที่เปิดไว้ (ตัวหลักก่อน)",
                rows: TRAITS.map((name) => {
                    const on = values.Trait.Keep.includes(name)
                    return (
                        <Row key={name} name={name}>
                            <Switch on={on} onClick={() => update((v) => {
                                v.Trait.Keep = on ? v.Trait.Keep.filter((t) => t !== name) : [...v.Trait.Keep, name]
                                return v
                            })} />
                        </Row>
                    )
                }),
            }],
        },
        {
            name: "Gear",
            icon: <Hammer className="w-4 h-4 shrink-0" />,
            sections: [
                {
                    name: "คราฟ Gear อัตโนมัติ",
                    hint: "คราฟชิ้น tier สูงสุดของแต่ละช่องแล้วใส่ให้เอง · ไม่ใช้วัตถุดิบที่ยังต้องเก็บไว้ evolve / Igris",
                    rows: [
                        <Row key="e" name="คราฟอัตโนมัติ">
                            <Switch on={values.Craft.Enabled} onClick={() => update((v) => { v.Craft.Enabled = !v.Craft.Enabled; return v })} />
                        </Row>,
                        <Row key="f" name="ไปฟาร์มวัตถุดิบที่ขาด" desc="หลัง evolve / Igris ครบแล้ว จะเลือกด่าน Story ที่ดรอปของที่ขาดให้เอง">
                            <Switch on={values.Craft.Farm} onClick={() => update((v) => { v.Craft.Farm = !v.Craft.Farm; return v })} />
                        </Row>,
                    ],
                },
                {
                    name: "ช่องที่คราฟ",
                    rows: GEAR.map(([slot, label, best]) => (
                        <Row key={slot} name={`${label} (${slot})`} desc={best}>
                            <Switch on={values.Craft[slot]} onClick={() => update((v) => { v.Craft[slot] = !v.Craft[slot]; return v })} />
                        </Row>
                    )),
                },
            ],
        },
        {
            name: "หน้าจอ",
            icon: <Monitor className="w-4 h-4 shrink-0" />,
            sections: [
                {
                    name: "ประสิทธิภาพ",
                    hint: "ใช้ตอนฟาร์มเท่านั้น · ให้เครื่องเบาที่สุดเวลาเปิดหลายบัญชี",
                    rows: [
                        <Row key="w" name="White Screen" desc="ไม่วาดฉาก 3D (UI และเมาส์ของเกมยังเห็นตามปกติ)">
                            <Switch on={values.Performance.WhiteScreen} onClick={() => update((v) => { v.Performance.WhiteScreen = !v.Performance.WhiteScreen; return v })} />
                        </Row>,
                        <Row key="b" name="FPS Boost" desc="กราฟิกต่ำสุด ปิดเงา/เอฟเฟกต์/texture · ปิดแล้วมีผลตอนเข้าด่าน/lobby ครั้งถัดไป">
                            <Switch on={values.Performance.Boost} onClick={() => update((v) => { v.Performance.Boost = !v.Performance.Boost; return v })} />
                        </Row>,
                        <Row key="f" name="จำกัด FPS" desc="0 = ไม่จำกัด">
                            <NumberField value={values.Performance.FpsCap} min={0} max={240} onChange={(n) => update((v) => { v.Performance.FpsCap = Math.round(n); return v })} />
                        </Row>,
                    ],
                },
                {
                    name: "ความเป็นส่วนตัว",
                    rows: [
                        <Row key="h" name="ซ่อนชื่อ" desc="แสดงเป็น Valkyrie On Top บนจอ (panel, UI ของเกม) และปิดรายชื่อผู้เล่น · คนอื่นในเซิร์ฟยังเห็นชื่อจริง">
                            <Switch on={values.HideName} onClick={() => update((v) => { v.HideName = !v.HideName; return v })} />
                        </Row>,
                    ],
                },
            ],
        },
        {
            name: "สุ่ม",
            icon: <Dices className="w-4 h-4 shrink-0" />,
            sections: [{
                name: "Lucky Spin",
                rows: [
                    <Row key="b" name="สปินต่อรอบ" desc="ตอนยังไม่ได้ตัวช่อง 1: กลับ lobby มาสุ่มเมื่อมีสปิน (รวมเพชร/100) ถึงจำนวนนี้">
                        <NumberField value={values.Summon.SpinBatch} min={1} max={100} onChange={(n) => update((v) => { v.Summon.SpinBatch = n; return v })} />
                    </Row>,
                ],
            }],
        },
    ]
    const page = pages[Math.min(pageIndex, pages.length - 1)]

    return (
        <>
            <div className="ac-card p-5 flex flex-col sm:flex-row sm:items-center gap-4">
                <div className="w-10 h-10 rounded-lg bg-white/[0.06] flex items-center justify-center shrink-0">
                    <Settings2 className="w-5 h-5" />
                </div>
                <div className="flex-1 min-w-0">
                    <div className="text-sm">ตั้งค่า Global · Anime Zero</div>
                    <p className="text-xs text-[var(--ac-muted)] mt-0.5">
                        ทุกบัญชีไก่ตันของ Anime Zero ใช้ค่านี้ (รับภายใน ~15 วิ) · {savedText}
                    </p>
                </div>
                <button
                    onClick={() => setOpen(true)}
                    className="px-4 py-2 rounded-lg text-xs btn-brand cursor-pointer shrink-0"
                >
                    เปิดตั้งค่า Global
                </button>
            </div>

            {open && (
                <div className="fixed inset-0 z-50 flex items-center justify-center p-3 sm:p-6" role="dialog" aria-modal="true">
                    <div className="absolute inset-0 bg-black/70 backdrop-blur-sm" onClick={close} />

                    <div className="relative w-full max-w-4xl h-[min(86vh,640px)] rounded-xl border border-white/10 bg-[#0c0d10] shadow-2xl flex flex-col overflow-hidden">
                        <div className="flex items-center gap-3 px-4 h-12 border-b border-white/10 shrink-0">
                            <Settings2 className="w-4 h-4 text-white/70" />
                            <div className="min-w-0 flex-1">
                                <div className="text-sm truncate">ตั้งค่า Global · Anime Zero</div>
                                <div className="text-[10px] text-[var(--ac-muted)] truncate">
                                    ใช้กับทุกบัญชีไก่ตันของเกมนี้ · {savedText}
                                </div>
                            </div>
                            <button onClick={close} className="p-1.5 rounded-md hover:bg-white/10 transition-colors cursor-pointer" aria-label="ปิด">
                                <X className="w-4 h-4" />
                            </button>
                        </div>

                        <datalist id="kaitan-slot-options">
                            {SLOT_OPTIONS.map((name) => <option key={name} value={name} />)}
                        </datalist>

                        <div className="flex flex-1 min-h-0">
                            <nav className="w-44 sm:w-52 shrink-0 border-r border-white/10 overflow-y-auto py-3 hidden sm:block">
                                {pages.map((p, index) => (
                                    <button
                                        key={p.name}
                                        onClick={() => setPageIndex(index)}
                                        className={`w-full flex items-center gap-2.5 px-4 py-2 text-left text-[13px] transition-colors cursor-pointer ${
                                            index === pageIndex ? "bg-white/10 text-white" : "text-white/60 hover:text-white hover:bg-white/5"
                                        }`}
                                    >
                                        {p.icon}
                                        <span className="flex-1 truncate">{p.name}</span>
                                    </button>
                                ))}
                            </nav>

                            <div className="flex-1 min-w-0 flex flex-col">
                                <div className="sm:hidden px-4 py-2.5 border-b border-white/10 shrink-0">
                                    <select
                                        value={pageIndex}
                                        onChange={(event) => setPageIndex(Number(event.target.value))}
                                        className="w-full bg-white/5 border border-white/10 rounded-md text-xs px-2 py-1.5"
                                    >
                                        {pages.map((p, index) => <option key={p.name} value={index}>{p.name}</option>)}
                                    </select>
                                </div>

                                <div className="flex-1 overflow-y-auto p-4 space-y-4">
                                    {page.sections.map((section) => (
                                        <section key={section.name} className="rounded-lg border border-white/10 bg-white/[0.02]">
                                            <header className="px-3.5 py-2.5 border-b border-white/10">
                                                <div className="text-[13px]">{section.name}</div>
                                                {section.hint && <div className="text-[11px] text-[var(--ac-muted)] mt-0.5">{section.hint}</div>}
                                            </header>
                                            <ul className="divide-y divide-white/[0.06]">
                                                {section.rows.map((row, index) => <li key={index} className="px-3.5 py-2.5">{row}</li>)}
                                            </ul>
                                        </section>
                                    ))}
                                </div>

                                <div className="flex items-center justify-between gap-3 px-4 py-3 border-t border-white/10 shrink-0">
                                    <button onClick={reset}
                                        className="flex items-center gap-2 px-3 py-1.5 rounded-md text-xs text-[var(--ac-dim)] hover:text-white cursor-pointer">
                                        <RotateCcw className="w-3.5 h-3.5" /> ค่าเริ่มต้น
                                    </button>
                                    <div className="flex items-center gap-3">
                                        {error && <span className="text-[11px] text-rose-300">{error}</span>}
                                        {!dirty && savedAt > 0 && !error && (
                                            <span className="flex items-center gap-1 text-[11px] text-[var(--ac-muted)]"><Check className="w-3 h-3" /> บันทึกแล้ว</span>
                                        )}
                                        <button onClick={save} disabled={saving || !dirty}
                                            className="btn-brand flex items-center gap-2 px-4 py-1.5 rounded-md text-xs disabled:opacity-40 cursor-pointer disabled:cursor-default">
                                            {saving && <Loader2 className="w-3.5 h-3.5 animate-spin" />}
                                            บันทึกให้ทุกบัญชี
                                        </button>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            )}
        </>
    )
}

// a copy saved before a section existed still gets that section's defaults
function withDefaults(values: Partial<AnimeZero>): AnimeZero {
    return {
        ...DEFAULTS,
        ...values,
        Craft: { ...DEFAULTS.Craft, ...(values.Craft ?? {}) },
        Performance: { ...DEFAULTS.Performance, ...(values.Performance ?? {}) },
    }
}

function Row({ name, desc, children }: { name: string; desc?: string; children: React.ReactNode }) {
    return (
        <div className="flex items-center gap-4">
            <div className="flex-1 min-w-0">
                <div className="text-[13px] text-white/85">{name}</div>
                {desc && <div className="text-[11px] text-[var(--ac-muted)] leading-snug mt-0.5">{desc}</div>}
            </div>
            <div className="shrink-0">{children}</div>
        </div>
    )
}

function NumberField({ value, min, max, onChange }: { value: number; min: number; max: number; onChange: (n: number) => void }) {
    return (
        <input
            type="number"
            value={value}
            min={min}
            max={max}
            onChange={(e) => {
                const n = Number(e.target.value)
                if (Number.isFinite(n)) onChange(Math.min(max, Math.max(min, n)))
            }}
            className="w-20 bg-white/5 border border-white/10 rounded-md text-xs tabular-nums px-2.5 py-1.5 outline-none focus:border-white/30"
        />
    )
}

function Choice({ value, options, onChange }: { value: string; options: [string, string][]; onChange: (v: string) => void }) {
    return (
        <div className="flex items-center rounded-md overflow-hidden border border-white/10">
            {options.map(([key, text]) => (
                <button key={key} onClick={() => onChange(key)}
                    className={`px-2.5 py-1 text-[11px] border-r border-white/10 last:border-r-0 cursor-pointer ${value === key ? "bg-[#23afdc] text-white" : "text-white/60 hover:text-white"}`}>
                    {text}
                </button>
            ))}
        </div>
    )
}

function Switch({ on, onClick }: { on: boolean; onClick: () => void }) {
    return (
        <button onClick={onClick} role="switch" aria-checked={on}
            className={`w-9 h-5 rounded-full p-0.5 transition-colors cursor-pointer ${on ? "bg-[#23afdc]" : "bg-white/15"}`}>
            <span className={`block w-4 h-4 rounded-full transition-transform ${on ? "translate-x-4 bg-white" : "bg-white/70"}`} />
        </button>
    )
}
