import { PutObjectCommand, S3Client } from "@aws-sdk/client-s3"
import { randomBytes } from "crypto"
import { mkdir, writeFile } from "fs/promises"
import path from "path"

/**
 * ══ Image storage (Cloudflare R2) ══
 *
 * Images used to be base64 data URLs in `@db.LongText` columns. That put the
 * bytes of every image inside every database row that referenced it, so any
 * query touching those columns paid the full image size — and the bytes then
 * travelled out through the app server on every response instead of being
 * served once from a CDN. This module stores the file once in R2 and keeps only
 * a URL in the database.
 *
 * R2 speaks the S3 API, so the AWS SDK is the client. Egress from R2 is free
 * and served from Cloudflare's edge, which is the point: those bytes stop
 * counting against origin transfer and against any host bandwidth quota.
 *
 * R2 is optional. With none of these set, uploads fall back to local disk (see
 * LOCAL_UPLOAD_DIR below) so a fresh checkout works without a Cloudflare
 * account; set all five to get object storage.
 *
 * Environment:
 *   R2_ACCOUNT_ID         Cloudflare account id (the endpoint host)
 *   R2_ACCESS_KEY_ID      R2 API token pair
 *   R2_SECRET_ACCESS_KEY
 *   R2_BUCKET             bucket name
 *   R2_PUBLIC_URL         public base URL of the bucket, no trailing slash
 *                         (r2.dev subdomain, or a custom domain on the bucket)
 */

const ALLOWED_TYPES: Record<string, string> = {
    "image/jpeg": "jpg",
    "image/png": "png",
    "image/gif": "gif",
    "image/webp": "webp",
    "image/svg+xml": "svg",
}

export const MAX_IMAGE_BYTES = 5 * 1024 * 1024

export function isAllowedImageType(type: string): boolean {
    return type in ALLOWED_TYPES
}

/**
 * Local-disk fallback, used only when R2 is unconfigured.
 *
 * The directory sits outside `public/` and is served by `/api/uploads/[...path]`
 * rather than by the static handler: `public/` is a build-time input, so a file
 * written into it after the build is not reliably served, and a request-time
 * route is the same on every host. This is a development and single-host
 * stopgap — the bytes leave through the app server on every view, which is
 * exactly what R2 exists to avoid, and a host with an ephemeral filesystem
 * loses the files on redeploy. Set the R2_* variables to get the real path.
 */
export const LOCAL_UPLOAD_DIR =
    process.env.UPLOAD_DIR || path.join(process.cwd(), "uploads")

/** True when every R2 variable is present, so callers can pick a storage backend. */
export function isR2Configured(): boolean {
    return Boolean(
        process.env.R2_ACCOUNT_ID &&
        process.env.R2_ACCESS_KEY_ID &&
        process.env.R2_SECRET_ACCESS_KEY &&
        process.env.R2_BUCKET &&
        process.env.R2_PUBLIC_URL,
    )
}

/** Throws at call time, not import time, so a missing var fails one request. */
function readConfig() {
    const accountId = process.env.R2_ACCOUNT_ID
    const accessKeyId = process.env.R2_ACCESS_KEY_ID
    const secretAccessKey = process.env.R2_SECRET_ACCESS_KEY
    const bucket = process.env.R2_BUCKET
    const publicUrl = process.env.R2_PUBLIC_URL

    if (!accountId || !accessKeyId || !secretAccessKey || !bucket || !publicUrl) {
        throw new Error(
            "R2 storage is not configured. Set R2_ACCOUNT_ID, R2_ACCESS_KEY_ID, " +
            "R2_SECRET_ACCESS_KEY, R2_BUCKET and R2_PUBLIC_URL.",
        )
    }

    return { accountId, accessKeyId, secretAccessKey, bucket, publicUrl: publicUrl.replace(/\/$/, "") }
}

let client: S3Client | null = null

function getClient(accountId: string, accessKeyId: string, secretAccessKey: string) {
    if (!client) {
        client = new S3Client({
            region: "auto",
            endpoint: `https://${accountId}.r2.cloudflarestorage.com`,
            credentials: { accessKeyId, secretAccessKey },
        })
    }
    return client
}

/**
 * Store one image and return its public URL.
 *
 * `prefix` groups objects by what they belong to ("products", "categories",
 * "reviews") so the bucket stays browsable and a stray object is traceable.
 * The key is random rather than derived from the original filename: two admins
 * uploading `logo.png` must not overwrite each other, and a caller-supplied
 * name is a path-traversal vector.
 */
export async function uploadImage(
    body: Buffer,
    contentType: string,
    prefix: "products" | "categories" | "reviews" = "products",
): Promise<string> {
    const ext = ALLOWED_TYPES[contentType]
    if (!ext) throw new Error(`Unsupported image type: ${contentType}`)
    if (body.byteLength > MAX_IMAGE_BYTES) throw new Error("Image exceeds 5MB limit")

    const key = `${prefix}/${Date.now()}-${randomBytes(6).toString("hex")}.${ext}`

    if (!isR2Configured()) {
        const destination = path.join(LOCAL_UPLOAD_DIR, prefix)
        await mkdir(destination, { recursive: true })
        await writeFile(path.join(LOCAL_UPLOAD_DIR, key), body)
        return `/api/uploads/${key}`
    }

    const { accountId, accessKeyId, secretAccessKey, bucket, publicUrl } = readConfig()

    await getClient(accountId, accessKeyId, secretAccessKey).send(
        new PutObjectCommand({
            Bucket: bucket,
            Key: key,
            Body: body,
            ContentType: contentType,
            // Objects are immutable — a new upload gets a new key — so they can be
            // cached for a year. This is what keeps repeat views off the origin.
            CacheControl: "public, max-age=31536000, immutable",
        }),
    )

    return `${publicUrl}/${key}`
}
