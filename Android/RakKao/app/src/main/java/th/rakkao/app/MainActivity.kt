package th.rakkao.app

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items as gridItems
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.Clear
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.KeyboardArrowUp
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Share
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlinx.coroutines.launch
import java.text.DecimalFormat
import java.text.DecimalFormatSymbols
import java.util.Calendar
import java.util.Locale
import kotlin.math.max
import kotlin.math.roundToLong

// ---- palette: ผ้าคราม (Thai indigo) on soft paper, gold only as a hairline accent
private val Kram = Color(0xFF1F3B66)
private val KramMid = Color(0xFF2E5A94)
private val KramSoft = Color(0xFFE7EEF8)
private val KramLine = Color(0xFFD6E0ED)
private val Paper = Color(0xFFF3F6FA)
private val Ink = Color(0xFF1A2333)
private val Muted = Color(0xFF5E6B80)
private val Gold = Color(0xFFC9A55F)
private val Danger = Color(0xFFB04A4A)
private val LineSeed = FontFamily(Font(R.font.line_seed_sans_th_regular, FontWeight.Normal), Font(R.font.line_seed_sans_th_bold, FontWeight.Bold))

private val shopDefaults = mapOf(
    "shop" to "บ้านของเก่า",
    "branch" to "สาขาร่มเกล้า",
    "phone" to "02 123 4567",
    "address" to "99/12 ถนนร่มเกล้า แขวงคลองสามประเวศ เขตลาดกระบัง กรุงเทพฯ",
)

private enum class Screen(val title: String) { Home("หน้าร้าน"), Buy("รับซื้อ"), Receipts("ใบรับซื้อ"), Prices("ราคา"), Reports("รายงาน"), Settings("ตั้งค่าร้าน") }

// ---- formatting
private val us = DecimalFormatSymbols(Locale.US)
private val moneyFormat = DecimalFormat("#,##0.00", us)
private val kgFormat = DecimalFormat("#,##0.##", us)
private val plainFormat = DecimalFormat("0.##", us)
private fun baht(v: Double) = "฿" + moneyFormat.format(v)          // prices per kg keep satang
private val cashFormat = DecimalFormat("#,##0", us)
private fun cash(v: Double) = "฿" + cashFormat.format(wholeBaht(v))  // money paid: whole baht, satang dropped
private fun kg(v: Double) = kgFormat.format(v)
private fun plain(v: Double) = plainFormat.format(v)
private fun r2(v: Double) = (v * 100).roundToLong() / 100.0
private val thaiDigits = "๐๑๒๓๔๕๖๗๘๙"
private fun thaiNum(n: Int) = n.toString().map { thaiDigits[it - '0'] }.joinToString("")
private val monthsFull = listOf("มกราคม", "กุมภาพันธ์", "มีนาคม", "เมษายน", "พฤษภาคม", "มิถุนายน", "กรกฎาคม", "สิงหาคม", "กันยายน", "ตุลาคม", "พฤศจิกายน", "ธันวาคม")
private val monthsShort = listOf("ม.ค.", "ก.พ.", "มี.ค.", "เม.ย.", "พ.ค.", "มิ.ย.", "ก.ค.", "ส.ค.", "ก.ย.", "ต.ค.", "พ.ย.", "ธ.ค.")
private val weekdays = listOf("อาทิตย์", "จันทร์", "อังคาร", "พุธ", "พฤหัสบดี", "ศุกร์", "เสาร์")
private fun cal(ms: Long) = Calendar.getInstance().apply { timeInMillis = ms }
private fun thaiDateLong(ms: Long) = cal(ms).let { "วัน${weekdays[it.get(Calendar.DAY_OF_WEEK) - 1]}ที่ ${it.get(Calendar.DAY_OF_MONTH)} ${monthsFull[it.get(Calendar.MONTH)]} ${it.get(Calendar.YEAR) + 543}" }
private fun thaiDate(ms: Long) = cal(ms).let { "${it.get(Calendar.DAY_OF_MONTH)} ${monthsShort[it.get(Calendar.MONTH)]} ${it.get(Calendar.YEAR) + 543}" }
private fun clock(ms: Long) = cal(ms).let { "%02d:%02d น.".format(it.get(Calendar.HOUR_OF_DAY), it.get(Calendar.MINUTE)) }
private fun dayKey(ms: Long) = cal(ms).let { it.get(Calendar.YEAR) * 1000 + it.get(Calendar.DAY_OF_YEAR) }
private fun dayLabel(ms: Long): String {
    val now = System.currentTimeMillis()
    return when (dayKey(ms)) {
        dayKey(now) -> "วันนี้"
        dayKey(now - 86_400_000L) -> "เมื่อวาน"
        else -> thaiDate(ms)
    }
}

private fun ReceiptEntity.lines(): List<PurchaseLine> {
    val arr = org.json.JSONArray(itemsJson)
    return (0 until arr.length()).map { arr.getJSONObject(it).let { o -> PurchaseLine(o.getString("name"), o.getDouble("weight"), o.getDouble("price"), o.optJSONArray("lots")?.let { l -> (0 until l.length()).map { l.getDouble(it) } }.orEmpty()) } }
}

/** Matches Thai/English names ignoring spaces and case, e.g. "pet" finds "ขวด PET ใส". */
private fun Stock.matches(query: String): Boolean {
    val q = query.replace(" ", "").lowercase()
    return q.isEmpty() || name.replace(" ", "").lowercase().contains(q) || category.title.contains(q)
}

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.light(android.graphics.Color.WHITE, android.graphics.Color.WHITE),
        )
        super.onCreate(savedInstanceState)
        clearSharedReceipts(this)
        val db = ShopDatabase.get(this)
        setContent { ShopApp(db) }
    }
}

