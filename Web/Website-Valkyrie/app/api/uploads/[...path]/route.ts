import { NextResponse } from "next/server";
import { readFile, stat } from "fs/promises";
import path from "path";
import { LOCAL_UPLOAD_DIR } from "@/lib/storage";

/**
 * Serves images written by the local-disk fallback in `lib/storage.ts`.
 *
 * Only reached when R2 is unconfigured: with R2 set up, `uploadImage` returns an
 * absolute bucket URL and nothing points here. Files live outside `public/`
 * because that directory is a build-time input — a file written into it after
 * the build is not reliably served — so the read happens at request time.
 */

const CONTENT_TYPES: Record<string, string> = {
    jpg: "image/jpeg",
    png: "image/png",
    gif: "image/gif",
    webp: "image/webp",
    svg: "image/svg+xml",
};

const PREFIXES = new Set(["products", "categories", "reviews"]);

// Generated names only: `<digits>-<hex>.<ext>`, matching the key built in
// uploadImage. Anything else is not a file this app wrote, and matching the
// exact shape is what makes traversal (`..`, absolute paths, nested segments)
// unrepresentable rather than something to strip.
const FILENAME = /^\d+-[0-9a-f]{12}\.(jpg|png|gif|webp|svg)$/;

export async function GET(
    _req: Request,
    { params }: { params: Promise<{ path: string[] }> }
) {
    const segments = (await params).path;

    if (segments.length !== 2) {
        return NextResponse.json({ error: "Not found" }, { status: 404 });
    }

    const [prefix, filename] = segments;
    const match = FILENAME.exec(filename);

    if (!PREFIXES.has(prefix) || !match) {
        return NextResponse.json({ error: "Not found" }, { status: 404 });
    }

    const filePath = path.join(LOCAL_UPLOAD_DIR, prefix, filename);

    try {
        const info = await stat(filePath);
        if (!info.isFile()) {
            return NextResponse.json({ error: "Not found" }, { status: 404 });
        }

        // Read whole rather than stream: uploads are capped at 5MB, and a Node
        // stream is not a web ReadableStream, so handing one to NextResponse
        // needs a conversion that buys nothing at this size.
        const bytes = await readFile(filePath);

        return new NextResponse(bytes, {
            headers: {
                "Content-Type": CONTENT_TYPES[match[1]],
                "Content-Length": String(info.size),
                // Keys are unique per upload, so the bytes at a URL never change.
                "Cache-Control": "public, max-age=31536000, immutable",
                // An uploaded SVG is a script-bearing document served from this
                // origin. `nosniff` pins the declared type and the empty policy
                // stops it executing anything if opened directly.
                "X-Content-Type-Options": "nosniff",
                "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; sandbox",
            },
        });
    } catch {
        return NextResponse.json({ error: "Not found" }, { status: 404 });
    }
}
