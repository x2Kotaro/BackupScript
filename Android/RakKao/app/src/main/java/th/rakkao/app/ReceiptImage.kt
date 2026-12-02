package th.rakkao.app

import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.net.Uri
import android.widget.Toast
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import androidx.core.content.FileProvider
import androidx.core.content.res.ResourcesCompat
import org.json.JSONArray
import java.io.File
import java.text.DecimalFormat
import java.text.DecimalFormatSymbols
import java.util.Calendar
import java.util.Locale
import kotlin.math.roundToLong

// ---- ยอดเงินเป็นตัวหนังสือ (บาทถ้วน)

private val thDigit = listOf("", "หนึ่ง", "สอง", "สาม", "สี่", "ห้า", "หก", "เจ็ด", "แปด", "เก้า")
private val thPlace = listOf("", "สิบ", "ร้อย", "พัน", "หมื่น", "แสน")

private fun readSix(n: Long, hasHigher: Boolean): String {
    val s = n.toString()
    return buildString {
        s.forEachIndexed { i, c ->
            val d = c - '0'
            val pos = s.length - 1 - i
            when {
                d == 0 -> Unit
                pos == 0 && d == 1 && (s.length > 1 || hasHigher) -> append("เอ็ด")
                pos == 1 && d == 1 -> append("สิบ")
                pos == 1 && d == 2 -> append("ยี่สิบ")
                else -> append(thDigit[d]).append(thPlace[pos])
            }
        }
    }
}

private fun thaiNumberText(n: Long): String {
    if (n == 0L) return "ศูนย์"
    val millions = n / 1_000_000
    val head = if (millions > 0) thaiNumberText(millions) + "ล้าน" else ""
    return head + readSix(n % 1_000_000, millions > 0)
}

fun bahtText(amount: Double): String {
    val satangTotal = (amount * 100).roundToLong()
    val baht = satangTotal / 100
    val satang = satangTotal % 100
    return when {
        satang == 0L -> thaiNumberText(baht) + "บาทถ้วน"
        baht == 0L -> readSix(satang, false) + "สตางค์"
        else -> thaiNumberText(baht) + "บาท" + readSix(satang, false) + "สตางค์"
    }
}

// ---- receipt picture: a paper slip, black ink only

private val sym = DecimalFormatSymbols(Locale.US)
private val money = DecimalFormat("#,##0.00", sym)
private val kgFmt = DecimalFormat("#,##0.##", sym)
private val cashFmt = DecimalFormat("#,##0", sym)
private val monthsShort = listOf("ม.ค.", "ก.พ.", "มี.ค.", "เม.ย.", "พ.ค.", "มิ.ย.", "ก.ค.", "ส.ค.", "ก.ย.", "ต.ค.", "พ.ย.", "ธ.ค.")

private const val DESK = 0xFFE9ECF0.toInt()
private const val PAPER = 0xFFFFFDF8.toInt()
private const val INK = 0xFF262626.toInt()
private const val INK_SOFT = 0xFF6B6B6B.toInt()
private const val STAMP = 0xFF2E5A94.toInt()

private class ReceiptItem(val name: String, val weight: Double, val price: Double, val lots: List<Double>) {
    val amount get() = wholeBaht(weight * price)
}

private fun parseItems(json: String): List<ReceiptItem> {
    val arr = JSONArray(json)
    return (0 until arr.length()).map { i ->
        val o = arr.getJSONObject(i)
        val lots = o.optJSONArray("lots")?.let { l -> (0 until l.length()).map { l.getDouble(it) } }.orEmpty()
        ReceiptItem(o.getString("name"), o.getDouble("weight"), o.getDouble("price"), lots)
    }
}

/**
 * Draws the receipt as a photo-like paper slip: torn zig-zag edges, faint paper grain, black ink.
 * Layout follows the shop's own sketch: shop name on top, "ชื่อ  12 กก. = 170.00" per line, a rule, then the total in words.
 */
