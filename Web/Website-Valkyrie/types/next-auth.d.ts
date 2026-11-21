import NextAuth from "next-auth"
import { JWT } from "next-auth/jwt"

declare module "next-auth" {
  interface Session {
    user: {
      id: string
      name?: string | null
      email?: string | null
      image?: string | null
      discordId?: string | null
      isAdmin?: boolean
      role?: string
      sessionId?: string
    }
  }
}

declare module "next-auth/jwt" {
  interface JWT {
    accessToken?: string
    accessTokenExpires?: number
    exp?: number
    discordId?: string
    isAdmin?: boolean
    role?: string
    sessionId?: string
    tracked?: boolean
  }
}