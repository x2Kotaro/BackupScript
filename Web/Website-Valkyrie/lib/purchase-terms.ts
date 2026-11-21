/**
 * The purchase agreement for a product: its own terms from Dashboard > Product
 * (one rule per line), or these defaults when none are set. Shown on the
 * product page under the details, so the buyer reads them before the confirm
 * dialog asks them to accept.
 */
export const DEFAULT_PURCHASE_TERMS = [
    "สินค้าดิจิทัลเมื่อสั่งซื้อแล้วไม่สามารถขอคืนเงินได้ทุกกรณี",
    "ห้ามแชร์ ขายต่อ หรือเผยแพร่คีย์ให้ผู้อื่น หากตรวจพบจะถูกระงับสิทธิ์ทันที",
    "ทางเรามีสิทธิ์ที่จะ Discontinued (เลิกทำสคริปต์) ทุกแมพที่เราวางจำหน่าย",
]

export function purchaseTerms(terms?: string | null): string[] {
    const lines = (terms || "")
        .split("\n")
        .map((l) => l.trim())
        .filter(Boolean)
    return lines.length > 0 ? lines : DEFAULT_PURCHASE_TERMS
}
