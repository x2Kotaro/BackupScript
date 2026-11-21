export const dynamic = "force-dynamic";
export const revalidate = 0;

import { NextResponse } from 'next/server';
import { getServerSession } from 'next-auth';
import { authOptions } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { headers } from 'next/headers';
import { clientIp } from "@/lib/client-ip"

const rateLimitMap = new Map<string, { count: number; lastAttempt: number }>();
const MAX_ATTEMPTS = 5;
const WINDOW_MS = 15 * 60 * 1000;

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    if (!session || !session.user || !(session.user as any).isOwner) {
        return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    const discordId = (session.user as any).discordId;
    const now = Date.now();
    const rateKey = `2fa:${discordId}`;
    const rateData = rateLimitMap.get(rateKey) || { count: 0, lastAttempt: now };

    if (now - rateData.lastAttempt > WINDOW_MS) {
        rateData.count = 0;
    }

    if (rateData.count >= MAX_ATTEMPTS) {
        const retryAfter = Math.ceil((WINDOW_MS - (now - rateData.lastAttempt)) / 1000);
        return NextResponse.json(
            { error: `Too many attempts. Try again in ${retryAfter} seconds.` },
            { status: 429 }
        );
    }

    try {
        const { code } = await req.json();

        if (!code || typeof code !== 'string' || !/^\d{6}$/.test(code)) {
            return NextResponse.json({ error: 'Invalid code format' }, { status: 400 });
        }

        const user = await prisma.user.findUnique({
            where: { discordId }
        });

        if (!user || !user.twoFactorEnabled || !user.twoFactorSecret) {
            return NextResponse.json({ error: '2FA not setup' }, { status: 400 });
        }

        // Dynamic import to avoid build-time resolution issues on Vercel
        const { authenticator } = await import('@otplib/preset-default');

        const isValid = authenticator.verify({ token: code, secret: user.twoFactorSecret });

        if (!isValid) {
            rateData.count += 1;
            rateData.lastAttempt = now;
            rateLimitMap.set(rateKey, rateData);
            return NextResponse.json({ error: 'Invalid code' }, { status: 400 });
        }

        rateLimitMap.delete(rateKey);

        const headersList = await headers();
        const ip = clientIp(headersList, "127.0.0.1");

        let trustedIps = [];
        try {
            trustedIps = user.trustedIps ? JSON.parse(user.trustedIps) : [];
        } catch (e) {
            trustedIps = [];
        }

        if (!trustedIps.includes(ip)) {
            trustedIps.push(ip);
            await prisma.user.update({
                where: { id: user.id },
                data: { trustedIps: JSON.stringify(trustedIps) }
            });
        }

        return NextResponse.json({ success: true });
    } catch (error) {
        console.error('2FA Verify error:', error);
        return NextResponse.json({ error: 'Internal Server Error' }, { status: 500 });
    }
}