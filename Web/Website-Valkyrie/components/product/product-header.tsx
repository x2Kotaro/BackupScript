"use client"

import { Stagger, StaggerItem } from "@/components/motion"

export function ProductHeader() {
  return (
    <Stagger className="text-left mb-8 space-y-2.5 max-w-5xl mx-auto" step={0.08} immediate>
      <StaggerItem as="h1" className="text-2xl sm:text-4xl font-bold tracking-tight text-white">
        หมวดหมู่ <span className="text-brand">สินค้า</span>
      </StaggerItem>
      <StaggerItem as="p" className="text-zinc-400 text-sm sm:text-base leading-relaxed font-normal">
        สคริปต์คุณภาพสำหรับเกมที่คุณเล่น ชำระเงินแล้วรับคีย์ได้ทันที ตลอด 24 ชั่วโมง
      </StaggerItem>
    </Stagger>
  )
}

