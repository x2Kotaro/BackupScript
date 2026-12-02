"use client"

import React, { useEffect, useRef, useState } from "react"

type Brand = { name: string; role: string; domain: string; href: string; logo: string; color: string; photo?: string }

const BRANDS: Brand[] = [
  { name: "Phoenix", role: "ผู้สร้าง", domain: "valkyriehub.net", href: "https://valkyriehub.net", logo: "/images/logo-valkyrie.png", color: "rgb(65 95 170)", photo: "/images/brands/phoenix.jpg" },
  { name: "Discord", role: "คอมมูนิตี้และเข้าสู่ระบบ", domain: "discord.com", href: "https://discord.com", logo: "/images/brands/discord.png", color: "rgb(90 103 242)" },
  { name: "Roblox", role: "แพลตฟอร์มเกม", domain: "roblox.com", href: "https://www.roblox.com", logo: "/images/brands/roblox.png", color: "rgb(52 58 72)" },
  { name: "Hostatom", role: "โดเมนและโฮสติ้ง", domain: "hostatom.com", href: "https://www.hostatom.com", logo: "/images/brands/hostatom.png", color: "rgb(30 47 138)" },
  { name: "TrueMoney", role: "ชำระเงิน", domain: "truemoney.com", href: "https://www.truemoney.com", logo: "/images/brands/truemoney.png", color: "rgb(255 122 0)" },
  { name: "PromptPay", role: "ชำระเงิน", domain: "bot.or.th", href: "https://www.bot.or.th", logo: "/images/brands/promptpay.svg", color: "rgb(27 63 115)" },
  { name: "Hosting Lotus", role: "คลาวด์โฮสติ้ง", domain: "hostinglotus.com", href: "https://www.hostinglotus.com", logo: "/images/brands/hostinglotus.png", color: "rgb(63 155 58)" },
]

type Stage = "wait" | "burst" | "drift"

const DRIFT_PX_PER_MS = 0.14

function BrandRow({ items, dir, stage }: { items: Brand[]; dir: 1 | -1; stage: Stage }) {
  const rowRef = useRef<HTMLDivElement>(null)
  const trackRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    const row = rowRef.current
    const track = trackRef.current
    if (stage !== "drift" || !row || !track) return

    let offset = 0
    let velocity = 0
    let last = performance.now()
    let frame = 0
    let visible = true
    let drag: { id: number; at: number; t: number; moved: number; held: boolean } | null = null

    const tick = (now: number) => {
      const dt = Math.min(64, now - last)
      last = now
      const half = track.scrollWidth / 2
      if (!drag) {
        offset += dir * DRIFT_PX_PER_MS * dt + velocity * dt
        velocity *= 0.94 ** (dt / 16)
        if (Math.abs(velocity) < 0.002) velocity = 0
      }
      offset = ((offset % half) + half) % half
      track.style.translate = `${(offset - half).toFixed(1)}px 0`
      frame = visible ? requestAnimationFrame(tick) : 0
    }
    const start = () => {
      if (!frame && visible) {
        last = performance.now()
        frame = requestAnimationFrame(tick)
      }
    }
    const io = new IntersectionObserver(([e]) => { visible = e.isIntersecting; start() })
    io.observe(row)

    const down = (e: PointerEvent) => {
      if (e.button !== 0) return
      drag = { id: e.pointerId, at: e.clientX, t: e.timeStamp, moved: 0, held: false }
      velocity = 0
    }
    const move = (e: PointerEvent) => {
      if (!drag || e.pointerId !== drag.id) return
      const dx = e.clientX - drag.at
      drag.at = e.clientX
      drag.moved += Math.abs(dx)
      if (!drag.held && drag.moved > 4) {
        drag.held = true
        row.setPointerCapture(e.pointerId)
        row.classList.add("is-dragging")
      }
      offset += dx
      velocity = dx / Math.max(8, e.timeStamp - drag.t)
      drag.t = e.timeStamp
    }
    const up = (e: PointerEvent) => {
      if (!drag || e.pointerId !== drag.id) return
      if (drag.held) {
        const block = (ev: Event) => { ev.preventDefault(); ev.stopPropagation() }
        row.addEventListener("click", block, { capture: true, once: true })
        setTimeout(() => row.removeEventListener("click", block, { capture: true }), 0)
        row.classList.remove("is-dragging")
      }
      if (e.timeStamp - drag.t > 80) velocity = 0
      drag = null
    }
    const noDrag = (e: Event) => e.preventDefault()

    row.addEventListener("pointerdown", down)
    row.addEventListener("pointermove", move)
    row.addEventListener("pointerup", up)
    row.addEventListener("pointercancel", up)
    row.addEventListener("dragstart", noDrag)
    start()
    return () => {
      cancelAnimationFrame(frame)
      io.disconnect()
      row.removeEventListener("pointerdown", down)
      row.removeEventListener("pointermove", move)
      row.removeEventListener("pointerup", up)
      row.removeEventListener("pointercancel", up)
      row.removeEventListener("dragstart", noDrag)
    }
  }, [stage, dir])

  return (
    <div ref={rowRef} className="pw-row">
      <div ref={trackRef} className="pw-track">
        {[0, 1].map((run) => (
          <ul key={run} className="pw-run" aria-hidden={run === 1 || undefined}>
            {[0, 1].flatMap((copy) =>
              items.map((b) => {
                const hidden = run > 0 || copy > 0
                return (
                  <li key={`${copy}-${b.name}`} aria-hidden={(run === 0 && copy > 0) || undefined}>
                    <a className="pw-card" href={b.href} target="_blank" rel="noopener noreferrer" tabIndex={hidden ? -1 : undefined} style={{ "--brand": b.color } as React.CSSProperties}>
                      {b.photo ? <img className="pw-photo" src={b.photo} alt="" loading="lazy" /> : <img className="pw-mark" src={b.logo} alt="" loading="lazy" />}
                      <span className="pw-logo"><img src={b.logo} alt="" width={52} height={52} loading="lazy" /></span>
                      <span className="pw-domain">{b.domain}</span>
                      <span className="pw-tag">
                        <span className="pw-name">{b.name}</span>
                        <span className="pw-role">{b.role}</span>
                      </span>
                    </a>
                  </li>
                )
              })
            )}
          </ul>
        ))}
      </div>
    </div>
  )
}

