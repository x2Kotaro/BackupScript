// Script bodies travel as base64, encoded here in the browser. Raw Lua is
// full of strings a web application firewall pattern-matches as attacks
// (loadstring, HttpGet, getfenv, giant escaped blobs) and the WAF in front of
// the site answers those uploads with a bare 403 before they reach us.
// Base64 is the format the database stores anyway, so the server just keeps
// it as-is. Both directions go through UTF-8 so Thai text in comments
// survives the round trip.

export const scriptToBase64 = (text: string) => {
    const bytes = new TextEncoder().encode(text);
    let binary = '';
    for (let i = 0; i < bytes.length; i += 0x8000) {
        binary += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
    }
    return btoa(binary);
};

export const scriptFromBase64 = (encoded: string) => {
    try {
        const binary = atob(encoded);
        return new TextDecoder().decode(Uint8Array.from(binary, (c) => c.charCodeAt(0)));
    } catch {
        return encoded;
    }
};

// A reverse proxy rejecting an oversized upload answers with an HTML 413
// page, not JSON — so read the error defensively and say what happened.
export const scriptSaveError = async (res: Response, fallback: string) => {
    const data = await res.json().catch(() => null);
    if (data?.error) return data.error as string;
    if (res.status === 413) return 'ไฟล์สคริปต์ใหญ่เกินขีดจำกัดของเซิร์ฟเวอร์ (413)';
    return `${fallback} (HTTP ${res.status})`;
};
