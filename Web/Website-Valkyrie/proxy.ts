import { NextResponse, type NextRequest } from 'next/server'
import { getToken } from 'next-auth/jwt'

/**
 * Request proxy (Next 16's name for middleware). Everything that runs before a
 * page or admin API lives in this one file, in the order it runs:
 *
 *   1. Admin gate   /dashboard and /api/admin/* need a valid admin session token
 *   2. URL guard    pages refuse malformed URLs and obvious injection probes
 *   3. Headers      CSP, HSTS, nosniff, frame and permissions policy on every response
 *
 * proxy.ts runs in the Node.js runtime. That matters for (1): the old edge
 * middleware had process.env inlined at build time, and NEXTAUTH_SECRET is a
 * Plesk runtime variable, so token checks there failed and locked every admin
 * out. Here the secret is read per request.
 *
 * The gate is the first check, not the only one: the dashboard layout and every
 * admin route still call getServerSession(), which also consults the session
 * table, so an Owner-revoked session is refused there even while its token is
 * still validly signed.
 */

// ─── 1. Admin gate ─────────────────────────────────────────────────────────

const SESSION_COOKIE = 'next-auth.session-token'

// Indirect key: a literal `process.env.NEXTAUTH_SECRET` can be inlined at build
// time, which is exactly the failure described above.
const SECRET_KEY = 'NEXTAUTH_SECRET'
const readSecret = () => process.env[SECRET_KEY]

const isAdminPage = (path: string) => path === '/dashboard' || path.startsWith('/dashboard/')
const isAdminApi = (path: string) => path === '/api/admin' || path.startsWith('/api/admin/')
// Reachable while a 2FA code is still owed, so the code can be entered.
const isTwoFactorApi = (path: string) => path === '/api/admin/2fa' || path.startsWith('/api/admin/2fa/')
// The push CLI has no browser session; the route checks its own Bearer
// SCRIPT_PUSH_TOKEN and fails closed when that variable is missing.
const isBearerApi = (path: string) => path === '/api/admin/scripts/push'

const unauthorized = (error: string) =>
  new Response(JSON.stringify({ error }), { status: 401, headers: { 'Content-Type': 'application/json' } })

const redirectHome = (request: NextRequest) =>
  new Response(null, { status: 307, headers: { Location: new URL('/', request.url).toString() } })

export async function guardAdmin(request: NextRequest): Promise<Response | null> {
  const path = request.nextUrl.pathname
  const api = isAdminApi(path)
  if (!api && !isAdminPage(path)) return null
  if (isBearerApi(path)) return null

  const secret = readSecret()
  if (!secret) {
    // Fail closed: without the secret no token can be verified.
    console.error('[proxy] NEXTAUTH_SECRET is not set; refusing admin request')
    return api ? unauthorized('Unauthorized') : redirectHome(request)
  }

  // Behind Cloudflare/nginx the request URL may say http even when the browser
  // used https, so pick the cookie name from what the browser actually sent.
  const secureCookie = request.cookies.getAll().some((c) => c.name.startsWith(`__Secure-${SESSION_COOKIE}`))

  let token: Awaited<ReturnType<typeof getToken>> = null
  try {
    token = await getToken({ req: request, secret, secureCookie })
  } catch {
    token = null // tampered or expired cookie
  }

  // A staff token must be signed by us, flagged admin, and tied to a tracked
  // admin session (the same rule lib/auth.ts applies when building a session).
  const isStaffToken = !!token
    && token.isAdmin === true
    && token.tracked === true
    && typeof token.sessionId === 'string'
    && typeof token.discordId === 'string'
  if (!isStaffToken) return api ? unauthorized('Unauthorized') : redirectHome(request)

  // Signed in from a new place with 2FA on: only the page (which shows the code
  // prompt) and the 2FA endpoints are open until the code is verified.
  if (token!.requires2FA === true && api && !isTwoFactorApi(path)) {
    return unauthorized('2FA verification required')
  }

  return null
}

// ─── 2. URL guard ──────────────────────────────────────────────────────────

const MAX_URL_LENGTH = 4096

// Methods a page never needs. TRACE/TRACK echo the request back (cross-site tracing).
const BLOCKED_METHODS = new Set(['TRACE', 'TRACK', 'CONNECT'])

// Checked against the decoded path and query. A coarse first filter only: API
// routes validate their own input (lib/security/input.ts) and the database is
// only ever queried with bound parameters.
const SUSPICIOUS: RegExp[] = [
  /(^|[\\/])\.\.([\\/]|$)/, // path traversal: ../ or ..\
  /\0/, // NUL byte (truncation tricks)
  /<\s*script\b/i, // reflected XSS probe
  /\bjavascript\s*:/i,
  /\bunion\b[\s\S]{0,40}\bselect\b/i, // classic SQL injection probes
  /'\s*or\s*'?\d+'?\s*=\s*'?\d+/i,
  /;\s*(drop|truncate|alter)\s+table\b/i,
]