private fun themedTypography(): Typography {
    val t = Typography()
    fun TextStyle.f() = copy(fontFamily = LineSeed)
    return Typography(
        t.displayLarge.f(), t.displayMedium.f(), t.displaySmall.f(), t.headlineLarge.f(), t.headlineMedium.f(), t.headlineSmall.f(),
        t.titleLarge.f(), t.titleMedium.f(), t.titleSmall.f(), t.bodyLarge.f(), t.bodyMedium.f(), t.bodySmall.f(),
        t.labelLarge.f(), t.labelMedium.f(), t.labelSmall.f(),
    )
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ShopApp(db: ShopDatabase) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val snackbar = remember { SnackbarHostState() }
    val receipts by db.dao().receipts().collectAsStateWithLifecycle(initialValue = emptyList())
    val savedSettings by db.dao().settings().collectAsStateWithLifecycle(initialValue = emptyList())
    val storedProducts by db.dao().products().collectAsStateWithLifecycle(initialValue = null)
    var screen by remember { mutableStateOf(Screen.Home) }
    var lines by remember { mutableStateOf(emptyList<PurchaseLine>()) }
    var editing by remember { mutableStateOf<Stock?>(null) }
    var cartOpen by remember { mutableStateOf(false) }
    var customer by remember { mutableStateOf("") }
    var phone by remember { mutableStateOf("") }
    var shownReceipt by remember { mutableStateOf<ReceiptEntity?>(null) }
    val shop = remember(savedSettings) { shopDefaults + savedSettings.associate { it.key to it.value } }
    val stock = remember(storedProducts) { initialStock.map { s -> storedProducts?.find { it.name == s.name }?.let { s.copy(price = it.price) } ?: s } }
    val frequent = remember(receipts, stock) {
        val used = receipts.flatMap { it.lines() }.groupingBy { it.name }.eachCount()
        stock.sortedByDescending { used[it.name] ?: 0 }
    }
    LaunchedEffect(storedProducts) {
        val saved = storedProducts ?: return@LaunchedEffect
        val missing = initialStock.filter { s -> saved.none { it.name == s.name } }
        if (missing.isNotEmpty()) db.dao().saveProducts(missing.map { ProductEntity(it.name, it.price) })
    }

    val isSub = screen == Screen.Reports || screen == Screen.Settings
    BackHandler(enabled = screen != Screen.Home) { screen = Screen.Home }

    fun saveLots(product: Stock, lots: List<Double>) {
        val line = PurchaseLine(product.name, r2(lots.sum()), product.price, lots)
        lines = when {
            lots.isEmpty() -> lines.filter { it.name != product.name }
            lines.any { it.name == product.name } -> lines.map { if (it.name == product.name) line else it }
            else -> lines + line
        }
    }

    fun complete() {
        if (lines.isEmpty()) return
        val receipt = ReceiptEntity(
            "RK-${System.currentTimeMillis().toString().takeLast(6)}",
            customer.trim().ifBlank { "ลูกค้าทั่วไป" }, phone.trim().ifBlank { "—" },
            r2(lines.sumOf { it.amount }), lines.toStorageJson(), System.currentTimeMillis(),
        )
        scope.launch { db.dao().addReceipt(receipt); cartOpen = false; shownReceipt = receipt; lines = emptyList(); customer = ""; phone = "" }
    }

    MaterialTheme(
        colorScheme = lightColorScheme(primary = KramMid, onPrimary = Color.White, background = Paper, surface = Color.White, onBackground = Ink, onSurface = Ink, outline = KramLine),
        typography = themedTypography(),
    ) {
        Scaffold(
            containerColor = Paper,
            contentWindowInsets = WindowInsets(0, 0, 0, 0),
            topBar = {
                if (isSub) Header(shop, screen.title, onBack = { screen = Screen.Home }, onSettings = {})
                else Header(shop, null, onBack = null, onSettings = { screen = Screen.Settings })
            },
            bottomBar = { if (!WindowInsets.isImeVisible) BottomNav(if (isSub) Screen.Home else screen) { screen = it } },
            snackbarHost = { SnackbarHost(snackbar) },
        ) { inset ->
            Box(Modifier.fillMaxSize().padding(inset).imePadding()) {
                when (screen) {
                    Screen.Home -> HomeScreen(receipts, frequent, onNavigate = { screen = it }, onReceipt = { shownReceipt = it })
                    Screen.Buy -> BuyScreen(stock, lines, onPick = { editing = it }, onOpenCart = { cartOpen = true })
                    Screen.Receipts -> ReceiptsScreen(receipts) { shownReceipt = it }
                    Screen.Prices -> PricesScreen(stock) { name, price -> scope.launch { db.dao().saveProducts(listOf(ProductEntity(name, price))) } }
                    Screen.Reports -> ReportsScreen(receipts)
                    Screen.Settings -> SettingsScreen(shop) { values ->
                        scope.launch { db.dao().saveSettings(values.map { ShopSettingEntity(it.key, it.value) }); snackbar.showSnackbar("บันทึกข้อมูลร้านแล้ว") }
                    }
                }
            }
        }
        if (cartOpen) CartSheet(
            lines, customer, phone, { customer = it }, { phone = it },
            onEdit = { name -> stock.find { it.name == name }?.let { editing = it } },
            onRemove = { name -> lines = lines.filter { it.name != name } },
            onComplete = ::complete, onDismiss = { cartOpen = false },
        )
        editing?.let { product ->
            WeightDialog(product, lines.find { it.name == product.name }?.lots.orEmpty(), onSave = { saveLots(product, it); editing = null }, onDismiss = { editing = null })
        }
        shownReceipt?.let { receipt ->
            ReceiptDialog(receipt, shop, onDismiss = { shownReceipt = null }, onShare = { target -> shareReceiptImage(context, receipt, shop, target) })
        }
    }
}

// ---- shared pieces

private fun DrawScope.prajamyam(color: Color) {
    val step = 34.dp.toPx()
    val r = 7.dp.toPx()
    val stroke = Stroke(1.dp.toPx())
    var row = 0
    var y = step / 2
    while (y < size.height + step) {
        var x = if (row % 2 == 0) step / 2 else step
        while (x < size.width + step) {
            val diamond = Path().apply { moveTo(x, y - r); lineTo(x + r, y); lineTo(x, y + r); lineTo(x - r, y); close() }
            drawPath(diamond, color, style = stroke)
            drawCircle(color, r * .22f, Offset(x, y))
            listOf(Offset(0f, -1f), Offset(1f, 0f), Offset(0f, 1f), Offset(-1f, 0f)).forEach { d ->
                drawCircle(color, r * .28f, Offset(x + d.x * r * 1.45f, y + d.y * r * 1.45f), style = stroke)
            }
            x += step
        }
        y += step
        row++
    }
}

private val CardShape = RoundedCornerShape(18.dp)
private fun Modifier.card(shape: RoundedCornerShape = CardShape) = fillMaxWidth().clip(shape).background(Color.White).border(1.dp, KramLine, shape)

@Composable
private fun Thumb(name: String, size: Dp, corner: Dp = 12.dp) {
    val s = stockFor(name)
    if (s != null) MaterialImage(s.art, s.tint, size, corner = corner)
    else Box(Modifier.size(size).background(KramSoft, RoundedCornerShape(corner)))
}

@Composable
private fun ShopSeal(size: Dp = 42.dp) {
    Box(
        Modifier.size(size).border(1.5.dp, Gold, CircleShape).padding(3.dp).border(0.75.dp, Gold.copy(alpha = .55f), CircleShape),
        contentAlignment = Alignment.Center,
    ) { Text("ร", color = Gold, fontFamily = FontFamily.Serif, fontWeight = FontWeight.Bold, fontSize = (size.value * .48f).sp) }
}

