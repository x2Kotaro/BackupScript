// Minimal EMVCo PromptPay QR payload builder (no external deps).
// Produces the string that a bank app decodes to a pre-filled PromptPay transfer.

function tlv(id: string, value: string): string {
  return id + value.length.toString().padStart(2, "0") + value;
}

// PromptPay merchant account sub-tag for the target (phone / national id / e-wallet).
function formatTarget(input: string): string | null {
  const d = input.replace(/\D/g, "");
  if (/^0\d{9}$/.test(d)) {
    // phone: 0812345678 -> 0066812345678 (13 digits)
    return tlv("01", ("66" + d.slice(1)).padStart(13, "0"));
  }
  if (/^\d{13}$/.test(d)) return tlv("02", d); // national / tax id
  if (/^\d{15}$/.test(d)) return tlv("03", d); // e-wallet id
  return null;
}

function crc16(str: string): string {
  let crc = 0xffff;
  for (let i = 0; i < str.length; i++) {
    crc ^= str.charCodeAt(i) << 8;
    for (let j = 0; j < 8; j++) {
      crc = (crc & 0x8000) ? ((crc << 1) ^ 0x1021) : (crc << 1);
      crc &= 0xffff;
    }
  }
  return crc.toString(16).toUpperCase().padStart(4, "0");
}

// Build a one-time PromptPay payload with the amount locked in.
export function buildPromptPayPayload(target: string, amount: number): string | null {
  const acc = formatTarget(target);
  if (!acc) return null;

  const merchant = tlv("29", tlv("00", "A000000677010111") + acc);
  let payload =
    tlv("00", "01") +   // payload format indicator
    tlv("01", "12") +   // point of initiation: 12 = dynamic (one-time, amount locked)
    merchant +
    tlv("53", "764") +  // currency THB
    tlv("54", amount.toFixed(2)) +
    tlv("58", "TH");    // country
  payload += "6304";    // CRC tag + length, value appended next
  return payload + crc16(payload);
}
