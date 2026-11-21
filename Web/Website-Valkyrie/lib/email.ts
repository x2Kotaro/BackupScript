import nodemailer, { type Transporter } from "nodemailer";

/**
 * Owner alerts by email, sent through Gmail SMTP with an App Password.
 *
 * .env (all three required, otherwise mail is skipped with a warning):
 *   SMTP_USER=you@gmail.com             the Gmail account that sends
 *   SMTP_APP_PASSWORD=xxxx xxxx xxxx xxxx  Google Account > Security > App passwords
 *   FOUNDER_ALERT_EMAIL=you@gmail.com    where alerts go (comma-separate for several)
 *
 * Every value that reaches a mail comes from a person (admin names, notes), so
 * the subject is stripped of line breaks (header injection) and the HTML body
 * escapes everything it interpolates (HTML injection into the mail client).
 */

let transport: Transporter | null = null;

function getTransport() {
    const user = process.env.SMTP_USER;
    const pass = process.env.SMTP_APP_PASSWORD;
    if (!user || !pass) return null;
    transport ??= nodemailer.createTransport({
        host: "smtp.gmail.com",
        port: 465,
        secure: true,
        auth: { user, pass: pass.replace(/\s+/g, "") },
    });
    return transport;
}

export function escapeHtml(value: unknown): string {
    return String(value ?? "")
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
        .replace(/'/g, "&#39;");
}

const oneLine = (value: string) => value.replace(/[\r\n]+/g, " ").trim().slice(0, 200);

/** The Founder's alert address(es), or [] when unset. */
export function founderEmails(): string[] {
    return (process.env.FOUNDER_ALERT_EMAIL || "")
        .split(",")
        .map((s) => s.trim())
        .filter((s) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(s));
}

/**
 * Sends a table of label/value rows to the Founder. Never throws: an alert that
 * fails is logged, and the action it reports on is not rolled back by it.
 * Returns whether the mail was handed to Gmail.
 */
export async function sendFounderAlert(subject: string, heading: string, rows: [string, unknown][], footer?: string): Promise<boolean> {
    const to = founderEmails();
    const mailer = getTransport();
    if (!mailer || to.length === 0) {
        console.warn("[email] SMTP_USER / SMTP_APP_PASSWORD / FOUNDER_ALERT_EMAIL not set; alert not sent:", oneLine(subject));
        return false;
    }

    const tableRows = rows
        .map(([label, value]) =>
            `<tr><td style="padding:6px 12px;color:#71717a;white-space:nowrap">${escapeHtml(label)}</td>` +
            `<td style="padding:6px 12px;color:#111827;font-weight:600">${escapeHtml(value)}</td></tr>`)
        .join("");
    const html =
        `<div style="font-family:Arial,sans-serif;max-width:560px">` +
        `<h2 style="color:#111827">${escapeHtml(heading)}</h2>` +
        `<table style="border-collapse:collapse;background:#f9fafb;border:1px solid #e5e7eb">${tableRows}</table>` +
        (footer ? `<p style="color:#52525b;font-size:13px">${escapeHtml(footer)}</p>` : "") +
        `<p style="color:#a1a1aa;font-size:12px">Valkyrie Hub security alert</p></div>`;
    const text = [heading, "", ...rows.map(([l, v]) => `${l}: ${String(v ?? "")}`), "", footer || ""].join("\n");

    try {
        await mailer.sendMail({
            from: `"Valkyrie Hub Alert" <${process.env.SMTP_USER}>`,
            to,
            subject: oneLine(subject),
            text,
            html,
        });
        return true;
    } catch (error) {
        console.error("[email] alert failed:", error);
        return false;
    }
}
