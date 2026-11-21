export const dynamic = "force-dynamic";
export const revalidate = 0;

import { NextResponse } from 'next/server';
import { getServerSession } from 'next-auth';
import { authOptions } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { headers } from 'next/headers';
import { clientIp } from "@/lib/client-ip"
import { isRecord, readJson } from "@/lib/security/input";

export async function GET(req: Request) {
    const session = await getServerSession(authOptions);
    if (!session || !session.user || !(session.user as any).isOwner) {
        return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    try {
        const user = await prisma.user.findUnique({
            where: { discordId: (session.user as any).discordId }
        });

        if (!user) {
            return NextResponse.json({ error: 'User not found' }, { status: 404 });
        }

        const url = new URL(req.url);
        const action = url.searchParams.get('action');

        if (action === 'setup') {
            if (user.twoFactorEnabled) {
                return NextResponse.json({ error: '2FA already enabled' }, { status: 400 });
            }

            // Dynamic imports to avoid build-time resolution issues on Vercel
            const { authenticator } = await import('@otplib/preset-default');
            const QRCode = (await import('qrcode')).default;

            const secret = authenticator.generateSecret();
            const otpauth = authenticator.keyuri(user.name || 'Admin', 'ValkyrieHub', secret);
            const qrcode = await QRCode.toDataURL(otpauth);

            await prisma.user.update({
                where: { id: user.id },
                data: { twoFactorSecret: secret }
            });

            return NextResponse.json({ secret, qrcode });
        }

        return NextResponse.json({ enabled: user.twoFactorEnabled });
    } catch (error) {
        console.error('2FA GET error:', error);
        return NextResponse.json({ error: 'Internal Server Error' }, { status: 500 });
    }
}

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    if (!session || !session.user || !(session.user as any).isOwner) {
        return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    try {
        const body = await readJson(req, { maxBytes: 2_000 });
        const action = isRecord(body) ? body.action : undefined;
        const code = isRecord(body) ? body.code : undefined;
        if (action !== 'enable' && action !== 'disable') {
            return NextResponse.json({ error: 'Invalid action' }, { status: 400 });
        }
        // Same rule as /2fa/verify: a TOTP is exactly six digits, never an object.
        if (typeof code !== 'string' || !/^\d{6}$/.test(code)) {
            return NextResponse.json({ error: 'Invalid code format' }, { status: 400 });
        }

        const user = await prisma.user.findUnique({
            where: { discordId: (session.user as any).discordId }
        });

        if (!user) {
            return NextResponse.json({ error: 'User not found' }, { status: 404 });
        }

        // Dynamic import to avoid build-time resolution issues on Vercel
        const { authenticator } = await import('@otplib/preset-default');

        if (action === 'enable') {
            if (user.twoFactorEnabled) {
                return NextResponse.json({ error: 'Already enabled' }, { status: 400 });
            }
            if (!user.twoFactorSecret) {
                return NextResponse.json({ error: 'Setup required first' }, { status: 400 });
            }

            const isValid = authenticator.verify({ token: code, secret: user.twoFactorSecret });
            if (!isValid) {
                return NextResponse.json({ error: 'Invalid code' }, { status: 400 });
            }

            const headersList = await headers();
            const ip = clientIp(headersList, "127.0.0.1");
            const currentIps = user.trustedIps ? JSON.parse(user.trustedIps) : [];
            if (!currentIps.includes(ip)) {
                currentIps.push(ip);
            }

            await prisma.user.update({
                where: { id: user.id },
                data: {
                    twoFactorEnabled: true,
                    trustedIps: JSON.stringify(currentIps)
                }
            });

            return NextResponse.json({ success: true });
        }

        if (action === 'disable') {
            if (!user.twoFactorEnabled) {
                return NextResponse.json({ error: 'Not enabled' }, { status: 400 });
            }

            // Always needs a current code: turning 2FA off is exactly what a
            // stolen session would want, so the session alone must not do it.
            if (typeof code !== 'string' || !user.twoFactorSecret
                || !authenticator.verify({ token: code, secret: user.twoFactorSecret })) {
                return NextResponse.json({ error: 'Invalid code' }, { status: 400 });
            }

            await prisma.user.update({
                where: { id: user.id },
                data: { twoFactorEnabled: false, twoFactorSecret: null }
            });

            return NextResponse.json({ success: true });
        }

        if (action === 'clearIps') {
            await prisma.user.update({
                where: { id: user.id },
                data: { trustedIps: "[]" }
            });
            return NextResponse.json({ success: true });
        }

        return NextResponse.json({ error: 'Invalid action' }, { status: 400 });
    } catch (error) {
        console.error('2FA POST error:', error);
        return NextResponse.json({ error: 'Internal Server Error' }, { status: 500 });
    }
}
