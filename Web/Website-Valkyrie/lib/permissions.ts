// Per-admin permissions.
//
// The Owner (env OWNER_DISCORD_IDS) always holds every permission and is the only
// one who can hand them out. An admin holds whatever the Owner toggled on for them,
// stored as a JSON array on AdminPermission.permissions.
//
// Admins that predate this feature have no row at all. Rather than locking them out
// mid-shift, a missing row means "everything" — the Owner tightens it deliberately.

export type PermissionKey =
    | "dashboard"
    | "products"
    | "categories"
    | "customers"
    | "scripts"
    | "orders"
    | "restock"
    | "finance"
    | "settings";

export const PERMISSIONS: {
    key: PermissionKey;
    labelTh: string;
    labelEn: string;
    descTh: string;
    descEn: string;
}[] = [
        {
            key: "dashboard",
            labelTh: "แดชบอร์ด",
            labelEn: "Dashboard",
            descTh: "ดูสถิติยอดขาย กราฟ และภาพรวมร้าน",
            descEn: "View sales stats, charts and store overview",
        },
        {
            key: "products",
            labelTh: "จัดการสินค้า",
            labelEn: "Products",
            descTh: "เพิ่ม แก้ไข ลบสินค้า",
            descEn: "Create, edit and delete products",
        },
        {
            key: "categories",
            labelTh: "จัดการหมวดหมู่",
            labelEn: "Categories",
            descTh: "เพิ่ม แก้ไข ลบหมวดหมู่สินค้า",
            descEn: "Create, edit and delete categories",
        },
        {
            key: "customers",
            labelTh: "จัดการลูกค้า",
            labelEn: "Customers",
            descTh: "ดูข้อมูลลูกค้า แก้ไขยอดเงิน",
            descEn: "View customers and adjust balances",
        },
        {
            key: "scripts",
            labelTh: "จัดการสคริปต์",
            labelEn: "Scripts",
            descTh: "เพิ่ม แก้ไข ลบสคริปต์",
            descEn: "Create, edit and delete scripts",
        },
        {
            key: "orders",
            labelTh: "ประวัติคำสั่งซื้อ",
            labelEn: "Orders",
            descTh: "ดูรายการสั่งซื้อทั้งหมด",
            descEn: "View all orders",
        },
        {
            key: "restock",
            labelTh: "เติมสต็อก / Gen Key",
            labelEn: "Restock / Generate Keys",
            descTh: "สร้างคีย์ใหม่และเติมสต็อกสินค้า",
            descEn: "Generate new keys and restock products",
        },
        {
            key: "finance",
            labelTh: "การเงิน",
            labelEn: "Finance",
            descTh: "ดูรายรับรายจ่าย ส่วนแบ่งกำไรของตัวเอง",
            descEn: "View income/expense and own revenue share",
        },
        {
            key: "settings",
            labelTh: "ตั้งค่าระบบ",
            labelEn: "Settings",
            descTh: "แก้ไขการตั้งค่าเว็บไซต์",
            descEn: "Change site settings",
        },
    ];

export const ALL_PERMISSION_KEYS: PermissionKey[] = PERMISSIONS.map((p) => p.key);

/** Permissions given to a freshly promoted admin. */
export const DEFAULT_NEW_ADMIN_PERMISSIONS: PermissionKey[] = ["dashboard", "orders", "customers"];

export function isPermissionKey(value: unknown): value is PermissionKey {
    return typeof value === "string" && (ALL_PERMISSION_KEYS as string[]).includes(value);
}

/** Parses the stored JSON blob, dropping anything that is no longer a real key. */
export function parsePermissions(raw: string | null | undefined): PermissionKey[] {
    if (!raw) return [];
    try {
        const parsed = JSON.parse(raw);
        if (!Array.isArray(parsed)) return [];
        return parsed.filter(isPermissionKey);
    } catch {
        return [];
    }
}

export function serializePermissions(keys: unknown): string {
    const list = Array.isArray(keys) ? keys.filter(isPermissionKey) : [];
    // De-duplicate while keeping the canonical order.
    return JSON.stringify(ALL_PERMISSION_KEYS.filter((k) => list.includes(k)));
}

export function sessionPermissions(session: any): PermissionKey[] {
    const list = (session?.user as any)?.permissions;
    return Array.isArray(list) ? list.filter(isPermissionKey) : [];
}

export function isOwnerSession(session: any): boolean {
    return !!session?.user && (session.user as any).isOwner === true;
}

export function isAdminSession(session: any): boolean {
    return !!session?.user && (session.user as any).isAdmin === true;
}

/** Owner passes everything; an admin needs the specific toggle. */
export function hasPermission(session: any, key: PermissionKey): boolean {
    if (!isAdminSession(session)) return false;
    if (isOwnerSession(session)) return true;
    return sessionPermissions(session).includes(key);
}

export const PERMISSION_DENIED_MESSAGE = "คุณไม่มีสิทธิ์ใช้งานส่วนนี้ (ติดต่อ Owner เพื่อขอสิทธิ์)";
