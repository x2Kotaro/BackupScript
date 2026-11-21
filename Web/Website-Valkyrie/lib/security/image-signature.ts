/**
 * Checks an upload's leading bytes against the MIME type the browser claimed.
 *
 * `File.type` is whatever the client says it is: an HTML or script file can
 * be sent as `image/png`. Comparing the file signature means the stored bytes
 * really are the declared image format before they are served back.
 */

const startsWith = (buf: Uint8Array, bytes: number[], offset = 0) =>
    buf.length >= offset + bytes.length && bytes.every((b, i) => buf[offset + i] === b);

export function matchesImageSignature(buf: Uint8Array, mimeType: string): boolean {
    switch (mimeType) {
        case 'image/png':
            return startsWith(buf, [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
        case 'image/jpeg':
        case 'image/jpg':
            return startsWith(buf, [0xff, 0xd8, 0xff]);
        case 'image/gif':
            return startsWith(buf, [0x47, 0x49, 0x46, 0x38]); // "GIF8"
        case 'image/webp':
            // "RIFF" .... "WEBP"
            return startsWith(buf, [0x52, 0x49, 0x46, 0x46]) && startsWith(buf, [0x57, 0x45, 0x42, 0x50], 8);
        case 'image/svg+xml': {
            // SVG is text. Look for an <svg element near the start and refuse
            // the script-bearing features browsers would execute if the file
            // were ever opened directly.
            const head = new TextDecoder('utf-8', { fatal: false }).decode(buf.subarray(0, Math.min(buf.length, 4096)));
            if (!/<svg[\s>]/i.test(head)) return false;
            const whole = new TextDecoder('utf-8', { fatal: false }).decode(buf);
            return !/<script[\s>]|\son\w+\s*=|javascript:|<foreignObject[\s>]/i.test(whole);
        }
        default:
            return false;
    }
}