export function TrustedBrands() {
  const stripRef = useRef<HTMLDivElement>(null)
  const [stage, setStage] = useState<Stage>("wait")

  useEffect(() => {
    const strip = stripRef.current
    if (!strip) return
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
      strip.dataset.still = "true"
      return
    }
    let timer: ReturnType<typeof setTimeout> | undefined
    const io = new IntersectionObserver(([e]) => {
      if (!e.isIntersecting) return
      io.disconnect()
      const center = strip.clientWidth / 2
      let longest = 0
      strip.querySelectorAll<HTMLElement>(".pw-track").forEach((track) => {
        const base = -track.scrollWidth / 2
        track.querySelectorAll<HTMLElement>(".pw-card").forEach((card) => {
          const li = card.parentElement as HTMLElement
          const dx = center - (base + li.offsetLeft + li.offsetWidth / 2)
          const wait = Math.min(900, 0.45 * Math.abs(dx))
          card.style.setProperty("--dx", `${dx.toFixed(0)}px`)
          card.style.setProperty("--wait", `${wait.toFixed(0)}ms`)
          longest = Math.max(longest, wait)
        })
      })
      setStage("burst")
      timer = setTimeout(() => setStage("drift"), longest + 900)
    }, { threshold: 0.4 })
    io.observe(strip)
    return () => { io.disconnect(); clearTimeout(timer) }
  }, [])

  const half = Math.ceil(BRANDS.length / 2)
  return (
    <section className="pw" aria-labelledby="pw-title">
      <div className="relative z-10 text-center max-w-4xl mx-auto px-4 space-y-3">
        <h2 id="pw-title" className="text-3xl sm:text-5xl font-bold text-white tracking-tight flex flex-col items-center justify-center gap-1">
          <span>เบื้องหลัง</span>
          <span>VALKYRIE <span className="text-brand">HUB</span></span>
        </h2>
        <p className="text-sm sm:text-base text-zinc-400">เติมเงิน ล็อกอิน และเซิร์ฟเวอร์ ทำงานบนบริการเหล่านี้</p>
      </div>
      <div ref={stripRef} className={`pw-strip is-${stage}`}>
        <div className="pw-tilt">
          <BrandRow items={BRANDS.slice(0, half)} dir={1} stage={stage} />
          <BrandRow items={BRANDS.slice(half)} dir={-1} stage={stage} />
        </div>
      </div>
    </section>
  )
}
