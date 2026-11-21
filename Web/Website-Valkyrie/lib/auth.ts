import { NextAuthOptions } from "next-auth"
import DiscordProvider from "next-auth/providers/discord"
import CredentialsProvider from "next-auth/providers/credentials"
import { prisma } from "@/lib/prisma"
import { headers } from "next/headers"
import { ALL_PERMISSION_KEYS, parsePermissions, type PermissionKey } from "@/lib/permissions"
import { clientIp } from "@/lib/client-ip"

// Helper to parse User-Agent
function getDeviceDetails(userAgent: string) {
    let os = "Unknown OS";
    if (/windows/i.test(userAgent)) os = "Windows";
    else if (/macintosh|mac os x/i.test(userAgent)) os = "macOS";
    else if (/android/i.test(userAgent)) os = "Android";
    else if (/iphone|ipad|ipod/i.test(userAgent)) os = "iOS";
    else if (/linux/i.test(userAgent)) os = "Linux";

    let browser = "Unknown Browser";
    if (/edg/i.test(userAgent)) browser = "Edge";
    else if (/chrome|crios/i.test(userAgent)) browser = "Chrome";
    else if (/firefox|fxios/i.test(userAgent)) browser = "Firefox";
    else if (/safari/i.test(userAgent)) browser = "Safari";

    return `${os}, ${browser}`;
}

// Admin Discord IDs from environment variables
const ADMIN_DISCORD_IDS = (process.env.ADMIN_DISCORD_IDS || "").split(",").map(s => s.trim()).filter(Boolean)
const OWNER_DISCORD_IDS = (process.env.OWNER_DISCORD_IDS || "").split(",").map(s => s.trim()).filter(Boolean)
const BUYER_DISCORD_IDS = (process.env.BUYER_DISCORD_IDS || "").split(",").map(s => s.trim()).filter(Boolean)

// The env lists are the source of truth for staff. Mirror them onto User.role so
// anything reading the DB (profile card, revenue share, admin list) agrees with the session.
function roleFromEnv(discordId: string): "owner" | "admin" | null {
    if (OWNER_DISCORD_IDS.includes(discordId)) return "owner";
    if (ADMIN_DISCORD_IDS.includes(discordId)) return "admin";
    return null;
}

// Every getServerSession() runs the jwt and session callbacks below, and the
// account pages poll several APIs every few seconds per open tab. Without this
// each poll re-read the same user/permission/session rows from the remote
// database, which is what saturated it under Kaitan load. Rows are kept per
// process for a few seconds: a role, permission or revocation change takes
// effect within AUTH_CACHE_MS instead of instantly.
const AUTH_CACHE_MS = 15_000;
const globalForAuthCache = global as unknown as { authCache?: Map<string, { at: number; value: unknown }> };
const authCache = (globalForAuthCache.authCache ??= new Map());

async function cached<T>(key: string, load: () => Promise<T>, fresh = false): Promise<T> {
    const now = Date.now();
    const hit = authCache.get(key);
    if (!fresh && hit && now - hit.at < AUTH_CACHE_MS) return hit.value as T;

    const value = await load(); // a throw is not cached; callers already handle it
    authCache.set(key, { at: now, value });

    if (authCache.size > 5000) {
        for (const [k, v] of authCache) if (now - v.at >= AUTH_CACHE_MS) authCache.delete(k);
    }
    return value;
}

// What this admin may touch. Re-read at most every AUTH_CACHE_MS, so the
// Owner's toggles take effect within seconds instead of waiting for a token
// refresh. A missing row means a legacy admin from before permissions existed —
// full access until the Owner narrows it, so upgrading never locks working staff out.
async function permissionsForAdmin(discordId: string): Promise<PermissionKey[]> {
    try {
        const user = await cached(`perm:${discordId}`, () => prisma.user.findUnique({
            where: { discordId },
            select: { adminPermission: { select: { permissions: true } } },
        }));
        if (!user?.adminPermission) return [...ALL_PERMISSION_KEYS];
        return parsePermissions(user.adminPermission.permissions);
    } catch (e) {
        console.error("Failed to load admin permissions:", e);
        return [...ALL_PERMISSION_KEYS];
    }
}

