"use client"

import { useEffect } from "react"

// A rebuild replaces dist/static wholesale, so any tab still holding HTML from
// the previous build requests chunk filenames that no longer exist. Next has no
// recovery for that: the failed import rejects, React stops rendering, and the
// page goes blank with nothing but a console error. Reloading picks up the
// current HTML. The timestamp is a loop guard — if a chunk is genuinely missing
// from the build, the page reloads once a minute at worst instead of spinning.
const KEY = "chunk-reload-at"
const COOLDOWN_MS = 60_000

const CHUNK_ERROR =
  /ChunkLoadError|Loading chunk \S+ failed|Failed to load chunk|error loading dynamically imported module/i

function isChunkError(value: unknown) {
  if (!value) return false
  const text = value instanceof Error ? `${value.name}: ${value.message}` : String(value)
  return CHUNK_ERROR.test(text)
}

function recover() {
  try {
    const last = Number(sessionStorage.getItem(KEY) ?? 0)
    if (Date.now() - last < COOLDOWN_MS) return
    sessionStorage.setItem(KEY, String(Date.now()))
  } catch {
    // Private mode / storage disabled: reloading once is still better than a
    // blank page, and without storage there is no loop guard to consult.
  }
  window.location.reload()
}

export function ChunkErrorReload() {
  useEffect(() => {
    const onRejection = (event: PromiseRejectionEvent) => {
      if (isChunkError(event.reason)) recover()
    }
    const onError = (event: ErrorEvent) => {
      if (isChunkError(event.error ?? event.message)) recover()
    }

    window.addEventListener("unhandledrejection", onRejection)
    window.addEventListener("error", onError)
    return () => {
      window.removeEventListener("unhandledrejection", onRejection)
      window.removeEventListener("error", onError)
    }
  }, [])

  return null
}
