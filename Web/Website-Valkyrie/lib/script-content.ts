/**
 * Script bodies arrive from the admin UI already base64-encoded (`contentB64`)
 * so a web application firewall in front of the site cannot pattern-match the
 * Lua inside and 403 the upload. Base64 is also the storage format, so a valid
 * `contentB64` is stored verbatim. A plain-text `content` is still accepted for
 * older clients and encoded here.
 *
 * Returns the value to store, `undefined` when neither field was sent, or
 * `null` when `contentB64` was sent but is not base64.
 */
export function storedScriptContent(body: { content?: unknown; contentB64?: unknown }): string | null | undefined {
    if (typeof body.contentB64 === "string") {
        return /^[A-Za-z0-9+/]*={0,2}$/.test(body.contentB64) ? body.contentB64 : null;
    }
    if (typeof body.content === "string") {
        return Buffer.from(body.content).toString("base64");
    }
    return undefined;
}
