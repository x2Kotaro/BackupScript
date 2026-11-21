import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { storedScriptContent } from "@/lib/script-content";

export async function GET(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const scripts = await prisma.script.findMany({
            orderBy: { createdAt: 'desc' }
        });
        return NextResponse.json(scripts);
    } catch (error) {
        console.error("Error fetching scripts:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    let body: any;
    try {
        body = await req.json();
    } catch {
        // A body that will not parse is almost always one cut off in transit by
        // a size limit (next.config proxyClientMaxBodySize, or a proxy in front).
        return NextResponse.json(
            { error: "อ่านข้อมูลสคริปต์ไม่ครบ — ไฟล์อาจใหญ่เกินขีดจำกัดของเซิร์ฟเวอร์" },
            { status: 413 }
        );
    }

    try {
        const { name, description, isPublic } = body;
        const encodedContent = storedScriptContent(body);

        if (encodedContent === null) {
            return NextResponse.json({ error: "contentB64 ไม่ใช่ base64 ที่ถูกต้อง" }, { status: 400 });
        }
        if (!name || !encodedContent) {
            return NextResponse.json({ error: "Name and content are required" }, { status: 400 });
        }

        // Generate a random 64-character secure slug for raw access
        const crypto = require('crypto');
        const slug = crypto.randomBytes(32).toString('hex'); // 32 bytes = 64 hex characters

        const script = await prisma.script.create({
            data: {
                name,
                slug,
                content: encodedContent,
                description,
                isPublic: isPublic ?? true,
                isActive: body.isActive ?? true,
            }
        });

        return NextResponse.json(script);
    } catch (error: any) {
        console.error("Error creating script:", error);
        // Handle unique constraint error
        if (error.code === 'P2002') {
            return NextResponse.json({ error: "Script with this name already exists" }, { status: 400 });
        }
        // Admin-only route: the real message is what makes a failure fixable.
        return NextResponse.json({ error: `บันทึกสคริปต์ไม่สำเร็จ: ${error?.message || "Internal Server Error"}` }, { status: 500 });
    }
}