fun renderReceipt(context: Context, receipt: ReceiptEntity, shop: Map<String, String>): Bitmap {
    val regular = ResourcesCompat.getFont(context, R.font.line_seed_sans_th_regular) ?: Typeface.DEFAULT
    val bold = ResourcesCompat.getFont(context, R.font.line_seed_sans_th_bold) ?: Typeface.DEFAULT_BOLD
    fun ink(size: Float, face: Typeface = regular, align: Paint.Align = Paint.Align.LEFT, color: Int = INK) =
        TextPaint(Paint.ANTI_ALIAS_FLAG).apply { textSize = size; this.color = color; typeface = face; textAlign = align }

    val w = 1080
    val margin = 90f                       // desk around the paper
    val left = margin; val right = w - margin
    val pad = 56f                          // inside the paper
    val x0 = left + pad; val x1 = right - pad
    val cx = w / 2f
    val items = parseItems(receipt.itemsJson)

    val small = ink(27f, color = INK_SOFT)
    val address = StaticLayout.Builder.obtain(shop["address"].orEmpty(), 0, shop["address"].orEmpty().length, ink(27f, color = INK_SOFT), (x1 - x0).toInt())
        .setAlignment(Layout.Alignment.ALIGN_CENTER).setLineSpacing(2f, 1f).build()
    val rowH = items.map { if (it.lots.size > 1) 132f else 100f }
    val paperTop = 70f
    val contentH = 840 + 66 + address.height + rowH.sum()   // sum of the vertical steps below + bottom margin
    val paperBottom = paperTop + contentH
    val h = (paperBottom + 80).toInt()

    val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
    val c = Canvas(bmp)
    c.drawColor(DESK)

    // paper with torn edges and a soft shadow
    val tooth = 22f
    val paper = Path().apply {
        moveTo(left, paperTop)
        var x = left
        while (x < right) { lineTo(minOf(x + tooth / 2, right), paperTop - 11); lineTo(minOf(x + tooth, right), paperTop); x += tooth }
        lineTo(right, paperBottom)
        x = right
        while (x > left) { lineTo(maxOf(x - tooth / 2, left), paperBottom + 11); lineTo(maxOf(x - tooth, left), paperBottom); x -= tooth }
        close()
    }
    c.drawPath(paper, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = PAPER; setShadowLayer(26f, 0f, 10f, 0x33000000) })
    val grain = Paint().apply { color = 0x0A000000 }
    val rnd = java.util.Random(receipt.id.hashCode().toLong())
    c.save(); c.clipPath(paper)
    repeat(9000) { c.drawCircle(left + rnd.nextFloat() * (right - left), paperTop - 12 + rnd.nextFloat() * (contentH + 24), 1.1f, grain) }
    c.restore()

    val dashed = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = INK; strokeWidth = 2.5f; pathEffect = DashPathEffect(floatArrayOf(14f, 10f), 0f) }
    val solid = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = INK; strokeWidth = 3f }
    fun rule(y: Float, p: Paint = dashed) = c.drawLine(x0, y, x1, y, p)

    // shop
    var y = paperTop + 70 + 34
    c.drawText(shop["shop"].orEmpty(), cx, y, ink(58f, bold, Paint.Align.CENTER))
    y += 46
    c.drawText(shop["branch"].orEmpty(), cx, y, ink(30f, align = Paint.Align.CENTER))
    y += 22
    c.save(); c.translate(x0, y); address.draw(c); c.restore()
    y += address.height + 36
    c.drawText("โทร ${shop["phone"].orEmpty()}", cx, y, ink(27f, align = Paint.Align.CENTER, color = INK_SOFT))
    y += 40
    rule(y)

    // receipt info
    y += 56
    c.drawText("ใบรับซื้อ", cx, y, ink(40f, bold, Paint.Align.CENTER))
    val cal = Calendar.getInstance().apply { timeInMillis = receipt.createdAt }
    val date = "%d %s %d  %02d:%02d น.".format(cal.get(Calendar.DAY_OF_MONTH), monthsShort[cal.get(Calendar.MONTH)], cal.get(Calendar.YEAR) + 543, cal.get(Calendar.HOUR_OF_DAY), cal.get(Calendar.MINUTE))
    y += 48
    c.drawText("เลขที่ ${receipt.id}", x0, y, ink(28f)); c.drawText(date, x1, y, ink(28f, align = Paint.Align.RIGHT))
    y += 40
    c.drawText("ผู้ขาย ${receipt.customer}", x0, y, ink(28f))
    if (receipt.phone != "—") c.drawText("โทร ${receipt.phone}", x1, y, ink(28f, align = Paint.Align.RIGHT))
    y += 30
    rule(y)

    // column heads
    val colWeight = x0 + (x1 - x0) * .64f
    val colEq = colWeight + 34
    y += 46
    c.drawText("รายการ", x0, y, small); c.drawText("น้ำหนัก", colWeight, y, ink(27f, align = Paint.Align.RIGHT, color = INK_SOFT)); c.drawText("จำนวนเงิน", x1, y, ink(27f, align = Paint.Align.RIGHT, color = INK_SOFT))
    y += 10

    // items — "เหล็ก   12 กก.  =  170.00"
    val nameP = ink(36f, bold)
    val weightP = ink(36f, align = Paint.Align.RIGHT)
    val amountP = ink(36f, bold, Paint.Align.RIGHT)
    items.forEachIndexed { i, item ->
        val base = y + 50
        val name = TextUtils.ellipsize(item.name, nameP, colWeight - x0 - weightP.measureText("0,000.00 กก.") - 10, TextUtils.TruncateAt.END).toString()
        c.drawText(name, x0, base, nameP)
        c.drawText("${kgFmt.format(item.weight)} กก.", colWeight, base, weightP)
        c.drawText("=", colEq, base, ink(36f, align = Paint.Align.CENTER))
        c.drawText(cashFmt.format(item.amount), x1, base, amountP)
        c.drawText("@ ${money.format(item.price)} บาท/กก.", x0 + 4, base + 36, small)
        if (item.lots.size > 1) {
            val lots = TextUtils.ellipsize("ชั่ง ${item.lots.size} ครั้ง: " + item.lots.joinToString(" + ") { kgFmt.format(it) }, small, x1 - x0, TextUtils.TruncateAt.END).toString()
            c.drawText(lots, x0 + 4, base + 70, small)
        }
        y += rowH[i]
    }

    // total under a solid rule, like the sketch
    y += 30
    rule(y, solid); rule(y + 7, solid)
    y += 78
    c.drawText("รวม", x0, y, ink(40f, bold))
    c.drawText("${kgFmt.format(items.sumOf { it.weight })} กก.", colWeight, y, ink(32f, align = Paint.Align.RIGHT, color = INK_SOFT))
    val bahtP = ink(32f, bold, Paint.Align.RIGHT)
    c.drawText("บาท", x1, y + 4, bahtP)
    c.drawText(cashFmt.format(wholeBaht(receipt.total)), x1 - bahtP.measureText("บาท") - 12, y + 4, ink(60f, bold, Paint.Align.RIGHT))
    y += 64
    c.drawText("(${bahtText(wholeBaht(receipt.total))})", x1, y, ink(32f, bold, Paint.Align.RIGHT))
    y += 34

    // rubber stamp, slightly crooked
    c.save()
    c.rotate(-12f, x0 + 120, y - 20)
    val stampP = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = STAMP; alpha = 170; style = Paint.Style.STROKE; strokeWidth = 5f }
    val stampBox = RectF(x0 + 10, y - 66, x0 + 230, y + 14)
    c.drawRoundRect(stampBox, 14f, 14f, stampP)
    c.drawRoundRect(RectF(stampBox.left + 8, stampBox.top + 8, stampBox.right - 8, stampBox.bottom - 8), 9f, 9f, stampP.apply { strokeWidth = 2f })
    c.drawText("จ่ายแล้ว", stampBox.centerX(), stampBox.centerY() + 15, ink(42f, bold, Paint.Align.CENTER, STAMP).apply { alpha = 170 })
    c.restore()

    y += 50
    rule(y)
    y += 64
    c.drawText("ขอบคุณที่ใช้บริการ", cx, y, ink(32f, bold, Paint.Align.CENTER))
    y += 42
    c.drawText("กรุณาเก็บใบนี้ไว้เป็นหลักฐาน", cx, y, ink(26f, align = Paint.Align.CENTER, color = INK_SOFT))
    return bmp
}

