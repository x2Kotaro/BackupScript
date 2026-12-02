package th.rakkao.app

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

enum class Category(val title: String) { Metal("โลหะ"), Paper("กระดาษ"), Plastic("พลาสติก"), Glass("แก้ว"), Other("อื่นๆ") }

enum class Art { Rebar, Sheet, Coil, Cable, Faucet, Can, Pot, Ingot, Box, Paper, Pet, Basket, Pipe, Bag, Glass, Battery, Motor }

data class Stock(val name: String, val price: Double, val category: Category, val art: Art, val tint: Color)

val initialStock = listOf(
    Stock("เหล็กหนา", 8.5, Category.Metal, Art.Rebar, Color(0xFF6F7C8C)),
    Stock("เหล็กบาง", 6.5, Category.Metal, Art.Sheet, Color(0xFF8592A2)),
    Stock("ทองแดง", 248.0, Category.Metal, Art.Coil, Color(0xFFC27A50)),
    Stock("ทองแดงช็อต", 225.0, Category.Metal, Art.Coil, Color(0xFFA4653F)),
    Stock("ทองเหลือง", 150.0, Category.Metal, Art.Faucet, Color(0xFFC59E45)),
    Stock("อะลูมิเนียม", 42.0, Category.Metal, Art.Pot, Color(0xFF94A1B0)),
    Stock("กระป๋องอะลูมิเนียม", 38.0, Category.Metal, Art.Can, Color(0xFF7F98B5)),
    Stock("สแตนเลส", 30.0, Category.Metal, Art.Pot, Color(0xFF8C98A6)),
    Stock("ตะกั่ว", 45.0, Category.Metal, Art.Ingot, Color(0xFF6B7280)),
    Stock("สายไฟ", 70.0, Category.Metal, Art.Cable, Color(0xFF4F5B6B)),
    Stock("กระดาษลัง", 3.2, Category.Paper, Art.Box, Color(0xFFB59670)),
    Stock("กระดาษขาวดำ", 5.0, Category.Paper, Art.Paper, Color(0xFF7D8BA0)),
    Stock("หนังสือพิมพ์", 4.0, Category.Paper, Art.Paper, Color(0xFF9A9183)),
    Stock("กระดาษรวม", 1.5, Category.Paper, Art.Paper, Color(0xFFA8956F)),
    Stock("ขวด PET ใส", 7.0, Category.Plastic, Art.Pet, Color(0xFF5E9FB2)),
    Stock("ขวด PET สี", 4.0, Category.Plastic, Art.Pet, Color(0xFF5E9A78)),
    Stock("พลาสติกคละ", 4.0, Category.Plastic, Art.Basket, Color(0xFF8781B0)),
    Stock("พลาสติกกรอบ", 6.0, Category.Plastic, Art.Basket, Color(0xFF6C8DBF)),
    Stock("ท่อ PVC", 3.0, Category.Plastic, Art.Pipe, Color(0xFF7894AA)),
    Stock("ถุงพลาสติก", 2.0, Category.Plastic, Art.Bag, Color(0xFF9A8DB6)),
    Stock("ขวดแก้วใส", 1.5, Category.Glass, Art.Glass, Color(0xFF6FA6B0)),
    Stock("ขวดแก้วสี", 1.0, Category.Glass, Art.Glass, Color(0xFF6A9670)),
    Stock("แบตเตอรี่", 25.0, Category.Other, Art.Battery, Color(0xFF586A86)),
    Stock("มอเตอร์", 12.0, Category.Other, Art.Motor, Color(0xFF7A6E8C)),
)

fun stockFor(name: String) = initialStock.find { it.name == name }

/** Square picture of a material: tinted tile with a flat illustration. */
@Composable
fun MaterialImage(art: Art, tint: Color, size: Dp, modifier: Modifier = Modifier, corner: Dp = 12.dp, height: Dp = size) {
    Box(modifier.size(size, height).background(lerp(tint, Color.White, .84f), RoundedCornerShape(corner))) {
        Canvas(Modifier.fillMaxSize().padding(height * .05f)) { drawArt(art, tint) }
    }
}

