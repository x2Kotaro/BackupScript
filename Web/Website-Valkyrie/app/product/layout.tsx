import type React from "react"
import type { Metadata } from "next"

export const metadata: Metadata = {
  title: "Product - VALKYRIE HUB",
}

export default function ProductLayout({
  children,
}: {
  children: React.ReactNode
}) {
  return (
    <div className="product-layout">
      {children}
    </div>
  )
}