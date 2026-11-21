export const MAX_IMAGE_BYTES = 5 * 1024 * 1024;

export type ImageUploadResult = { ok: true; url: string } | { ok: false; error?: string; tooLarge?: boolean };

/**
 * Uploads to object storage and returns only the URL. Reading the file into a
 * base64 data URL instead (the old behaviour) stored the whole image inside
 * the row, so every query that selected `image` carried the image itself.
 */
export async function uploadAdminImage(file: File, prefix: 'products' | 'categories'): Promise<ImageUploadResult> {
    if (file.size > MAX_IMAGE_BYTES) return { ok: false, tooLarge: true };

    const body = new FormData();
    body.append('file', file);
    body.append('prefix', prefix);

    const res = await fetch('/api/admin/upload', { method: 'POST', body });
    const data = await res.json().catch(() => null);
    if (!res.ok || typeof data?.url !== 'string') return { ok: false, error: data?.error };
    return { ok: true, url: data.url };
}
