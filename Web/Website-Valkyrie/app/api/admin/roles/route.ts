import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { NextResponse } from "next/server";
import {
    ALL_PERMISSION_KEYS,
    DEFAULT_NEW_ADMIN_PERMISSIONS,
    PERMISSIONS,
    isOwnerSession,
    parsePermissions,
    serializePermissions,
} from "@/lib/permissions";

// Role & permission management. Owner only (env OWNER_DISCORD_IDS).
// Replaces the old "Admin Management" box: same promote/demote, plus per-admin toggles.

const ADMIN_DISCORD_IDS = (process.env.ADMIN_DISCORD_IDS || "").split(",").map((s) => s.trim()).filter(Boolean);
const OWNER_DISCORD_IDS = (process.env.OWNER_DISCORD_IDS || "").split(",").map((s) => s.trim()).filter(Boolean);

function missingTable(error: any) {
    return error?.code === "P2021" || /doesn't exist|does not exist/i.test(error?.message || "");
}

/** A dev server started before `prisma generate` ran still holds a client without the model. */
function staleClient(error: any) {
    return /Unknown (field|arg)|adminPermission/i.test(error?.message || "");
}

const SETUP_HINT = {
    error: "ยังไม่ได้สร้างตาราง AdminPermission — รัน `node scripts/create-admin-permission-table.mjs` ก่อน",
};

const STALE_CLIENT_HINT = {
    error: "Prisma client ยังไม่รู้จัก AdminPermission — ปิดเซิร์ฟเวอร์ แล้วรัน `npx prisma generate` และเปิดใหม่",
};

// A blank 500 tells the Owner nothing; outside production, hand back the real message.
function serverError(error: any) {
    const detail = process.env.NODE_ENV === "production" ? undefined : (error?.message || "").split("\n").slice(-3).join(" ");
    return NextResponse.json({ error: detail ? `Internal Server Error: ${detail}` : "Internal Server Error" }, { status: 500 });
}

// GET: every staff member with their current permission set.
export async function GET() {
    const session = await getServerSession(authOptions);
    if (!isOwnerSession(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const staff = await prisma.user.findMany({
            where: {
                OR: [
                    { role: { in: ["admin", "owner"] } },
                    { discordId: { in: [...ADMIN_DISCORD_IDS, ...OWNER_DISCORD_IDS] } },
                ],
            },
            orderBy: [{ role: "asc" }, { createdAt: "desc" }],
            select: {
                id: true,
                discordId: true,
                name: true,
                email: true,
                image: true,
                role: true,
                createdAt: true,
            },
        });

        // Loaded separately rather than as an include: if the table or the generated
        // model is missing, the roster still renders instead of 500-ing the page.
        let permissionRows: { userId: string; permissions: string; updatedAt: Date }[] = [];
        try {
            permissionRows = await prisma.adminPermission.findMany({
                where: { userId: { in: staff.map((u) => u.id) } },
                select: { userId: true, permissions: true, updatedAt: true },
            });
        } catch (e: any) {
            console.error("Roles GET: adminPermission lookup failed:", e?.code, e?.message);
            if (missingTable(e)) return NextResponse.json(SETUP_HINT, { status: 503 });
            if (staleClient(e)) return NextResponse.json(STALE_CLIENT_HINT, { status: 503 });
            throw e;
        }
        const permissionByUser = new Map(permissionRows.map((r) => [r.userId, r]));

        const members = staff.map((u) => {
            const row = permissionByUser.get(u.id);
            const owner = u.role === "owner" || OWNER_DISCORD_IDS.includes(u.discordId);
            // An env-listed admin can't be demoted here — the env list outranks the DB.
            const fromEnv = ADMIN_DISCORD_IDS.includes(u.discordId);
            return {
                id: u.id,
                discordId: u.discordId,
                name: u.name,
                email: u.email,
                image: u.image,
                role: owner ? "owner" : u.role,
                createdAt: u.createdAt,
                fromEnv: owner || fromEnv,
                // Owner always shows a full board; a legacy admin (no row) also has everything.
                permissions: owner
                    ? [...ALL_PERMISSION_KEYS]
                    : row
                        ? parsePermissions(row.permissions)
                        : [...ALL_PERMISSION_KEYS],
                hasCustomPermissions: !!row,
                permissionsUpdatedAt: row?.updatedAt || null,
            };
        });

        return NextResponse.json({ members, catalog: PERMISSIONS });
    } catch (error: any) {
        console.error("Roles GET Error:", error);
        if (missingTable(error)) return NextResponse.json(SETUP_HINT, { status: 503 });
        if (staleClient(error)) return NextResponse.json(STALE_CLIENT_HINT, { status: 503 });
        return serverError(error);
    }
}

// POST { discordId }: promote a user to admin, seeded with the default permission set.
export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwnerSession(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const body = await req.json();
        const discordId = String(body?.discordId || "").trim();
        if (!discordId) {
            return NextResponse.json({ error: "กรุณาระบุ Discord ID" }, { status: 400 });
        }

        const user = await prisma.user.findUnique({ where: { discordId } });
        if (!user) {
            return NextResponse.json(
                { error: "ไม่พบผู้ใช้นี้ (ผู้ใช้ต้องเคย login เข้าเว็บอย่างน้อย 1 ครั้งก่อน)" },
                { status: 404 }
            );
        }
        if (user.role === "owner" || OWNER_DISCORD_IDS.includes(discordId)) {
            return NextResponse.json({ error: "ผู้ใช้นี้เป็น Owner อยู่แล้ว" }, { status: 400 });
        }

        const requested = Array.isArray(body?.permissions) ? body.permissions : DEFAULT_NEW_ADMIN_PERMISSIONS;

        await prisma.$transaction([
            prisma.user.update({ where: { discordId }, data: { role: "admin" } }),
            prisma.adminPermission.upsert({
                where: { userId: user.id },
                update: { permissions: serializePermissions(requested) },
                create: { userId: user.id, permissions: serializePermissions(requested) },
            }),
        ]);

        return NextResponse.json({ success: true });
    } catch (error: any) {
        console.error("Roles POST Error:", error);
        if (missingTable(error)) return NextResponse.json(SETUP_HINT, { status: 503 });
        if (staleClient(error)) return NextResponse.json(STALE_CLIENT_HINT, { status: 503 });
        return serverError(error);
    }
}

