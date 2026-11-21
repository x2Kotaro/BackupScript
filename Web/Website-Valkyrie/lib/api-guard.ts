import { NextResponse } from "next/server";
import {
    PERMISSION_DENIED_MESSAGE,
    hasPermission,
    isAdminSession,
    isOwnerSession,
    type PermissionKey,
} from "@/lib/permissions";

/**
 * Admin route guard. Returns a response to send back, or null when the caller may proceed.
 *
 *   const denied = guardAdmin(session, "products");
 *   if (denied) return denied;
 *
 * Passing several keys means "any of these" — used by shared endpoints such as upload.
 * The Owner always passes; an admin needs the toggle the Owner gave them.
 */
export function guardAdmin(session: any, ...keys: PermissionKey[]): NextResponse | null {
    if (!isAdminSession(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    if (keys.length > 0 && !keys.some((key) => hasPermission(session, key))) {
        return NextResponse.json({ error: PERMISSION_DENIED_MESSAGE }, { status: 403 });
    }
    return null;
}

/** Owner-only routes (role management, key logs, settings). */
export function guardOwner(session: any): NextResponse | null {
    if (!isOwnerSession(session)) {
        return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    return null;
}