private class Pen(val u: Float) {
    val path = Path()
    fun m(x: Float, y: Float) = path.moveTo(x * u, y * u)
    fun l(x: Float, y: Float) = path.lineTo(x * u, y * u)
    fun q(x1: Float, y1: Float, x2: Float, y2: Float) = path.quadraticTo(x1 * u, y1 * u, x2 * u, y2 * u)
    fun z() = path.close()
}

private fun DrawScope.drawArt(art: Art, base: Color) {
    val u = size.minDimension / 48f
    translate(left = (size.width - size.minDimension) / 2, top = (size.height - size.minDimension) / 2) { drawArtUnit(art, base, u) }
}

private fun DrawScope.drawArtUnit(art: Art, base: Color, u: Float) {
    val dk = lerp(base, Color.Black, .32f)
    val lt = lerp(base, Color.White, .45f)
    val shine = Color.White.copy(alpha = .45f)
    fun shape(c: Color, b: Pen.() -> Unit) = drawPath(Pen(u).apply(b).path, c)
    fun outline(c: Color, w: Float, b: Pen.() -> Unit) = drawPath(Pen(u).apply(b).path, c, style = Stroke(w * u, cap = StrokeCap.Round))
    fun rr(x: Float, y: Float, w: Float, h: Float, r: Float, c: Color) = drawRoundRect(c, Offset(x * u, y * u), Size(w * u, h * u), CornerRadius(r * u))
    fun ci(x: Float, y: Float, r: Float, c: Color, stroke: Float = 0f) =
        if (stroke > 0) drawCircle(c, r * u, Offset(x * u, y * u), style = Stroke(stroke * u)) else drawCircle(c, r * u, Offset(x * u, y * u))
    fun ln(x1: Float, y1: Float, x2: Float, y2: Float, c: Color, w: Float) = drawLine(c, Offset(x1 * u, y1 * u), Offset(x2 * u, y2 * u), w * u, StrokeCap.Round)
    fun shadow(y: Float = 44f, w: Float = 30f) = drawOval(Color.Black.copy(alpha = .08f), Offset((24 - w / 2) * u, (y - 2) * u), Size(w * u, 4 * u))

    when (art) {
        Art.Rebar -> {
            shadow()
            listOf(14f to 35f, 24f to 35f, 34f to 35f, 19f to 26f, 29f to 26f, 24f to 17f).forEach { (x, y) ->
                ci(x, y, 5.4f, base); ci(x, y, 5.4f, dk, 1.3f); ci(x, y, 2.2f, dk); ci(x - 1.6f, y - 1.8f, 1.2f, shine)
            }
        }
        Art.Sheet -> {
            shadow(43f, 34f)
            shape(base) { m(6f, 30f); l(30f, 40f); l(42f, 17f); l(18f, 7f); z() }
            for (i in 1..4) { val t = i / 5f; ln(6 + 24 * t, 30 + 10 * t, 18 + 24 * t, 7 + 10 * t, dk, 1.6f) }
            ln(18f, 7f, 42f, 17f, lt, 1.6f)
        }
        Art.Coil -> {
            shadow()
            for (i in 0..5) drawOval(if (i % 2 == 0) base else dk, Offset((9f + i * 4.2f) * u, 11f * u), Size(9f * u, 26f * u), style = Stroke(2.6f * u))
            outline(base, 2.6f) { m(36f, 30f); q(42f, 34f, 43f, 41f) }
            ci(43f, 41f, 1.6f, lt)
        }
        Art.Cable -> {
            shadow()
            ci(21f, 21f, 12.5f, base, 4.2f); ci(21f, 21f, 6.5f, dk, 4.2f)
            outline(base, 4.2f) { m(31f, 29f); q(36f, 36f, 39f, 38f) }
            rr(37f, 35f, 7f, 6f, 1.5f, Color(0xFFC27A50))
        }
        Art.Faucet -> {
            shadow()
            rr(3f, 16f, 7f, 13f, 2f, dk)
            rr(8f, 18f, 26f, 9f, 3f, base)
            rr(27f, 18f, 8f, 18f, 3f, base)
            rr(26f, 34f, 10f, 4f, 1.5f, dk)
            rr(18.5f, 11f, 4f, 8f, 1f, dk)
            rr(12f, 7f, 17f, 4.5f, 2.2f, base)
            ln(11f, 20f, 30f, 20f, shine, 1.4f)
        }
        Art.Can -> {
            shadow(45f, 22f)
            rr(14f, 9f, 20f, 33f, 4f, base)
            rr(14f, 20f, 20f, 10f, 0f, dk.copy(alpha = .45f))
            rr(14f, 7f, 20f, 5f, 2.5f, lt)
            rr(14f, 39f, 20f, 4f, 2f, dk)
            drawOval(dk, Offset(21f * u, 7.6f * u), Size(6f * u, 2.6f * u))
            rr(17.5f, 13f, 2.6f, 25f, 1.3f, shine)
        }
        Art.Pot -> {
            shadow(42f, 34f)
            rr(3f, 22f, 8f, 4.5f, 2.2f, dk); rr(37f, 22f, 8f, 4.5f, 2.2f, dk)
            rr(9f, 19f, 30f, 20f, 6f, base)
            rr(7f, 16f, 34f, 5.5f, 2.7f, lt)
            rr(13f, 24f, 2.8f, 11f, 1.4f, shine)
        }
        Art.Ingot -> {
            shadow(42f, 36f)
            shape(base) { m(6f, 38f); l(42f, 38f); l(37f, 29f); l(11f, 29f); z() }
            shape(lt) { m(11f, 29f); l(37f, 29f); l(35f, 26f); l(13f, 26f); z() }
            shape(base) { m(12f, 25f); l(36f, 25f); l(32f, 16f); l(16f, 16f); z() }
            shape(lt) { m(16f, 16f); l(32f, 16f); l(30.5f, 13f); l(17.5f, 13f); z() }
            ln(6f, 38f, 42f, 38f, dk, 1.4f); ln(12f, 25f, 36f, 25f, dk, 1.4f)
        }
        Art.Box -> {
            shadow(44f, 32f)
            shape(lt) { m(24f, 7f); l(41f, 15f); l(24f, 23f); l(7f, 15f); z() }
            shape(base) { m(7f, 15f); l(24f, 23f); l(24f, 42f); l(7f, 34f); z() }
            shape(dk) { m(24f, 23f); l(41f, 15f); l(41f, 34f); l(24f, 42f); z() }
            ln(15.5f, 11f, 32.5f, 19f, Color(0xFFEFE2C8), 3.2f)
        }
        Art.Paper -> {
            shadow(44f, 30f)
            rotate(-9f, Offset(24f * u, 26f * u)) { rr(10f, 11f, 27f, 31f, 2f, dk) }
            rotate(5f, Offset(24f * u, 26f * u)) { rr(11f, 10f, 27f, 31f, 2f, base) }
            rr(10.5f, 8f, 27f, 31f, 2f, Color.White)
            rr(10.5f, 8f, 27f, 31f, 2f, base.copy(alpha = .18f))
            rr(14f, 12f, 20f, 5f, 1f, dk.copy(alpha = .75f))
            listOf(21f, 25f, 29f, 33f).forEach { y -> ln(14.5f, y, if (y == 33f) 26f else 33.5f, y, dk.copy(alpha = .5f), 1.6f) }
        }
        Art.Pet, Art.Glass -> {
            val glass = art == Art.Glass
            shadow(45f, 22f)
            if (glass) rr(20.5f, 3f, 7f, 13f, 2f, base) else { rr(19.5f, 3f, 9f, 5f, 1.5f, dk); rr(21f, 8f, 6f, 5f, 1f, lt) }
            val body: Pen.() -> Unit = { m(21f, if (glass) 15f else 12.5f); q(13f, 17f, 13f, 24f); l(13f, 41f); q(13f, 44f, 16f, 44f); l(32f, 44f); q(35f, 44f, 35f, 41f); l(35f, 24f); q(35f, 17f, 27f, if (glass) 15f else 12.5f); z() }
            shape(base.copy(alpha = if (glass) .85f else .5f), body)
            drawPath(Pen(u).apply(body).path, base, style = Stroke(1.4f * u))
            rr(13f, 27f, 22f, 8f, 0f, if (glass) lt.copy(alpha = .7f) else base)
            rr(16.5f, 18f, 2.6f, 22f, 1.3f, shine)
        }
        Art.Basket -> {
            shadow(43f, 30f)
            shape(base) { m(9f, 16f); l(39f, 16f); l(35f, 40f); l(13f, 40f); z() }
            rr(6f, 12.5f, 36f, 5.5f, 2.7f, dk)
            listOf(21f, 27.5f, 34f).forEachIndexed { row, y ->
                val inset = row * 1.2f
                for (i in 0..2) rr(13.5f + inset + i * 7.6f - inset * i * .5f, y, 5.5f, 3.4f, 1.5f, lt.copy(alpha = .75f))
            }
        }
        Art.Pipe -> {
            shadow(43f, 36f)
            listOf(12f, 27f).forEachIndexed { i, y ->
                val x = 5f + i * 4f
                rr(x, y, 28f, 10f, 0f, if (i == 0) base else lt)
                ln(x, y + 2.5f, x + 28f, y + 2.5f, shine, 1.4f)
                drawOval(lerp(base, Color.White, .2f), Offset((x + 24f) * u, y * u), Size(8f * u, 10f * u))
                drawOval(dk, Offset((x + 26f) * u, (y + 2.4f) * u), Size(4f * u, 5.2f * u))
            }
        }
        Art.Bag -> {
            shadow(45f, 28f)
            drawOval(dk, Offset(14f * u, 6f * u), Size(8f * u, 16f * u), style = Stroke(2.6f * u))
            drawOval(dk, Offset(26f * u, 6f * u), Size(8f * u, 16f * u), style = Stroke(2.6f * u))
            shape(base) { m(9f, 17f); l(39f, 17f); l(37f, 41f); q(37f, 43f, 35f, 43f); l(13f, 43f); q(11f, 43f, 11f, 41f); z() }
            outline(lt, 1.4f) { m(17f, 24f); q(20f, 30f, 17f, 37f) }
            outline(lt, 1.4f) { m(29f, 23f); q(32f, 28f, 30f, 34f) }
        }
        Art.Battery -> {
            shadow(44f, 34f)
            rr(12f, 9f, 6f, 6f, 1f, dk); rr(30f, 9f, 6f, 6f, 1f, dk)
            rr(7f, 15f, 34f, 26f, 3f, base)
            rr(7f, 15f, 34f, 5f, 2f, dk)
            ln(12f, 29f, 18f, 29f, lt, 2.2f); ln(15f, 26f, 15f, 32f, lt, 2.2f)
            ln(30f, 29f, 36f, 29f, lt, 2.2f)
        }
        Art.Motor -> {
            shadow(44f, 34f)
            rr(12f, 36f, 22f, 4.5f, 1.5f, dk)
            rr(8f, 13f, 26f, 24f, 5f, base)
            for (x in listOf(13f, 17.5f, 22f, 26.5f)) ln(x, 16f, x, 34f, dk.copy(alpha = .6f), 1.6f)
            rr(32f, 16.5f, 6f, 17f, 2f, dk)
            rr(38f, 23f, 6.5f, 4f, 1f, lt)
        }
    }
}
