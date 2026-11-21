import { createHash, timingSafeEqual } from "crypto";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import { storedScriptContent } from "@/lib/script-content";
import { scriptAccess } from "@/lib/script-access";
import { embedStoredContent, pushedSourceSha } from "@/lib/script-obf";

/**
 * POST /api/admin/scripts/push — replace the body of an existing script from
 * the command line (ProjectValkyrieHub tools/push-script), so a new build does
 * not have to be pasted into the admin page by hand.
 *
 * Auth: `Authorization: Bearer <SCRIPT_PUSH_TOKEN>` (Plesk runtime variable,
 * read per request). No session, no cookie. With the variable unset (or shorter
 * than 32 characters) the route is off.
 *
 * Body: { slug, contentB64, raw? } — base64 like the admin UI sends it (a WAF
 * in front of the site cannot pattern-match the Lua). Only the content of a
 * script that already exists changes; name, visibility and active state stay
 * as the admin page left them, and nothing is ever created here.
 *
 * GET lists every script (slug, name, size, sha256 of the body, state) so the
 * tool can show which local file goes where and whether it is already live.
 *
 * Executors are served from the edge cache (`s-maxage=300` on /api/raw), so a
 * push reaches new game joins within about five minutes.
 */

function tokenOk(header: string | null) {
    const expected = process.env.SCRIPT_PUSH_TOKEN;
    if (!expected || expected.length < 32 || !header?.startsWith("Bearer ")) return false;
    // compare digests: equal length, constant time
    const a = createHash("sha256").update(header.slice(7)).digest();
    const b = createHash("sha256").update(expected).digest();
    return timingSafeEqual(a, b);
}

export async function GET(req: Request) {
    if (!tokenOk(req.headers.get("authorization"))) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const scripts = await prisma.script.findMany({
        select: { slug: true, name: true, content: true, isActive: true, isPublic: true, updatedAt: true },
        orderBy: { slug: "asc" },
    });

    return NextResponse.json({
        scripts: scripts.map((s) => {
            const body = Buffer.from(s.content, "base64");
            const tag = pushedSourceSha(body.toString("utf-8"));
            return {
                slug: s.slug,
                name: s.name,
                bytes: body.length,
                // what the tool compares its local file with: the source, not the VM build
                sha256: tag ?? createHash("sha256").update(body).digest("hex"),
                // a paid body stored as-is (`raw`): the same file still has to go up again
                needsEmbed: !tag && scriptAccess(s.slug).kind !== "open",
                isActive: s.isActive,
                isPublic: s.isPublic,
                updatedAt: s.updatedAt,
            };
        }),
    });
}

export async function POST(req: Request) {
    if (!tokenOk(req.headers.get("authorization"))) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    let body: any;
    try {
        body = await req.json();
    } catch {
        return NextResponse.json({ error: "Body unreadable - too large or not JSON" }, { status: 413 });
    }

    const slug = typeof body?.slug === "string" ? body.slug : "";
    if (!/^[a-z0-9-]{1,100}$/.test(slug)) {
        return NextResponse.json({ error: "Bad slug" }, { status: 400 });
    }
    const pushed = storedScriptContent({ contentB64: body?.contentB64 });
    if (!pushed) {
        return NextResponse.json({ error: "contentB64 missing or not base64" }, { status: 400 });
    }

    const script = await prisma.script.findUnique({ where: { slug }, select: { id: true, content: true } });
    if (!script) {
        return NextResponse.json({ error: `No script with slug "${slug}" - create it in the admin page first` }, { status: 404 });
    }

    // A licensed script is stored with the token check embedded and VM-
    // obfuscated (lib/script-obf.ts), the serve-time seal then encrypts it per
    // fetch; open/unlisted scripts and `raw: true` (the way back when a VM build
    // misbehaves) are stored exactly as pushed. A failed build stores nothing: a
    // plain paid body must never go live by accident. Same path as the admin web
    // UI (embedStoredContent) so both save routes obfuscate identically.
    let result;
    try {
        result = await embedStoredContent(slug, pushed, script.content, body?.raw === true);
    } catch (error) {
        console.error(`[push] ${slug} obfuscation failed:`, error);
        return NextResponse.json({ error: "Obfuscation failed - nothing stored" }, { status: 422 });
    }
    if (!result.changed) {
        return NextResponse.json({ ok: true, slug, changed: false });
    }

    const updated = await prisma.script.update({
        where: { id: script.id },
        data: { content: result.content },
        select: { slug: true, updatedAt: true },
    });

    return NextResponse.json({
        ok: true,
        slug: updated.slug,
        changed: true,
        embedded: result.embedded,
        bytes: Buffer.from(result.content, "base64").length,
        updatedAt: updated.updatedAt,
    });
}