/** Decodes repeatedly so %252e%252e (double-encoded) is caught too. */
function fullyDecode(value: string): string | null {
  let current = value
  for (let i = 0; i < 3; i++) {
    let next: string
    try {
      next = decodeURIComponent(current)
    } catch {
      return null // malformed percent-encoding
    }
    if (next === current) return current
    current = next
  }
  return current
}

/** Returns a response to send instead of the page, or null to continue. */
export function guardRequest(request: Pick<NextRequest, 'method' | 'nextUrl'>): Response | null {
  if (BLOCKED_METHODS.has(request.method.toUpperCase())) {
    return new Response(null, { status: 405 })
  }

  const { pathname, search } = request.nextUrl
  if (pathname.length + search.length > MAX_URL_LENGTH) {
    return new Response('URI Too Long', { status: 414 })
  }

  const decoded = fullyDecode(pathname + search)
  if (decoded === null || SUSPICIOUS.some((pattern) => pattern.test(decoded))) {
    return new Response('Bad Request', { status: 400 })
  }

  return null
}

// ─── 3. Security headers ───────────────────────────────────────────────────

const CSP_DIRECTIVES: Record<string, string[]> = {
  'default-src': ["'self'"],
  'script-src': ["'self'", "'unsafe-inline'", "'unsafe-eval'", 'https://cdnjs.cloudflare.com'],
  'style-src': ["'self'", "'unsafe-inline'"],
  'img-src': ["'self'", 'data:', 'https:', 'blob:'],
  'font-src': ["'self'", 'data:'],
  // blob: is for <DroneScene>: GLTFLoader fetches its decoded WebP textures
  // back through a blob: URL, and the Draco decoder runs from a blob: worker.
  'connect-src': ["'self'", 'blob:', 'https://api.anthropic.com', 'https://discord.com'],
  'worker-src': ["'self'", 'blob:'],
  'frame-src': ['https://www.youtube.com', 'https://www.youtube-nocookie.com'],
  'child-src': ["'self'", 'blob:', 'https://www.youtube.com', 'https://www.youtube-nocookie.com'],
  'frame-ancestors': ["'self'"],
  // An injected <base href> can't re-point relative URLs; no plugin content loads.
  'base-uri': ["'self'"],
  'object-src': ["'none'"],
}

export function buildCsp(directives: Record<string, string[]> = CSP_DIRECTIVES): string {
  return Object.entries(directives).map(([name, sources]) => `${name} ${sources.join(' ')}`).join('; ') + ';'
}

const CSP = buildCsp()

export function applySecurityHeaders<R extends Response>(response: R): R {
  response.headers.set('X-Frame-Options', 'DENY') // clickjacking
  response.headers.set('X-Content-Type-Options', 'nosniff') // MIME sniffing
  response.headers.set('Content-Security-Policy', CSP)
  response.headers.set('Referrer-Policy', 'strict-origin-when-cross-origin')
  response.headers.set('X-DNS-Prefetch-Control', 'on')
  // Nothing on the site uses these; deny them so injected script can't either.
  response.headers.set('Permissions-Policy', 'camera=(), microphone=(), geolocation=(), payment=(), usb=()')
  if (process.env.NODE_ENV === 'production') {
    response.headers.set('Strict-Transport-Security', 'max-age=31536000; includeSubDomains')
  }
  return response
}

// ─── Entry ─────────────────────────────────────────────────────────────────

export async function proxy(request: NextRequest) {
  const denied = await guardAdmin(request)
  if (denied) return applySecurityHeaders(denied)

  // Admin API URLs carry search text typed by staff; only pages get the URL guard.
  if (!isAdminApi(request.nextUrl.pathname)) {
    const blocked = guardRequest(request)
    if (blocked) return applySecurityHeaders(blocked)
  }

  return applySecurityHeaders(NextResponse.next())
}

// Next reads `config` statically from this file, so the matcher has to stay here.
export const config = {
  matcher: [
    /*
     * Pages: every path except
     * - api/ — JSON endpoints skip the page work; /api/kaitan/report is hit
     *   every few seconds per running account. API input is validated in each
     *   route (lib/security/input.ts).
     * - _next/static, _next/image, favicon.ico, images and image files
     */
    '/((?!api/|_next/static|_next/image|favicon.ico|images|.*\\.(?:svg|png|jpg|jpeg|gif|webp)$).*)',
    // Admin API: token-checked here before the route runs.
    '/api/admin/:path*',
  ],
}