@Composable
private fun Header(shop: Map<String, String>, title: String?, onBack: (() -> Unit)?, onSettings: () -> Unit) {
    Column {
        Row(
            Modifier.fillMaxWidth().background(Kram).drawBehind { prajamyam(Color.White.copy(alpha = .06f)) }
                .statusBarsPadding().padding(start = 12.dp, end = 8.dp, top = 10.dp, bottom = 14.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            if (onBack != null) {
                IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "กลับ", tint = Color.White) }
                Text(title.orEmpty(), Modifier.weight(1f).padding(start = 4.dp), color = Color.White, fontSize = 21.sp, fontWeight = FontWeight.Bold)
            } else {
                Spacer(Modifier.width(8.dp))
                ShopSeal()
                Column(Modifier.weight(1f).padding(start = 12.dp)) {
                    Text(shop["shop"].orEmpty(), color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text("${shop["branch"]} · ${thaiDate(System.currentTimeMillis())}", color = Color.White.copy(alpha = .72f), fontSize = 13.sp, maxLines = 1)
                }
                IconButton(onClick = onSettings) { Icon(Icons.Default.Settings, "ตั้งค่าร้าน", tint = Color.White.copy(alpha = .9f)) }
            }
        }
        Box(Modifier.fillMaxWidth().height(3.dp).background(Gold))
    }
}

// ---- bottom nav: outline icons, filled with the theme colour when selected
private enum class NavIcon { Home, Buy, Receipts, Prices }

@Composable
private fun NavGlyph(icon: NavIcon, active: Boolean, color: Color) {
    Canvas(Modifier.size(26.dp)) {
        val u = size.width / 24f
        fun p(vararg pts: Float, close: Boolean = true) = Path().apply {
            moveTo(pts[0] * u, pts[1] * u)
            var i = 2
            while (i < pts.size) { lineTo(pts[i] * u, pts[i + 1] * u); i += 2 }
            if (close) close()
        }
        val stroke = Stroke(width = 1.8f * u, cap = StrokeCap.Round, join = StrokeJoin.Round)
        val inner = if (active) Color.White else color
        fun shape(path: Path) = if (active) { drawPath(path, color); drawPath(path, color, style = stroke) } else drawPath(path, color, style = stroke)
        fun line(x1: Float, y1: Float, x2: Float, y2: Float) = drawLine(inner, Offset(x1 * u, y1 * u), Offset(x2 * u, y2 * u), 1.8f * u, StrokeCap.Round)
        when (icon) {
            NavIcon.Home -> {
                shape(p(12f, 3.5f, 20.5f, 10.5f, 20.5f, 20.5f, 3.5f, 20.5f, 3.5f, 10.5f))
                if (active) drawRoundRect(Color.White, Offset(9.8f * u, 14f * u), Size(4.4f * u, 6.5f * u), CornerRadius(1f * u))
                else drawPath(p(9.8f, 20.5f, 9.8f, 14.5f, 14.2f, 14.5f, 14.2f, 20.5f, close = false), color, style = stroke)
            }
            NavIcon.Buy -> {
                if (active) drawCircle(color, 9.6f * u, Offset(12f * u, 12f * u)) else drawCircle(color, 9f * u, Offset(12f * u, 12f * u), style = stroke)
                line(12f, 7.8f, 12f, 16.2f); line(7.8f, 12f, 16.2f, 12f)
            }
            NavIcon.Receipts -> {
                shape(p(5f, 3f, 19f, 3f, 19f, 21f, 16.67f, 19.5f, 14.33f, 21f, 12f, 19.5f, 9.67f, 21f, 7.33f, 19.5f, 5f, 21f))
                line(8.6f, 8f, 15.4f, 8f); line(8.6f, 11.8f, 15.4f, 11.8f); line(8.6f, 15.5f, 12.4f, 15.5f)
            }
            NavIcon.Prices -> {
                shape(p(3.5f, 3.5f, 11f, 3.5f, 20.5f, 13f, 13f, 20.5f, 3.5f, 11f))
                if (active) drawCircle(Color.White, 1.7f * u, Offset(8f * u, 8f * u)) else drawCircle(color, 1.5f * u, Offset(8f * u, 8f * u), style = stroke)
            }
        }
    }
}

@Composable
private fun BottomNav(current: Screen, onSelect: (Screen) -> Unit) {
    val items = listOf(Screen.Home to NavIcon.Home, Screen.Buy to NavIcon.Buy, Screen.Receipts to NavIcon.Receipts, Screen.Prices to NavIcon.Prices)
    Column(Modifier.fillMaxWidth().background(Color.White)) {
        HorizontalDivider(color = KramLine)
        Row(Modifier.navigationBarsPadding().height(66.dp)) {
            items.forEach { (target, icon) ->
                val active = current == target
                val tint = if (active) KramMid else Muted
                Column(
                    Modifier.weight(1f).fillMaxHeight().selectable(
                        selected = active, interactionSource = remember { MutableInteractionSource() }, indication = null,
                        role = Role.Tab, onClick = { onSelect(target) },
                    ),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.Center,
                ) {
                    NavGlyph(icon, active, tint)
                    Spacer(Modifier.height(4.dp))
                    Text(target.title, color = tint, fontSize = 13.sp, fontWeight = if (active) FontWeight.Bold else FontWeight.Normal)
                }
            }
        }
    }
}

@Composable
private fun SectionHeader(title: String, action: String? = null, onAction: () -> Unit = {}) {
    Row(Modifier.fillMaxWidth().padding(top = 6.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(4.dp, 18.dp).background(Gold, RoundedCornerShape(2.dp)))
        Text(title, Modifier.weight(1f).padding(start = 10.dp), fontSize = 18.sp, fontWeight = FontWeight.Bold, color = Ink)
        if (action != null) Row(Modifier.clip(RoundedCornerShape(10.dp)).clickable(onClick = onAction).padding(horizontal = 8.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
            Text(action, color = KramMid, fontSize = 15.sp, fontWeight = FontWeight.Bold)
            Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = KramMid, modifier = Modifier.size(20.dp))
        }
    }
}

@Composable
private fun PrimaryButton(text: String, onClick: () -> Unit, modifier: Modifier = Modifier, enabled: Boolean = true, icon: ImageVector? = null) {
    Button(
        onClick = onClick, enabled = enabled, modifier = modifier.heightIn(min = 56.dp), shape = RoundedCornerShape(14.dp),
        colors = ButtonDefaults.buttonColors(containerColor = KramMid, disabledContainerColor = KramLine, disabledContentColor = Muted),
        contentPadding = PaddingValues(horizontal = 20.dp),
    ) {
        if (icon != null) { Icon(icon, null, Modifier.size(22.dp)); Spacer(Modifier.width(8.dp)) }
        Text(text, fontSize = 17.sp, fontWeight = FontWeight.Bold)
    }
}

