/**
 * Strict readers for untrusted request input.
 *
 * Why this exists: `await req.json()` hands back whatever the client sent, and
 * several routes passed those fields straight into Prisma. Prisma treats an
 * object in a `where` as a filter, so `{"orderId": {"not": ""}}` in place of a
 * string turns "this order" into "any order" — an operator injection that
 * TypeScript can't see because the body is `any`. Every reader here accepts
 * exactly one primitive shape and throws `InputError` otherwise, so a route
 * either gets a clean value or answers 400.
 *
 * Raw SQL is a separate rule: use the tagged `prisma.$queryRaw\`...\`` /
 * `$executeRaw` forms (values become bound parameters) and never the `*Unsafe`
 * variants with interpolated strings.
 */

export class InputError extends Error {
    field: string;

    constructor(field: string, message: string) {
        super(`${field}: ${message}`);
        this.name = 'InputError';
        this.field = field;
    }
}

const FORBIDDEN_KEYS = new Set(['__proto__', 'constructor', 'prototype']);

/**
 * Parses a JSON request body. Keys that could reach Object.prototype are
 * dropped while parsing, and anything over `maxBytes` is refused before it is
 * parsed. Returns `null` for a missing or malformed body.
 */
export async function readJson<T = Record<string, unknown>>(
    req: Request,
    { maxBytes = 1_000_000 }: { maxBytes?: number } = {},
): Promise<T | null> {
    const declared = Number(req.headers.get('content-length'));
    if (Number.isFinite(declared) && declared > maxBytes) return null;

    let text: string;
    try {
        text = await req.text();
    } catch {
        return null;
    }
    if (!text || text.length > maxBytes) return null;

    try {
        return JSON.parse(text, (key, value) => (FORBIDDEN_KEYS.has(key) ? undefined : value)) as T;
    } catch {
        return null;
    }
}

/** True for a plain JSON object (not null, not an array). */
export function isRecord(value: unknown): value is Record<string, unknown> {
    return typeof value === 'object' && value !== null && !Array.isArray(value);
}

type StringOpts = { max?: number; min?: number; pattern?: RegExp; trim?: boolean };

/** A string, length-limited; rejects objects, arrays, numbers. */
export function str(value: unknown, field: string, { max = 1000, min = 0, pattern, trim = true }: StringOpts = {}): string {
    if (typeof value !== 'string') throw new InputError(field, 'must be a string');
    const out = trim ? value.trim() : value;
    if (out.length < min) throw new InputError(field, `must be at least ${min} characters`);
    if (out.length > max) throw new InputError(field, `must be at most ${max} characters`);
    if (pattern && !pattern.test(out)) throw new InputError(field, 'has an invalid format');
    // Control characters other than tab / newline have no business in user text
    // and are a common way to smuggle content past log and display filters.
    if (/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/.test(out)) throw new InputError(field, 'contains control characters');
    return out;
}

/** `str`, but `undefined` / `null` / `''` come back as `null`. */
export function optionalStr(value: unknown, field: string, opts: StringOpts = {}): string | null {
    if (value === undefined || value === null || value === '') return null;
    const out = str(value, field, opts);
    return out === '' ? null : out;
}

// Database ids here are cuid/uuid/numeric strings. Anything else (operators,
// paths, quotes, whitespace) is not an id.
const ID_PATTERN = /^[A-Za-z0-9_-]{1,64}$/;

/** A record id: a short alphanumeric string, never an object. */
export function id(value: unknown, field = 'id'): string {
    return str(value, field, { max: 64, min: 1, pattern: ID_PATTERN });
}

/** A Discord snowflake (17-20 digits). */
export function discordId(value: unknown, field = 'discordId'): string {
    const raw = typeof value === 'number' ? String(value) : value;
    return str(raw, field, { min: 17, max: 20, pattern: /^\d{17,20}$/ });
}

/** An integer within [min, max]. Accepts numeric strings such as "5". */
export function int(value: unknown, field: string, { min = Number.MIN_SAFE_INTEGER, max = Number.MAX_SAFE_INTEGER } = {}): number {
    const n = typeof value === 'string' && value.trim() !== '' ? Number(value) : value;
    if (typeof n !== 'number' || !Number.isInteger(n)) throw new InputError(field, 'must be an integer');
    if (n < min || n > max) throw new InputError(field, `must be between ${min} and ${max}`);
    return n;
}

/** A finite number within [min, max]. Accepts numeric strings. */
export function num(value: unknown, field: string, { min = -Infinity, max = Infinity } = {}): number {
    const n = typeof value === 'string' && value.trim() !== '' ? Number(value) : value;
    if (typeof n !== 'number' || !Number.isFinite(n)) throw new InputError(field, 'must be a number');
    if (n < min || n > max) throw new InputError(field, `must be between ${min} and ${max}`);
    return n;
}

/** A real boolean (not "true", not 1). */
export function bool(value: unknown, field: string): boolean {
    if (typeof value !== 'boolean') throw new InputError(field, 'must be true or false');
    return value;
}

/** One of a fixed set of string values. */
export function oneOf<T extends string>(value: unknown, field: string, allowed: readonly T[]): T {
    if (typeof value !== 'string' || !(allowed as readonly string[]).includes(value)) {
        throw new InputError(field, `must be one of: ${allowed.join(', ')}`);
    }
    return value as T;
}

/** An absolute http(s) URL. Rejects javascript:, data:, file: and relative paths. */
export function httpUrl(value: unknown, field: string, { max = 2048, httpsOnly = true } = {}): string {
    const raw = str(value, field, { max, min: 1 });
    let url: URL;
    try {
        url = new URL(raw);
    } catch {
        throw new InputError(field, 'must be a URL');
    }
    const ok = httpsOnly ? url.protocol === 'https:' : url.protocol === 'https:' || url.protocol === 'http:';
    if (!ok) throw new InputError(field, httpsOnly ? 'must be an https URL' : 'must be an http(s) URL');
    return url.toString();
}

/** An array of at most `max` items, each validated by `item`. */
export function arrayOf<T>(value: unknown, field: string, item: (v: unknown, f: string) => T, { max = 50 } = {}): T[] {
    if (!Array.isArray(value)) throw new InputError(field, 'must be an array');
    if (value.length > max) throw new InputError(field, `must have at most ${max} items`);
    return value.map((v, i) => item(v, `${field}[${i}]`));
}

/**
 * Escapes `%`, `_` and `\` so user text matches literally inside a SQL LIKE
 * pattern (MySQL's default escape character is the backslash). The value is
 * still passed as a bound parameter — this only stops it acting as a wildcard.
 */
export function escapeLike(value: string): string {
    return value.replace(/[\\%_]/g, (c) => `\\${c}`);
}

/** Turns an InputError into a 400 body; rethrows anything else. */
export function inputErrorMessage(error: unknown): string | null {
    return error instanceof InputError ? error.message : null;
}
