/** @type {import('next').NextConfig} */

// Images live in Cloudflare R2 and are referenced by absolute URL. `unoptimized`
// means next/image does not check this list today, but it is what makes turning
// optimization back on a one-line change instead of a debugging session.
const r2Host = (() => {
  try {
    return process.env.R2_PUBLIC_URL ? new URL(process.env.R2_PUBLIC_URL).hostname : null
  } catch {
    return null
  }
})()

const nextConfig = {
  distDir: 'dist',
  typescript: {
    ignoreBuildErrors: true,
  },
  images: {
    unoptimized: true,
    remotePatterns: r2Host ? [{ protocol: 'https', hostname: r2Host }] : [],
  },
  // Images exported out of the database by scripts/export-images.mjs carry a
  // content hash in their name, so a file at a given path never changes.
  async headers() {
    return [{
      source: '/images/db/:file*',
      headers: [{ key: 'Cache-Control', value: 'public, max-age=31536000, immutable' }],
    }]
  },
  serverExternalPackages: [
    'otplib',
    '@otplib/preset-default',
    '@otplib/core',
    '@otplib/plugin-crypto',
    '@otplib/plugin-thirty-two',
    'qrcode',
    'nodemailer',
  ],
  experimental: {
    // middleware.ts no longer matches /api/*, so request bodies are not
    // buffered through it any more. Kept as a safety net: if the matcher ever
    // covers /api again, Next would silently truncate bodies past its 10MB
    // default, and admin script uploads (a 20k-line obfuscated Roblox script is
    // ~10MB of JSON) would fail with "Unterminated string in JSON".
    proxyClientMaxBodySize: '50mb',
  }
}

export default nextConfig