// PUT { discordId, permissions: string[] }: overwrite one admin's toggles.
export async function PUT(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwnerSession(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const body = await req.json();
        const discordId = String(body?.discordId || "").trim();
        const permissions = body?.permissions;

        if (!discordId) {
            return NextResponse.json({ error: "กรุณาระบุ Discord ID" }, { status: 400 });
        }
        if (!Array.isArray(permissions)) {
            return NextResponse.json({ error: "permissions ต้องเป็น array" }, { status: 400 });
        }

        const user = await prisma.user.findUnique({ where: { discordId } });
        if (!user) {
            return NextResponse.json({ error: "ไม่พบผู้ใช้นี้" }, { status: 404 });
        }
        if (user.role === "owner" || OWNER_DISCORD_IDS.includes(discordId)) {
            return NextResponse.json({ error: "Owner มีสิทธิ์ทั้งหมดอยู่แล้ว แก้ไขไม่ได้" }, { status: 400 });
        }
        if (user.role !== "admin") {
            return NextResponse.json({ error: "ผู้ใช้นี้ยังไม่ใช่ Admin" }, { status: 400 });
        }

        const value = serializePermissions(permissions);
        const saved = await prisma.adminPermission.upsert({
            where: { userId: user.id },
            update: { permissions: value },
            create: { userId: user.id, permissions: value },
        });

        return NextResponse.json({ success: true, permissions: parsePermissions(saved.permissions) });
    } catch (error: any) {
        console.error("Roles PUT Error:", error);
        if (missingTable(error)) return NextResponse.json(SETUP_HINT, { status: 503 });
        if (staleClient(error)) return NextResponse.json(STALE_CLIENT_HINT, { status: 503 });
        return serverError(error);
    }
}

// DELETE ?discordId=... : demote back to a normal user and drop their toggles.
export async function DELETE(req: Request) {
    const session = await getServerSession(authOptions);
    if (!isOwnerSession(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    try {
        const { searchParams } = new URL(req.url);
        const discordId = (searchParams.get("discordId") || "").trim();
        if (!discordId) {
            return NextResponse.json({ error: "กรุณาระบุ Discord ID" }, { status: 400 });
        }

        const user = await prisma.user.findUnique({ where: { discordId } });
        if (!user) {
            return NextResponse.json({ error: "ไม่พบผู้ใช้นี้" }, { status: 404 });
        }
        if (user.role === "owner" || OWNER_DISCORD_IDS.includes(discordId)) {
            return NextResponse.json({ error: "ไม่สามารถถอด Owner ได้" }, { status: 400 });
        }
        if (ADMIN_DISCORD_IDS.includes(discordId)) {
            return NextResponse.json(
                { error: "Admin คนนี้มาจาก ADMIN_DISCORD_IDS ใน env — ต้องลบออกจาก env ก่อน" },
                { status: 400 }
            );
        }

        await prisma.$transaction([
            prisma.user.update({ where: { discordId }, data: { role: "user" } }),
            prisma.adminPermission.deleteMany({ where: { userId: user.id } }),
        ]);

        return NextResponse.json({ success: true });
    } catch (error: any) {
        console.error("Roles DELETE Error:", error);
        if (missingTable(error)) return NextResponse.json(SETUP_HINT, { status: 503 });
        if (staleClient(error)) return NextResponse.json(STALE_CLIENT_HINT, { status: 503 });
        return serverError(error);
    }
}