async function syncRoleFromEnv(userId: string, discordId: string, currentRole: string) {
    const wanted = roleFromEnv(discordId);
    if (!wanted || wanted === currentRole) return;
    // An env-listed admin must never demote someone the DB already made owner.
    if (wanted === "admin" && currentRole === "owner") return;

    try {
        await prisma.user.update({ where: { id: userId }, data: { role: wanted } });
    } catch (e) {
        console.error("Failed to sync role from env:", e);
    }
}

// Track active sessions to prevent multiple logins (Global for process)
const globalForSessions = global as unknown as { activeSessions: Map<string, string> };
if (!globalForSessions.activeSessions) {
    globalForSessions.activeSessions = new Map<string, string>();
}
const activeSessions = globalForSessions.activeSessions;

export const authOptions: NextAuthOptions = {
    providers: [
        DiscordProvider({
            clientId: process.env.DISCORD_CLIENT_ID || "dummy",
            clientSecret: process.env.DISCORD_CLIENT_SECRET || "dummy",
            // Discord now returns `iss` on the OAuth callback (RFC 9207). openid-client
            // rejects any callback carrying `iss` when the provider has no issuer, and
            // next-auth v4's built-in Discord provider doesn't set one — every login
            // failed with error=OAuthCallback ("issuer must be configured on the issuer").
            issuer: "https://discord.com",
        }),
        // Accepts any password, so it must never be reachable in production.
        ...(process.env.NODE_ENV !== "production" ? [CredentialsProvider({
            name: "Local Dev Login",
            credentials: {
                username: { label: "Username (admin/user)", type: "text", placeholder: "admin" },
                password: { label: "Password (any)", type: "password" }
            },
            async authorize(credentials) {
                const username = credentials?.username || "admin";
                const discordId = username === "admin" ? "admin_local_id" : "user_local_id";
                return {
                    id: discordId,
                    name: username,
                    email: `${username}@localhost`,
                    image: "https://cdn.discordapp.com/embed/avatars/0.png"
                } as any;
            }
        })] : []),
    ],
    callbacks: {
        async signIn({ user, account, profile }) {
            if (account?.provider === "credentials") {
                try {
                    const discordId = user.id;
                    const dbUser = await prisma.user.upsert({
                        where: { discordId },
                        update: { name: user.name, email: user.email },
                        create: { discordId, name: user.name, email: user.email, image: user.image }
                    });
                    await syncRoleFromEnv(dbUser.id, discordId, dbUser.role);
                    await prisma.activity.create({
                        data: {
                            userId: dbUser.id,
                            action: "Login (Local)",
                            details: "Localhost",
                            ip: "127.0.0.1",
                        }
                    });
                } catch (e) {
                    console.error("Local login error:", e);
                }
                return true;
            }
            if (account?.provider === "discord" && profile) {
                const discordId = (profile as any).id;
                const name = (profile as any).username || user.name;
                const email = (profile as any).email || user.email;

                // Accurate Discord Avatar URL
                const avatarHash = (profile as any).avatar;
                const image = avatarHash
                    ? `https://cdn.discordapp.com/avatars/${discordId}/${avatarHash}.${avatarHash.startsWith("a_") ? "gif" : "png"}`
                    : user.image;

                // Get Client Details
                let userAgent = "Unknown Device";
                let ip = "127.0.0.1";
                let deviceDetails = "Unknown Device";

                try {
                    const headersList = await headers();
                    userAgent = headersList.get("user-agent") || "Unknown Device";
                    ip = clientIp(headersList, "127.0.0.1");
                    deviceDetails = getDeviceDetails(userAgent);
                } catch (e) {
                    console.warn("Headers not available during auth callback (expected during build)");
                }

                try {
                    // Upsert User in Database
                    const dbUser = await prisma.user.upsert({
                        where: { discordId },
                        update: {
                            name: name || undefined,
                            email: email || undefined,
                            image: image || undefined
                        },
                        create: {
                            discordId,
                            name,
                            email,
                            image
                        }
                    });

                    await syncRoleFromEnv(dbUser.id, discordId, dbUser.role);

                    // Log Login Activity
                    await prisma.activity.create({
                        data: {
                            userId: dbUser.id,
                            action: "Login",
                            details: deviceDetails,
                            ip: ip,
                        }
                    });
                } catch (error) {
                    console.error("Error upserting user or logging activity:", error);
                }
            }
            return true;
        },
        async jwt({ token, account, profile, trigger, session, user }) {
            const discordId = (token.discordId || (profile as any)?.id || user?.id) as string;

            if (discordId) {
                token.discordId = discordId;
                try {
                    // fresh on sign-in and on update(); cached for every other session read
                    const dbUser = await cached(
                        `user:${discordId}`,
                        () => prisma.user.findUnique({
                            where: { discordId },
                            select: { role: true, balance: true, twoFactorEnabled: true, trustedIps: true }
                        }),
                        Boolean(account) || trigger === "update",
                    );
                    // Env membership wins — a stale DB row must not strip staff of their role,
                    // but a DB owner is never downgraded by being listed as an env admin.
                    const dbRole = dbUser?.role || 'user';
                    token.role = dbRole === 'owner' ? 'owner' : (roleFromEnv(discordId) || dbRole);
                    token.balance = dbUser?.balance || 0;
                    token.twoFactorEnabled = dbUser?.twoFactorEnabled || false;

                    const isOwner = OWNER_DISCORD_IDS.includes(discordId);
                    if (isOwner && dbUser?.twoFactorEnabled) {
                        try {
                            const currentIps = dbUser.trustedIps ? JSON.parse(dbUser.trustedIps) : [];
                            let ip = "127.0.0.1";
                            try {
                                const headersList = await headers();
                                ip = clientIp(headersList, "127.0.0.1");
                            } catch (e) {
                                // headers not available
                            }

                            if (!currentIps.includes(ip)) {
                                token.requires2FA = true;
                            } else {
                                token.requires2FA = false;
                            }
                        } catch (e) {
                            token.requires2FA = true; // safe fallback
                        }
                    } else {
                        token.requires2FA = false;
                    }

                } catch (err) {
                    console.error("JWT Sync Role Error:", err);
                    token.role = token.role || 'user';
                }

                if (account) {
                    token.accessToken = account.access_token || "local_token";
                    const isAdmin = ADMIN_DISCORD_IDS.includes(discordId) || OWNER_DISCORD_IDS.includes(discordId) || token.role === 'admin' || token.role === 'owner';
                    token.isAdmin = isAdmin;
                    token.isOwner = OWNER_DISCORD_IDS.includes(discordId);

                    const sessionId = Math.random().toString(36).substring(2, 15);
                    token.sessionId = sessionId;
                    activeSessions.set(discordId, sessionId);

                    // Persist staff logins so the Owner can list and revoke them.
                    if (isAdmin) {
                        try {
                            let device = "Unknown Device";
                            let ip: string | null = null;
                            try {
                                const h = await headers();
                                device = getDeviceDetails(h.get("user-agent") || "Unknown Device");
                                ip = clientIp(h, null);
                            } catch (e) { /* headers unavailable during build */ }

                            const dbUser = await prisma.user.findUnique({ where: { discordId }, select: { id: true } });
                            if (dbUser) {
                                await prisma.adminSession.create({
                                    data: { userId: dbUser.id, sessionId, device, ip },
                                });
                                // Only tokens minted with a real DB row are subject to revocation.
                                // Tokens issued before this feature lack the flag and are left alone.
                                token.tracked = true;
                            }
                        } catch (e) {
                            console.error("Failed to record admin session:", e);
                        }
                    }
                }

                // If the user verified 2FA, update the token
                if (trigger === "update") {
                    if (session?.twoFactorVerified) token.requires2FA = false;
                    if (session?.twoFactorEnabled !== undefined) token.twoFactorEnabled = session.twoFactorEnabled;
                }
            }

            return token;
        },
        async session({ session, token }) {
            if (!session.user || !token.discordId) return session;

            const discordId = token.discordId as string;
            const isStaff = ADMIN_DISCORD_IDS.includes(discordId) || OWNER_DISCORD_IDS.includes(discordId) || token.role === 'admin' || token.role === 'owner';

            let revoked = false;

            // Staff sessions live in the DB so the Owner can revoke them, and a staff
            // token is only honoured while its row exists. A token without one is
            // refused rather than exempted: anyone holding NEXTAUTH_SECRET can mint
            // a JWT naming an owner's Discord id, but not a sessionId that is in
            // the adminSession table. (Pre-tracking tokens sign in again once.)
            if (isStaff && !(token.tracked && token.sessionId)) {
                revoked = true;
            } else if (isStaff) {
                try {
                    const sessionKey = `adminSession:${token.sessionId}`;
                    const row = await cached(sessionKey, () => prisma.adminSession.findUnique({
                        where: { sessionId: token.sessionId as string },
                        select: { lastActiveAt: true },
                    }));
                    if (!row) {
                        revoked = true; // kicked by the Owner (seen within AUTH_CACHE_MS)
                    } else if (Date.now() - new Date(row.lastActiveAt).getTime() > 60_000) {
                        // Throttle the heartbeat: only write once per minute of activity.
                        const lastActiveAt = new Date();
                        await prisma.adminSession.update({
                            where: { sessionId: token.sessionId as string },
                            data: { lastActiveAt },
                        });
                        authCache.set(sessionKey, { at: Date.now(), value: { lastActiveAt } });
                    }
                } catch (e) {
                    console.error("Session validation error:", e);
                }
            } else if (!isStaff) {
                // Non-staff keep the legacy single-session in-memory guard.
                const currentActiveSessionId = activeSessions.get(discordId);
                if (token.sessionId && currentActiveSessionId && token.sessionId !== currentActiveSessionId) {
                    revoked = true;
                }
            }

            // Revoked: hand back a stripped-but-valid session (never null — that crashes
            // the NextAuth client). Privileges are removed so guards and admin APIs reject
            // it, and `kicked` lets the client trigger signOut().
            if (revoked) {
                (session as any).kicked = true;
                (session.user as any).isAdmin = false;
                (session.user as any).isOwner = false;
                (session.user as any).role = 'user';
                (session.user as any).permissions = [];
                return session;
            }

            (session.user as any).id = (token.sub || discordId) as string;
            (session.user as any).image = token.picture as string;
            (session.user as any).discordId = discordId;
            // Admin = env admin/owner OR DB role admin/owner (Owner can promote users to admin via role)
            (session.user as any).isAdmin = ADMIN_DISCORD_IDS.includes(discordId) || OWNER_DISCORD_IDS.includes(discordId) || token.role === 'admin' || token.role === 'owner';
            // Owner stays env-only — the fixed top authority who grants admin
            (session.user as any).isOwner = OWNER_DISCORD_IDS.includes(discordId);
            (session.user as any).role = token.role as string;
            (session.user as any).balance = token.balance as number;
            (session.user as any).sessionId = token.sessionId as string;
            (session.user as any).requires2FA = token.requires2FA as boolean;
            (session.user as any).twoFactorEnabled = token.twoFactorEnabled as boolean;

            // Owner holds everything; an admin only what the Owner toggled on.
            const isOwnerUser = OWNER_DISCORD_IDS.includes(discordId);
            if (isOwnerUser) {
                (session.user as any).permissions = [...ALL_PERMISSION_KEYS];
            } else if ((session.user as any).isAdmin) {
                (session.user as any).permissions = await permissionsForAdmin(discordId);
            } else {
                (session.user as any).permissions = [];
            }

            return session;
        },
    },
    pages: {
        signIn: '/',
    },
    secret: process.env.NEXTAUTH_SECRET,
};
