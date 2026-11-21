import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { storedScriptContent } from "@/lib/script-content";
import { embedStoredContent } from "@/lib/script-obf";

export async function GET(
    req: Request,
    { params }: { params: Promise<{ id: string }> }
) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const { id } = await params;
        const script = await prisma.script.findUnique({
            where: { id }
        });
        if (!script) {
            return NextResponse.json({ error: "Not Found" }, { status: 404 });
        }
        return NextResponse.json(script);
    } catch (error) {
        console.error("Error fetching script:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}

export async function PUT(
    req: Request,
    { params }: { params: Promise<{ id: string }> }
) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    let body: any;
    try {
        body = await req.json();
    } catch {
        // See the POST handler: an unparseable body means it was cut off by a
        // size limit on the way in.
        return NextResponse.json(
            { error: "อ่านข้อมูลสคริปต์ไม่ครบ — ไฟล์อาจใหญ่เกินขีดจำกัดของเซิร์ฟเวอร์" },
            { status: 413 }
        );
    }

    try {
        const { id } = await params;
        const { name, description, isPublic } = body;
        const encodedContent = storedScriptContent(body);
        if (encodedContent === null) {
            return NextResponse.json({ error: "contentB64 ไม่ใช่ base64 ที่ถูกต้อง" }, { status: 400 });
        }

        const existing = await prisma.script.findUnique({
            where: { id },
            select: { slug: true, content: true },
        });
        if (!existing) {
            return NextResponse.json({ error: "Not Found" }, { status: 404 });
        }

        let data: any = {};
        // The slug the save lands on decides whether it is obfuscated: a renamed
        // script keeps the licence only if the new slug is still mapped.
        const nextSlug = name
            ? name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/(^-|-$)+/g, '')
            : existing.slug;
        if (name) {
            data.name = name;
            data.slug = nextSlug;
        }
        // A licensed body is embedded + VM-obfuscated the same way `push` does
        // (lib/script-obf.ts embedStoredContent), so updating a paid script from
        // the web page gives the exact protected build the CLI would. A failed
        // build stores nothing — the save fails loudly instead of putting a
        // plain paid body live.
        if (encodedContent !== undefined) {
            try {
                const stored = await embedStoredContent(nextSlug, encodedContent, existing.content, body.raw === true);
                data.content = stored.content;
            } catch (error) {
                console.error(`[scripts] ${nextSlug} obfuscation failed:`, error);
                return NextResponse.json({ error: "สร้างบิลด์ obfuscate ไม่สำเร็จ — ยังไม่บันทึก" }, { status: 422 });
            }
        }
        if (description !== undefined) data.description = description;
        if (isPublic !== undefined) data.isPublic = isPublic;
        if (body.isActive !== undefined) data.isActive = body.isActive;

        const script = await prisma.script.update({
            where: { id },
            data
        });

        return NextResponse.json(script);
    } catch (error: any) {
        console.error("Error updating script:", error);
        if (error.code === 'P2002') {
            return NextResponse.json({ error: "Script with this name already exists" }, { status: 400 });
        }
        return NextResponse.json({ error: `บันทึกสคริปต์ไม่สำเร็จ: ${error?.message || "Internal Server Error"}` }, { status: 500 });
    }
}

export async function DELETE(
    req: Request,
    { params }: { params: Promise<{ id: string }> }
) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "scripts");
    if (denied) return denied;

    try {
        const { id } = await params;
        await prisma.script.delete({
            where: { id }
        });
        return NextResponse.json({ success: true });
    } catch (error) {
        console.error("Error deleting script:", error);
        return NextResponse.json({ error: "Internal Server Error" }, { status: 500 });
    }
}
