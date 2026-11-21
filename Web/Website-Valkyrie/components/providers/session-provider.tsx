"use client"

import { SessionProvider as NextAuthSessionProvider, useSession, signOut } from "next-auth/react"
import { ReactNode, useEffect } from "react"
import { useRouter, usePathname } from "next/navigation"

interface Props {
  children: ReactNode
}

/**
 * SessionGuard handles the "Single Session" logic on the client side.
 * It listens to the session status and ensures that if the server invalidates 
 * the session (due to a double login), the client responds by signing out.
 */
function SessionGuard({ children }: { children: ReactNode }) {
  const { data: session, status } = useSession()
  const pathname = usePathname()
  const router = useRouter()

  useEffect(() => {
    // If we are on a protected route and the session becomes unauthenticated,
    // it likely means we were kicked by a newer login.
    const protectedPaths = ['/admin', '/dashboard', '/profile', '/settings']
    const isProtected = protectedPaths.some(path => pathname.startsWith(path))

    if (status === "unauthenticated" && isProtected) {
      // Small delay to ensure state is settled
      const timer = setTimeout(() => {
        router.replace('/')
      }, 500)
      return () => clearTimeout(timer)
    }
  }, [status, pathname, router])

  return <>{children}</>
}

export function SessionProvider({ children }: Props) {
  return (
    // refetchInterval is in seconds: every open tab hits /api/auth/session on
    // this cadence, and that endpoint can never be cached (it is per-cookie), so
    // every poll is an origin request. 15s meant 240 uncacheable hits per tab per
    // hour purely to notice a kick; 5 minutes keeps single-session enforcement
    // while cutting that by 20x. refetchOnWindowFocus still catches the common
    // case immediately when the user comes back to the tab.
    <NextAuthSessionProvider refetchInterval={300} refetchOnWindowFocus={true}>
      <SessionGuard>
        {children}
      </SessionGuard>
    </NextAuthSessionProvider>
  )
}