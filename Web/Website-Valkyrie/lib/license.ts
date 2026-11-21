// Shape of a shop product's whitelist licence, mirroring what the Discord bot
// writes into redeem_keys:
//   scope    -> map_name "*" (every map) or one specific map
//   duration -> duration_days NULL (permanent) or a number of days
//
// The Roblox place a licence unlocks is no longer stored here: the Luau loader
// maps PlaceId -> map name on its own, so the shop only ever deals in map names.

// Premier is never sold as a permanent licence — only an admin hands that out, by
// running /generatepremium with duration_days 0 in Discord. So the shop offers a
// permanent licence for single maps only.
export const LICENSE_TYPES = ["lifetime", "monthly", "premier"] as const;

export type LicenseType = (typeof LICENSE_TYPES)[number];

export const DEFAULT_DURATION_DAYS = 30;

export const EXPIRING_SOON_DAYS = 7;

export const MAX_ADD_DAYS = 3650;

/** A whole number of days an admin may add to a grant, or null when it isn't one. */
export function parseAddDays(value: unknown): number | null {
    const days = typeof value === "number" ? value : Number(String(value ?? "").trim() || NaN);
    return Number.isInteger(days) && days >= 1 && days <= MAX_ADD_DAYS ? days : null;
}

/** null = permanent. Rounds up, so a licence with hours left still reads as 1 day. */
export function daysLeft(expiresAt: Date | null, now: Date = new Date()): number | null {
    if (!expiresAt) return null;
    return Math.ceil((expiresAt.getTime() - now.getTime()) / (24 * 60 * 60 * 1000));
}

export function normalizeLicenseType(value: unknown): LicenseType {
    return LICENSE_TYPES.includes(value as LicenseType) ? (value as LicenseType) : "lifetime";
}

/** null = permanent. Anything unparseable falls back to the 30-day default. */
export function normalizeDurationDays(value: unknown): number | null {
    if (value === null || value === undefined || value === "") return null;
    const days = typeof value === "number" ? value : parseInt(String(value), 10);
    if (!Number.isInteger(days) || days < 1) return DEFAULT_DURATION_DAYS;
    return days;
}

export function isPremierType(licenseType: string): boolean {
    return licenseType === "premier";
}

export function isLifetimeType(licenseType: string): boolean {
    return licenseType === "lifetime";
}

export const LIFETIME_LABEL = "ถาวร";

/** Days behind a duration label, null for permanent, undefined when it isn't one. */
export function durationLabelToDays(label: string): number | null | undefined {
    if (label === LIFETIME_LABEL) return null;
    const match = /^(\d+) (วัน|เดือน|ปี)$/.exec(label);
    if (!match) return undefined;
    const days = Number(match[1]) * { วัน: 1, เดือน: 30, ปี: 365 }[match[2] as "วัน" | "เดือน" | "ปี"];
    return days >= 1 ? days : undefined;
}

export type PlanInput = {
    id?: string;
    duration: string;
    days: number | null;
    price: number;
    originalPrice: number | null;
};

/**
 * Validates the plan rows of the product form. `ownDuration` is the parent's
 * own duration, since the parent is a plan too and a buyer could not tell two
 * "7 วัน" options apart. A string result is the error to show the admin.
 */
export function parsePlans(value: unknown, ownDuration: string | null | undefined): PlanInput[] | string {
    if (!Array.isArray(value)) return "ข้อมูลตัวเลือกไม่ถูกต้อง";
    const seen = new Set(ownDuration ? [ownDuration] : []);
    const plans: PlanInput[] = [];
    for (const row of value) {
        const duration = String(row?.duration ?? "");
        const days = durationLabelToDays(duration);
        if (days === undefined) return `ระยะเวลา "${duration}" ไม่ถูกต้อง`;
        if (seen.has(duration)) return `ระยะเวลา "${duration}" ซ้ำกัน`;
        seen.add(duration);
        const price = Number(row?.price);
        if (row?.price === "" || !Number.isFinite(price) || price < 0) return `กรุณาใส่ราคาของตัวเลือก "${duration}"`;
        const original = row?.originalPrice ? Number(row.originalPrice) : null;
        if (original !== null && (!Number.isFinite(original) || original < 0)) return `ราคาเดิมของตัวเลือก "${duration}" ไม่ถูกต้อง`;
        plans.push({ id: row?.id ? String(row.id) : undefined, duration, days, price, originalPrice: original });
    }
    return plans;
}