/** The only two ways the shop sends receipts. Facebook goes to Messenger first (to reach a person), then the Facebook app. */
enum class ShareTarget(val label: String, val icon: Int, val packages: List<String>) {
    Line("LINE", R.drawable.ic_line, listOf("jp.naver.line.android")),
    Facebook("Facebook", R.drawable.ic_facebook, listOf("com.facebook.orca", "com.facebook.katana", "com.facebook.mlite")),
}

/**
 * Renders the receipt and hands it straight to LINE or Facebook.
 * The PNG only lives in the app cache long enough to be handed over; the previous one is wiped each time.
 */
fun shareReceiptImage(context: Context, receipt: ReceiptEntity, shop: Map<String, String>, target: ShareTarget) {
    val pm = context.packageManager
    val pkg = target.packages.firstOrNull { pm.getLaunchIntentForPackage(it) != null }
    if (pkg == null) {
        Toast.makeText(context, "เครื่องนี้ยังไม่มีแอป ${target.label}", Toast.LENGTH_LONG).show()
        val store = Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=${target.packages.first()}")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        runCatching { context.startActivity(store) }
        return
    }
    val dir = File(context.cacheDir, "share").apply { deleteRecursively(); mkdirs() }
    val file = File(dir, "${receipt.id}.png")
    val bmp = renderReceipt(context, receipt, shop)
    file.outputStream().use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it) }
    bmp.recycle()
    val uri = FileProvider.getUriForFile(context, "${context.packageName}.share", file)
    val send = Intent(Intent.ACTION_SEND).apply {
        type = "image/png"
        setPackage(pkg)
        putExtra(Intent.EXTRA_STREAM, uri)
        clipData = ClipData.newRawUri(receipt.id, uri)
        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }
    runCatching { context.startActivity(send) }.onFailure {
        Toast.makeText(context, "เปิด ${target.label} ไม่ได้ ลองใหม่อีกครั้ง", Toast.LENGTH_LONG).show()
    }
}

/** Clears any receipt picture left from the last share. */
fun clearSharedReceipts(context: Context) {
    File(context.cacheDir, "share").deleteRecursively()
}
