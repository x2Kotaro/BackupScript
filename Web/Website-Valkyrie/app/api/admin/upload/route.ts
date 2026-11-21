import { getServerSession } from "next-auth/next";
import { authOptions } from "@/lib/auth";
import { guardAdmin } from "@/lib/api-guard";
import { NextResponse } from "next/server";
import { isAllowedImageType, MAX_IMAGE_BYTES, uploadImage } from "@/lib/storage";
import { matchesImageSignature } from "@/lib/security/image-signature";

/**
 * Admin image upload.
 *
 * Writes to Cloudflare R2 rather than `public/uploads`. Writing into the
 * deployed bundle only ever worked on a host with a writable, persistent disk:
 * on serverless the filesystem is read-only, and even where the write succeeds
 * the file is lost on the next deploy. R2 also serves the bytes from its own
 * edge, so uploaded images no longer travel through this app at view time.
 */
export async function POST(req: Request) {
    const session = await getServerSession(authOptions);
    const denied = guardAdmin(session, "products", "categories", "scripts");
    if (denied) return denied;

    try {
        const formData = await req.formData();
        const file = formData.get("file") as File | null;
        const rawPrefix = formData.get("prefix");
        const prefix =
            rawPrefix === "categories" || rawPrefix === "reviews" ? rawPrefix : "products";

        if (!file) {
            return NextResponse.json({ error: "No file provided" }, { status: 400 });
        }

        if (!isAllowedImageType(file.type)) {
            return NextResponse.json(
                { error: "Invalid file type. Allowed: JPG, PNG, GIF, WEBP, SVG" },
                { status: 400 }
            );
        }

        if (file.size > MAX_IMAGE_BYTES) {
            return NextResponse.json(
                { error: "File too large. Maximum size: 5MB" },
                { status: 400 }
            );
        }

        const buffer = Buffer.from(await file.arrayBuffer());

        // file.type is only what the browser claimed. Check the bytes really
        // are that image format (and that an SVG carries no script) before storing.
        if (!matchesImageSignature(buffer, file.type)) {
            return NextResponse.json(
                { error: "File content does not match its image type" },
                { status: 400 }
            );
        }

        const url = await uploadImage(buffer, file.type, prefix);

        // `path` is kept as the response field name so existing callers that read
        // it keep working; it now holds an absolute URL instead of a site path.
        return NextResponse.json({ path: url, url }, { status: 201 });
    } catch (error) {
        console.error("Upload error:", error);
        return NextResponse.json({ error: "Upload failed" }, { status: 500 });
    }
}