@Composable
private fun EmptyNote(title: String, detail: String) {
    Column(Modifier.card().padding(vertical = 28.dp, horizontal = 20.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Canvas(Modifier.size(40.dp)) {
            val c = center; val r = size.minDimension * .2f; val st = Stroke(1.5.dp.toPx())
            drawPath(Path().apply { moveTo(c.x, c.y - r); lineTo(c.x + r, c.y); lineTo(c.x, c.y + r); lineTo(c.x - r, c.y); close() }, KramMid.copy(alpha = .45f), style = st)
            drawCircle(KramMid.copy(alpha = .45f), r * .25f, c)
            listOf(Offset(0f, -1f), Offset(1f, 0f), Offset(0f, 1f), Offset(-1f, 0f)).forEach { d -> drawCircle(Gold, r * .32f, Offset(c.x + d.x * r * 1.55f, c.y + d.y * r * 1.55f), style = st) }
        }
        Spacer(Modifier.height(10.dp))
        Text(title, fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Ink)
        Text(detail, fontSize = 14.sp, color = Muted, textAlign = TextAlign.Center)
    }
}

/** Search box. With [onOpen] it is a button that leads to the picker instead of an input. */
@Composable
private fun SearchBox(query: String, onQuery: (String) -> Unit, placeholder: String, modifier: Modifier = Modifier, onOpen: (() -> Unit)? = null, focus: FocusRequester? = null) {
    val shape = RoundedCornerShape(14.dp)
    val focusManager = LocalFocusManager.current
    Row(
        modifier.fillMaxWidth().height(54.dp).clip(shape).background(Color.White).border(1.5.dp, KramLine, shape)
            .then(if (onOpen != null) Modifier.clickable(onClick = onOpen) else Modifier).padding(start = 14.dp, end = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(Icons.Default.Search, null, tint = KramMid)
        Box(Modifier.weight(1f).padding(start = 10.dp), contentAlignment = Alignment.CenterStart) {
            if (query.isEmpty()) Text(placeholder, color = Muted.copy(alpha = .75f), fontSize = 16.sp, maxLines = 1)
            if (onOpen == null) BasicTextField(
                query, onQuery, Modifier.fillMaxWidth().then(if (focus != null) Modifier.focusRequester(focus) else Modifier),
                singleLine = true, textStyle = TextStyle(fontFamily = LineSeed, fontSize = 16.sp, color = Ink), cursorBrush = SolidColor(KramMid),
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                keyboardActions = KeyboardActions(onSearch = { focusManager.clearFocus() }),
            )
        }
        if (query.isNotEmpty() && onOpen == null) IconButton(onClick = { onQuery("") }) { Icon(Icons.Default.Clear, "ล้างคำค้น", tint = Muted) }
    }
}

@Composable
private fun CategoryChips(selected: Category?, counts: Map<Category?, Int>, onSelect: (Category?) -> Unit) {
    LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp), contentPadding = PaddingValues(horizontal = 16.dp)) {
        items((listOf<Category?>(null) + Category.entries).filter { it == null || it == selected || (counts[it] ?: 0) > 0 }) { c ->
            val active = selected == c
            val shape = RoundedCornerShape(20.dp)
            Row(
                Modifier.height(40.dp).clip(shape).background(if (active) KramMid else Color.White).border(1.dp, if (active) KramMid else KramLine, shape)
                    .clickable { onSelect(c) }.padding(horizontal = 14.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(c?.title ?: "ทั้งหมด", fontSize = 15.sp, fontWeight = FontWeight.Bold, color = if (active) Color.White else Ink)
                Text(" ${counts[c] ?: 0}", fontSize = 13.sp, color = if (active) Color.White.copy(alpha = .8f) else Muted)
            }
        }
    }
}

@Composable
private fun NumberField(value: Double, onChange: (Double) -> Unit, suffix: String, modifier: Modifier = Modifier, fontSize: TextUnit = 24.sp, prefix: String? = null) {
    var text by remember { mutableStateOf(if (value == 0.0) "" else plain(value)) }
    LaunchedEffect(value) { if ((text.toDoubleOrNull() ?: 0.0) != value) text = if (value == 0.0) "" else plain(value) }
    val focus = LocalFocusManager.current
    BasicTextField(
        value = text,
        onValueChange = { raw ->
            val clean = raw.replace(',', '.').filter { it.isDigit() || it == '.' }
            if (clean.count { it == '.' } <= 1 && clean.substringAfter('.', "").length <= 2 && clean.length <= 9) {
                text = clean
                onChange(clean.toDoubleOrNull() ?: 0.0)
            }
        },
        singleLine = true,
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal, imeAction = ImeAction.Done),
        keyboardActions = KeyboardActions(onDone = { focus.clearFocus() }),
        textStyle = TextStyle(fontFamily = LineSeed, fontSize = fontSize, fontWeight = FontWeight.Bold, color = Ink, textAlign = TextAlign.End),
        cursorBrush = SolidColor(KramMid),
        modifier = modifier,
        decorationBox = { inner ->
            Row(
                Modifier.fillMaxSize().clip(RoundedCornerShape(14.dp)).background(Color.White).border(1.5.dp, KramLine, RoundedCornerShape(14.dp)).padding(horizontal = 14.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                if (prefix != null) Text(prefix, color = Muted, fontSize = 16.sp)
                Box(Modifier.weight(1f), contentAlignment = Alignment.CenterEnd) {
                    if (text.isEmpty()) Text("0", color = KramLine, fontSize = fontSize, fontWeight = FontWeight.Bold)
                    inner()
                }
                Text(suffix, Modifier.padding(start = 6.dp), color = Muted, fontSize = 15.sp)
            }
        },
    )
}

@Composable
private fun LabeledField(label: String, value: String, onChange: (String) -> Unit, placeholder: String = "", keyboard: KeyboardType = KeyboardType.Text, minLines: Int = 1) {
    Column {
        Text(label, fontSize = 14.sp, color = Muted, modifier = Modifier.padding(bottom = 6.dp))
        OutlinedTextField(
            value, onChange, Modifier.fillMaxWidth(),
            placeholder = { Text(placeholder, color = Muted.copy(alpha = .6f)) },
            singleLine = minLines == 1, minLines = minLines,
            shape = RoundedCornerShape(14.dp),
            textStyle = TextStyle(fontFamily = LineSeed, fontSize = 17.sp, color = Ink),
            keyboardOptions = KeyboardOptions(keyboardType = keyboard),
            colors = OutlinedTextFieldDefaults.colors(focusedBorderColor = KramMid, unfocusedBorderColor = KramLine, focusedContainerColor = Color.White, unfocusedContainerColor = Color.White),
        )
    }
}

// ---- หน้าร้าน

@Composable
private fun HomeScreen(receipts: List<ReceiptEntity>, frequent: List<Stock>, onNavigate: (Screen) -> Unit, onReceipt: (ReceiptEntity) -> Unit) {
    val now = System.currentTimeMillis()
    val today = receipts.filter { dayKey(it.createdAt) == dayKey(now) }
    val todayKg = today.sumOf { r -> r.lines().sumOf { it.weight } }
    LazyColumn(contentPadding = PaddingValues(16.dp, 16.dp, 16.dp, 28.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        item {
            Column(Modifier.card().padding(20.dp)) {
                Text(thaiDateLong(now), fontSize = 14.sp, color = Muted)
                Spacer(Modifier.height(10.dp))
                Text("จ่ายรับซื้อวันนี้", fontSize = 15.sp, color = Ink)
                Text(cash(today.sumOf { it.total }), fontSize = 36.sp, lineHeight = 44.sp, fontWeight = FontWeight.Bold, color = Kram)
                Spacer(Modifier.height(14.dp))
                HorizontalDivider(color = KramLine)
                Row(Modifier.padding(top = 14.dp), verticalAlignment = Alignment.CenterVertically) {
                    StatBlock("ใบรับซื้อ", "${today.size} ใบ", Modifier.weight(1f))
                    Box(Modifier.size(1.dp, 36.dp).background(KramLine))
                    StatBlock("น้ำหนักรวม", "${kg(todayKg)} กก.", Modifier.weight(1f).padding(start = 16.dp))
                    TextButton(onClick = { onNavigate(Screen.Reports) }) { Text("รายงาน", color = KramMid, fontSize = 15.sp, fontWeight = FontWeight.Bold) }
                }
            }
        }
        item { PrimaryButton("เริ่มรับซื้อรายการใหม่", { onNavigate(Screen.Buy) }, Modifier.fillMaxWidth(), icon = Icons.Default.Add) }
        item { SectionHeader("ราคาวัสดุที่ใช้บ่อย", "ดูทั้งหมด ${frequent.size}") { onNavigate(Screen.Prices) } }
        item {
            Column(Modifier.card()) {
                frequent.take(6).forEachIndexed { i, s ->
                    if (i > 0) HorizontalDivider(Modifier.padding(horizontal = 16.dp), color = KramLine.copy(alpha = .7f))
                    Row(Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                        MaterialImage(s.art, s.tint, 40.dp, corner = 10.dp)
                        Text(s.name, Modifier.weight(1f).padding(start = 12.dp), fontSize = 16.sp, color = Ink)
                        Text(baht(s.price), fontSize = 17.sp, fontWeight = FontWeight.Bold, color = Ink)
                        Text(" /กก.", fontSize = 13.sp, color = Muted)
                    }
                }
            }
        }
        item { SectionHeader("ใบรับซื้อล่าสุด", if (receipts.isEmpty()) null else "ดูทั้งหมด") { onNavigate(Screen.Receipts) } }
        if (receipts.isEmpty()) item { EmptyNote("ยังไม่มีใบรับซื้อ", "กด \"เริ่มรับซื้อรายการใหม่\" เพื่อเริ่มบันทึก") }
        items(receipts.take(5), key = { it.id }) { ReceiptRow(it, showDay = true) { onReceipt(it) } }
    }
}

@Composable
private fun StatBlock(label: String, value: String, modifier: Modifier) {
    Column(modifier) {
        Text(label, fontSize = 13.sp, color = Muted)
        Text(value, fontSize = 18.sp, fontWeight = FontWeight.Bold, color = Ink)
    }
}

// ---- รับซื้อ: big picture grid; tap a picture → weight popup; the list lives behind the bottom bar

@Composable
private fun BuyScreen(stock: List<Stock>, lines: List<PurchaseLine>, onPick: (Stock) -> Unit, onOpenCart: () -> Unit) {
    var query by remember { mutableStateOf("") }
    var category by remember { mutableStateOf<Category?>(null) }
    val searched = stock.filter { it.matches(query) }
    val counts: Map<Category?, Int> = searched.groupingBy { it.category }.eachCount() + (null to searched.size)
    val shown = searched.filter { category == null || it.category == category }
    Column(Modifier.fillMaxSize()) {
        SearchBox(query, { query = it }, "ค้นหาวัสดุ เช่น ทองแดง, PET", Modifier.padding(16.dp, 14.dp, 16.dp, 10.dp))
        CategoryChips(category, counts) { category = it }
        if (shown.isEmpty()) Box(Modifier.fillMaxWidth().weight(1f).padding(16.dp)) { EmptyNote("ไม่พบ \"$query\"", "ลองพิมพ์คำสั้นลง หรือเลือกหมวด \"ทั้งหมด\"") }
        else LazyVerticalGrid(
            GridCells.Fixed(3), Modifier.weight(1f), contentPadding = PaddingValues(16.dp, 12.dp, 16.dp, 16.dp),
            horizontalArrangement = Arrangement.spacedBy(10.dp), verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            gridItems(shown, key = { it.name }) { s -> MaterialTile(s, lines.find { it.name == s.name }?.weight) { onPick(s) } }
        }
        CartBar(lines, onOpenCart)
    }
}

@Composable
private fun PickedBadge(weight: Double, modifier: Modifier = Modifier) {
    Row(modifier.background(KramMid, RoundedCornerShape(10.dp)).padding(horizontal = 7.dp, vertical = 2.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(Icons.Default.Check, null, Modifier.size(14.dp), tint = Color.White)
        Text(" ${kg(weight)} กก.", fontSize = 13.sp, color = Color.White, fontWeight = FontWeight.Bold, maxLines = 1)
    }
}

@Composable
private fun MaterialTile(s: Stock, weight: Double?, onClick: () -> Unit) {
    val picked = weight != null
    val shape = RoundedCornerShape(16.dp)
    Column(
        Modifier.clip(shape).background(if (picked) KramSoft else Color.White).border(if (picked) 2.dp else 1.dp, if (picked) KramMid else KramLine, shape)
            .clickable(onClick = onClick).padding(8.dp),
    ) {
        BoxWithConstraints(Modifier.fillMaxWidth()) {
            MaterialImage(s.art, s.tint, maxWidth)
            if (picked) PickedBadge(weight!!, Modifier.align(Alignment.TopEnd).padding(4.dp))
        }
        Spacer(Modifier.height(6.dp))
        Text(s.name, fontSize = 15.sp, lineHeight = 18.sp, fontWeight = FontWeight.Bold, color = Ink, minLines = 2, maxLines = 2, overflow = TextOverflow.Ellipsis)
        Text("${baht(s.price)}/กก.", fontSize = 13.sp, color = Muted, maxLines = 1)
    }
}

@Composable
private fun CartBar(lines: List<PurchaseLine>, onOpen: () -> Unit) {
    Column(Modifier.fillMaxWidth().background(Color.White).clickable(enabled = lines.isNotEmpty(), onClick = onOpen)) {
        HorizontalDivider(color = KramLine)
        Row(Modifier.padding(horizontal = 16.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
            if (lines.isEmpty()) {
                Text("แตะรูปวัสดุเพื่อใส่น้ำหนัก", Modifier.weight(1f).padding(vertical = 14.dp), fontSize = 16.sp, color = Muted)
            } else {
                Box {
                    Thumb(lines.last().name, 48.dp)
                    Box(Modifier.align(Alignment.TopEnd).offset(6.dp, (-6).dp).size(22.dp).background(Gold, CircleShape), contentAlignment = Alignment.Center) {
                        Text("${lines.size}", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = Color.White)
                    }
                }
                Column(Modifier.weight(1f).padding(start = 14.dp)) {
                    Text("${lines.size} รายการ · ${kg(lines.sumOf { it.weight })} กก.", fontSize = 14.sp, color = Muted)
                    Text(cash(lines.sumOf { it.amount }), fontSize = 24.sp, lineHeight = 30.sp, fontWeight = FontWeight.Bold, color = Kram)
                }
                Row(
                    Modifier.height(52.dp).clip(RoundedCornerShape(14.dp)).background(KramMid).clickable(onClick = onOpen).padding(horizontal = 18.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text("ดูรายการ", fontSize = 17.sp, fontWeight = FontWeight.Bold, color = Color.White)
                    Icon(Icons.Default.KeyboardArrowUp, null, tint = Color.White)
                }
            }
        }
    }
}

private fun weightText(line: PurchaseLine) =
    if (line.lots.size > 1) "${line.lots.joinToString(" + ") { kg(it) }} = ${kg(line.weight)} กก." else "${kg(line.weight)} กก."

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun CartSheet(
    lines: List<PurchaseLine>, customer: String, phone: String, onCustomer: (String) -> Unit, onPhone: (String) -> Unit,
    onEdit: (String) -> Unit, onRemove: (String) -> Unit, onComplete: () -> Unit, onDismiss: () -> Unit,
) {
    ModalBottomSheet(onDismissRequest = onDismiss, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = Paper) {
        Column(Modifier.fillMaxWidth().navigationBarsPadding().imePadding()) {
            Row(Modifier.padding(horizontal = 16.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(4.dp, 18.dp).background(Gold, RoundedCornerShape(2.dp)))
                Text("รายการรับซื้อ", Modifier.weight(1f).padding(start = 10.dp), fontSize = 20.sp, fontWeight = FontWeight.Bold, color = Ink)
                Text("แตะรายการเพื่อแก้น้ำหนัก", fontSize = 13.sp, color = Muted)
            }
            LazyColumn(Modifier.weight(1f, fill = false), contentPadding = PaddingValues(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                if (lines.isEmpty()) item { EmptyNote("ยังไม่มีรายการ", "แตะรูปวัสดุเพื่อใส่น้ำหนัก") }
                items(lines, key = { it.name }) { line ->
                    Row(Modifier.card(RoundedCornerShape(16.dp)).clickable { onEdit(line.name) }.padding(start = 12.dp, top = 10.dp, bottom = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                        Thumb(line.name, 52.dp)
                        Column(Modifier.weight(1f).padding(start = 12.dp)) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Text(line.name, Modifier.weight(1f), fontSize = 17.sp, fontWeight = FontWeight.Bold, color = Ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
                                Text(cash(line.amount), fontSize = 17.sp, fontWeight = FontWeight.Bold, color = Kram)
                            }
                            Text(weightText(line), fontSize = 14.sp, color = Ink)
                            Text("× ${baht(line.price)}/กก.", fontSize = 13.sp, color = Muted)
                        }
                        IconButton(onClick = { onRemove(line.name) }) { Icon(Icons.Default.Delete, "ลบ ${line.name}", tint = Danger.copy(alpha = .75f)) }
                    }
                }
                item {
                    Column(Modifier.card().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        Text("ข้อมูลผู้ขาย (ไม่บังคับ)", fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Ink)
                        LabeledField("ชื่อผู้ขาย", customer, onCustomer, "ลูกค้าทั่วไป")
                        LabeledField("เบอร์โทรศัพท์", phone, onPhone, "08X XXX XXXX", KeyboardType.Phone)
                    }
                }
            }
            Column(Modifier.fillMaxWidth().background(Color.White)) {
                HorizontalDivider(color = KramLine)
                Row(Modifier.padding(horizontal = 16.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("ยอดจ่ายสุทธิ · ${kg(lines.sumOf { it.weight })} กก.", fontSize = 13.sp, color = Muted)
                        Text(cash(lines.sumOf { it.amount }), fontSize = 26.sp, lineHeight = 32.sp, fontWeight = FontWeight.Bold, color = Kram)
                    }
                    PrimaryButton("ออกใบรับซื้อ", onComplete, enabled = lines.isNotEmpty())
                }
            }
        }
    }
}

/** Weight popup: type a weighing on the keypad, "+ เพิ่มล็อต" stores it and starts the next one; lots are summed. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun WeightDialog(product: Stock, initialLots: List<Double>, onSave: (List<Double>) -> Unit, onDismiss: () -> Unit) {
    var lots by remember { mutableStateOf(initialLots) }
    var entry by remember { mutableStateOf("") }
    val current = entry.toDoubleOrNull() ?: 0.0
    val total = r2(lots.sum() + current)
    fun press(key: String) {
        entry = when (key) {
            "⌫" -> entry.dropLast(1)
            "." -> if ('.' in entry) entry else (entry.ifEmpty { "0" } + ".")
            else -> if (entry.substringAfter('.', "").length >= 2 && '.' in entry || entry.length >= 7) entry else if (entry == "0") key else entry + key
        }
    }
    fun pushLot() { if (current > 0) { lots = lots + r2(current); entry = "" } }
    androidx.compose.ui.window.Dialog(onDismissRequest = onDismiss, properties = androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth = false)) {
        Column(Modifier.fillMaxWidth(.94f).clip(RoundedCornerShape(24.dp)).background(Color.White).verticalScroll(rememberScrollState()).padding(18.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                MaterialImage(product.art, product.tint, 64.dp, corner = 14.dp)
                Column(Modifier.weight(1f).padding(start = 14.dp)) {
                    Text(product.name, fontSize = 21.sp, fontWeight = FontWeight.Bold, color = Ink)
                    Text("${baht(product.price)} / กก.", fontSize = 15.sp, color = Muted)
                }
                IconButton(onClick = onDismiss) { Icon(Icons.Default.Clear, "ปิด", tint = Muted) }
            }
            Spacer(Modifier.height(12.dp))
            if (lots.isNotEmpty()) {
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    lots.forEachIndexed { i, w ->
                        Row(
                            Modifier.height(38.dp).clip(RoundedCornerShape(19.dp)).background(KramSoft).padding(start = 12.dp),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Text("ล็อต ${thaiNum(i + 1)}  ", fontSize = 13.sp, color = Muted)
                            Text("${kg(w)} กก.", fontSize = 15.sp, fontWeight = FontWeight.Bold, color = Kram)
                            Box(Modifier.size(38.dp).clip(CircleShape).clickable { lots = lots.filterIndexed { j, _ -> j != i } }, contentAlignment = Alignment.Center) {
                                Icon(Icons.Default.Clear, "ลบล็อต ${i + 1}", Modifier.size(16.dp), tint = Muted)
                            }
                        }
                    }
                }
                Spacer(Modifier.height(12.dp))
            }
            Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).border(2.dp, KramMid, RoundedCornerShape(16.dp)).padding(horizontal = 16.dp, vertical = 10.dp)) {
                Text("ล็อตที่ ${thaiNum(lots.size + 1)} · น้ำหนักที่ชั่ง", fontSize = 13.sp, color = Muted)
                Row(verticalAlignment = Alignment.Bottom) {
                    Text(entry.ifEmpty { "0" }, Modifier.weight(1f), fontSize = 40.sp, lineHeight = 46.sp, fontWeight = FontWeight.Bold, color = if (entry.isEmpty()) KramLine else Ink, textAlign = TextAlign.End)
                    Text(" กก.", Modifier.padding(bottom = 8.dp), fontSize = 18.sp, color = Muted)
                }
            }
            Spacer(Modifier.height(10.dp))
            listOf(listOf("1", "2", "3"), listOf("4", "5", "6"), listOf("7", "8", "9"), listOf(".", "0", "⌫")).forEach { row ->
                Row(Modifier.padding(bottom = 8.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    row.forEach { key ->
                        Box(
                            Modifier.weight(1f).height(54.dp).clip(RoundedCornerShape(14.dp)).background(if (key == "⌫") KramSoft else Paper).clickable { press(key) },
                            contentAlignment = Alignment.Center,
                        ) { Text(key, fontSize = 24.sp, fontWeight = FontWeight.Bold, color = Ink) }
                    }
                }
            }
            Row(Modifier.fillMaxWidth().padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(if (lots.isEmpty()) "น้ำหนักรวม" else "รวม ${thaiNum(lots.size + if (current > 0) 1 else 0)} ล็อต", fontSize = 13.sp, color = Muted)
                    Text("${kg(total)} กก.", fontSize = 20.sp, fontWeight = FontWeight.Bold, color = Ink)
                }
                Column(horizontalAlignment = Alignment.End) {
                    Text("เป็นเงิน", fontSize = 13.sp, color = Muted)
                    Text(cash(total * product.price), fontSize = 20.sp, fontWeight = FontWeight.Bold, color = Kram)
                }
            }
            Spacer(Modifier.height(6.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                OutlinedButton(
                    onClick = ::pushLot, enabled = current > 0, modifier = Modifier.weight(1f).height(56.dp), shape = RoundedCornerShape(14.dp),
                    border = BorderStroke(2.dp, if (current > 0) KramMid else KramLine),
                ) {
                    Icon(Icons.Default.Add, null, tint = if (current > 0) KramMid else Muted)
                    Text(" เพิ่มล็อต", fontSize = 17.sp, fontWeight = FontWeight.Bold, color = if (current > 0) KramMid else Muted)
                }
                PrimaryButton("บันทึก", { onSave(if (current > 0) lots + r2(current) else lots) }, Modifier.weight(1f), enabled = total > 0 || initialLots.isNotEmpty())
            }
        }
    }
}

// ---- ใบรับซื้อ

@Composable
private fun ReceiptRow(r: ReceiptEntity, showDay: Boolean = false, onClick: () -> Unit) {
    val items = remember(r.itemsJson) { r.lines() }
    Row(Modifier.card(RoundedCornerShape(16.dp)).clickable(onClick = onClick).padding(start = 14.dp, top = 12.dp, bottom = 12.dp, end = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        Thumb(items.firstOrNull()?.name.orEmpty(), 44.dp)
        Column(Modifier.weight(1f).padding(start = 12.dp)) {
            Text(r.customer, fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(items.joinToString(" · ") { "${it.name} ${kg(it.weight)} กก." }, fontSize = 14.sp, color = Muted, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text("${r.id} · ${if (showDay) dayLabel(r.createdAt) + " " else ""}${clock(r.createdAt)}", fontSize = 13.sp, color = Muted.copy(alpha = .8f))
        }
        Text(cash(r.total), Modifier.padding(start = 10.dp), fontSize = 17.sp, fontWeight = FontWeight.Bold, color = Kram)
        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = Muted)
    }
}

@Composable
private fun ReceiptsScreen(receipts: List<ReceiptEntity>, onSelect: (ReceiptEntity) -> Unit) {
    var query by remember { mutableStateOf("") }
    val filtered = receipts.filter { query.isBlank() || "${it.id} ${it.customer} ${it.phone}".contains(query.trim(), ignoreCase = true) }
    val groups = filtered.groupBy { dayLabel(it.createdAt) }
    LazyColumn(contentPadding = PaddingValues(16.dp, 14.dp, 16.dp, 28.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        item { SearchBox(query, { query = it }, "ค้นหาชื่อผู้ขาย หรือเลขที่ใบ") }
        if (filtered.isEmpty()) item { EmptyNote(if (receipts.isEmpty()) "ยังไม่มีใบรับซื้อ" else "ไม่พบใบรับซื้อ", if (receipts.isEmpty()) "ใบที่บันทึกแล้วจะแสดงที่นี่" else "ลองค้นหาด้วยคำอื่น") }
        groups.forEach { (day, list) ->
            item(key = "h-$day") {
                Row(Modifier.fillMaxWidth().padding(top = 8.dp, bottom = 2.dp), verticalAlignment = Alignment.Bottom) {
                    Text(day, Modifier.weight(1f), fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Ink)
                    Text("${list.size} ใบ · ${cash(list.sumOf { it.total })}", fontSize = 14.sp, color = Muted)
                }
            }
            items(list, key = { it.id }) { ReceiptRow(it) { onSelect(it) } }
        }
    }
}

// ---- ราคา

@Composable
private fun PricesScreen(stock: List<Stock>, onPrice: (String, Double) -> Unit) {
    var query by remember { mutableStateOf("") }
    var category by remember { mutableStateOf<Category?>(null) }
    val searched = stock.filter { it.matches(query) }
    val counts: Map<Category?, Int> = searched.groupingBy { it.category }.eachCount() + (null to searched.size)
    val shown = searched.filter { category == null || it.category == category }
    Column(Modifier.fillMaxSize()) {
        SearchBox(query, { query = it }, "ค้นหาวัสดุเพื่อแก้ราคา", Modifier.padding(16.dp, 14.dp, 16.dp, 10.dp))
        CategoryChips(category, counts) { category = it }
        LazyColumn(Modifier.weight(1f), contentPadding = PaddingValues(16.dp, 12.dp, 16.dp, 28.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            item { Text("แตะตัวเลขเพื่อแก้ ระบบบันทึกให้ทันที · ราคาใหม่ใช้กับรายการถัดไป", fontSize = 13.sp, color = Muted) }
            if (shown.isEmpty()) item { EmptyNote("ไม่พบ \"$query\"", "ลองพิมพ์คำสั้นลง หรือเลือกหมวด \"ทั้งหมด\"") }
            items(shown, key = { it.name }) { s ->
                Row(Modifier.card(RoundedCornerShape(16.dp)).padding(horizontal = 12.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                    MaterialImage(s.art, s.tint, 48.dp)
                    Column(Modifier.weight(1f).padding(start = 12.dp)) {
                        Text(s.name, fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Ink, maxLines = 2)
                        Text(s.category.title, fontSize = 13.sp, color = Muted)
                    }
                    NumberField(s.price, { if (it > 0) onPrice(s.name, it) }, "/กก.", Modifier.width(140.dp).height(50.dp), fontSize = 19.sp, prefix = "฿")
                }
            }
        }
    }
}

// ---- รายงาน

@Composable
private fun ReportsScreen(receipts: List<ReceiptEntity>) {
    val now = System.currentTimeMillis()
    var todayOnly by remember { mutableStateOf(true) }
    val scope = if (todayOnly) receipts.filter { dayKey(it.createdAt) == dayKey(now) } else receipts
    val all = scope.flatMap { it.lines() }
    val byName = all.groupBy { it.name }.map { (name, l) -> Triple(name, l.sumOf { it.weight }, l.sumOf { it.amount }) }.sortedByDescending { it.third }
    val maxAmount = byName.maxOfOrNull { it.third } ?: 1.0
    LazyColumn(contentPadding = PaddingValues(16.dp, 16.dp, 16.dp, 28.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item {
            Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(KramSoft).padding(4.dp)) {
                listOf(true to "วันนี้", false to "ทั้งหมด").forEach { (v, label) ->
                    Box(
                        Modifier.weight(1f).height(42.dp).clip(RoundedCornerShape(11.dp)).background(if (todayOnly == v) Color.White else Color.Transparent).clickable { todayOnly = v },
                        contentAlignment = Alignment.Center,
                    ) { Text(label, fontSize = 15.sp, fontWeight = FontWeight.Bold, color = if (todayOnly == v) Kram else Muted) }
                }
            }
        }
        item {
            Column(Modifier.card().padding(20.dp)) {
                Text("ยอดจ่ายรับซื้อ", fontSize = 15.sp, color = Muted)
                Text(cash(scope.sumOf { it.total }), fontSize = 32.sp, fontWeight = FontWeight.Bold, color = Kram)
                Spacer(Modifier.height(12.dp))
                Row {
                    StatBlock("ใบรับซื้อ", "${scope.size} ใบ", Modifier.weight(1f))
                    StatBlock("น้ำหนักรวม", "${kg(all.sumOf { it.weight })} กก.", Modifier.weight(1f))
                }
            }
        }
        item { SectionHeader("แยกตามวัสดุ") }
        if (byName.isEmpty()) item { EmptyNote("ยังไม่มีข้อมูล", "เมื่อออกใบรับซื้อแล้ว สรุปจะแสดงที่นี่") }
        items(byName, key = { it.first }) { (name, weight, amount) ->
            Row(Modifier.card(RoundedCornerShape(16.dp)).padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                Thumb(name, 44.dp)
                Column(Modifier.weight(1f).padding(start = 12.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(name, Modifier.weight(1f), fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Ink)
                        Text(cash(amount), fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Ink)
                    }
                    Spacer(Modifier.height(8.dp))
                    Box(Modifier.fillMaxWidth().height(8.dp).clip(RoundedCornerShape(4.dp)).background(KramSoft)) {
                        Box(Modifier.fillMaxWidth((amount / maxAmount).toFloat().coerceIn(.03f, 1f)).fillMaxHeight().background(KramMid, RoundedCornerShape(4.dp)))
                    }
                    Text("${kg(weight)} กก.", Modifier.padding(top = 4.dp), fontSize = 14.sp, color = Muted)
                }
            }
        }
    }
}

// ---- ตั้งค่าร้าน

@Composable
private fun SettingsScreen(saved: Map<String, String>, onSave: (Map<String, String>) -> Unit) {
    var shop by remember(saved) { mutableStateOf(saved["shop"].orEmpty()) }
    var branch by remember(saved) { mutableStateOf(saved["branch"].orEmpty()) }
    var phone by remember(saved) { mutableStateOf(saved["phone"].orEmpty()) }
    var address by remember(saved) { mutableStateOf(saved["address"].orEmpty()) }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Text("ข้อมูลนี้จะพิมพ์อยู่บนหัวใบรับซื้อ", fontSize = 15.sp, color = Muted)
        Column(Modifier.card().padding(16.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            LabeledField("ชื่อร้าน", shop, { shop = it })
            LabeledField("สาขา", branch, { branch = it })
            LabeledField("เบอร์โทรศัพท์", phone, { phone = it }, keyboard = KeyboardType.Phone)
            LabeledField("ที่อยู่ร้าน", address, { address = it }, minLines = 3)
        }
        PrimaryButton("บันทึกข้อมูลร้าน", { onSave(mapOf("shop" to shop, "branch" to branch, "phone" to phone, "address" to address)) }, Modifier.fillMaxWidth())
    }
}

// ---- ใบรับซื้อ (dialog)

/** Shows the exact picture that will be sent, so what the shop sees is what the customer gets. */
@Composable
private fun ReceiptDialog(receipt: ReceiptEntity, shop: Map<String, String>, onDismiss: () -> Unit, onShare: (ShareTarget) -> Unit) {
    val context = LocalContext.current
    val picture = remember(receipt, shop) { renderReceipt(context, receipt, shop).asImageBitmap() }
    androidx.compose.ui.window.Dialog(onDismissRequest = onDismiss, properties = androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth = false)) {
        Column(Modifier.fillMaxWidth(.94f).clip(RoundedCornerShape(22.dp)).background(Paper)) {
            Row(Modifier.fillMaxWidth().background(Color.White).padding(start = 18.dp, end = 6.dp, top = 6.dp, bottom = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("ใบรับซื้อ ${receipt.id}", fontSize = 18.sp, fontWeight = FontWeight.Bold, color = Ink)
                    Text("ภาพนี้คือสิ่งที่ลูกค้าจะได้รับ", fontSize = 13.sp, color = Muted)
                }
                IconButton(onClick = onDismiss) { Icon(Icons.Default.Clear, "ปิด", tint = Muted) }
            }
            HorizontalDivider(color = KramLine)
            Box(Modifier.weight(1f, fill = false).fillMaxWidth().verticalScroll(rememberScrollState()).padding(14.dp)) {
                Image(
                    picture, "ภาพใบรับซื้อ ${receipt.id}",
                    Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).border(1.dp, KramLine, RoundedCornerShape(14.dp)),
                    contentScale = androidx.compose.ui.layout.ContentScale.FillWidth,
                )
            }
            Column(Modifier.fillMaxWidth().background(Color.White).padding(start = 14.dp, end = 14.dp, top = 10.dp, bottom = 14.dp)) {
                Text("ส่งให้ลูกค้าทาง", fontSize = 14.sp, color = Muted, modifier = Modifier.padding(bottom = 8.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    ShareTarget.entries.forEach { target ->
                        Row(
                            Modifier.weight(1f).height(62.dp).clip(RoundedCornerShape(16.dp)).border(1.5.dp, KramLine, RoundedCornerShape(16.dp))
                                .clickable { onShare(target) }.padding(horizontal = 12.dp),
                            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center,
                        ) {
                            Image(painterResource(target.icon), null, Modifier.size(36.dp))
                            Text(target.label, Modifier.padding(start = 10.dp), fontSize = 18.sp, fontWeight = FontWeight.Bold, color = Ink)
                        }
                    }
                }
            }
        }
    }
}
