import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";

// Owner-only view of every active staff session, with the ability to revoke one.
function isOwner(session: any) {
    return !!session?.user && (session.user as any).isOwner === true;
}

// GET: list active staff sessions, newest activity first
export async function GET() {
    const session = await getServerSession(authOptions);
    if (!isOwner(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const rows = await prisma.adminSession.findMany({
            orderBy: { lastActiveAt: "desc" },
            include: {
                user: { select: { discordId: true, name: true, image: true, role: true } },
            },
        });

        const currentSessionId = (session!.user as any).sessionId as string | undefined;

        const sessions = rows.map((r) => ({
            id: r.id,
            sessionId: r.sessionId,
            device: r.device || "Unknown Device",
            ip: r.ip || null,
            createdAt: r.createdAt,
            lastActiveAt: r.lastActiveAt,
            isCurrent: r.sessionId === currentSessionId,
            user: {
                discordId: r.user?.discordId || "",
                name: r.user?.name || r.user?.discordId || "Unknown",
                image: r.user?.image || null,
                role: r.user?.role || "user",
            },
        }));

        return NextResponse.json({ sessions });
    } catch (error: any) {
        console.error("Sessions GET Error:", error);
        if (error?.code === "P2021" || /doesn't exist|does not exist/i.test(error?.message || "")) {
            return NextResponse.json(
                { error: "ยังไม่ได้สร้างตาราง AdminSession — รัน `npx prisma db push` ก่อน" },
                { status: 503 }
            );
        }
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

// DELETE ?id=<row id>  — revoke a session. On the kicked device the next
// request finds no row and NextAuth returns a null session (forced sign-out).
export async function DELETE(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwner(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const { searchParams } = new URL(req.url);
        const id = (searchParams.get("id") || "").trim();
        if (!id) {
            return NextResponse.json({ error: "กรุณาระบุ session id" }, { status: 400 });
        }

        const row = await prisma.adminSession.findUnique({ where: { id } });
        if (!row) {
            return NextResponse.json({ error: "ไม่พบ session นี้ (อาจถูกออกไปแล้ว)" }, { status: 404 });
        }

        // Guard against locking yourself out of the panel.
        if (row.sessionId === (session!.user as any).sessionId) {
            return NextResponse.json({ error: "ไม่สามารถเตะ session ปัจจุบันของคุณเองได้" }, { status: 400 });
        }

        await prisma.adminSession.delete({ where: { id } });
        return NextResponse.json({ success: true });
    } catch (error) {
        console.error("Sessions DELETE Error:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
