import type React from "react"
import type { Metadata } from "next"
import { ToastProvider } from "@/components/Toast";

export const metadata: Metadata = {
  title: "Topup - VALKYRIE HUB",
}

export default function ProductLayout({
  children,
}: {
  children: React.ReactNode
}) {
  return (
    <div className="product-layout">
      <ToastProvider>
        {children}
      </ToastProvider>
    </div>
  )
}