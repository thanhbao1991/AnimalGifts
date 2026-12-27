package com.denncoffee.animalgifts

import android.annotation.SuppressLint
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.ActivityInfo
import android.content.pm.ApplicationInfo
import android.graphics.Color
import android.graphics.Outline
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.ViewOutlineProvider
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView

private const val MP = ViewGroup.LayoutParams.MATCH_PARENT
private const val WC = ViewGroup.LayoutParams.WRAP_CONTENT

/** Màn chính: mở hộp quà gặp con vật và nghe tên, đố tìm con vật, xem lại bộ sưu tập. Dựng bằng view trần để chạy từ Android 5. */
class MainActivity : Activity() {
    lateinit var ve: Ve; private set
    lateinit var d: DuLieu; private set
    lateinit var am: Am; private set
    lateinit var ngu: MQNgu; private set
    private lateinit var luu: SharedPreferences

    // Mọi lựa chọn nhớ lại cho lần mở sau.
    var hinhThat = false; private set
    var sao = 0; private set
    val daMo = LinkedHashSet<String>()
    private var nhac = true
    private var tab = 0
    private var hangLuu = emptyList<String>()

    private lateinit var goc: FrameLayout
    private lateinit var than: LinearLayout
    private lateinit var khung: FrameLayout
    private lateinit var thanhTren: LinearLayout
    private lateinit var hangCo: LinearLayout
    private lateinit var thanhTab: LinearLayout
    private lateinit var moQua: MoQuaView
    private lateinit var doBe: DoBeView
    private lateinit var suuTap: SuuTapView
    private var phuHuynh: View? = null
    private var chonNgu: View? = null
    private var hoi: View? = null

    override fun onCreate(s: Bundle?) {
        super.onCreate(s)
        ve = Ve(this)
        d = DuLieu(docChu("MQChu.json"), docChu("MQTen.json"))
        am = Am(this)
        luu = getSharedPreferences("mq", MODE_PRIVATE)
        // Điện thoại chỉ dọc; máy tính bảng xoay thoải mái (Android 16 cũng bỏ qua khoá xoay trên màn lớn).
        requestedOrientation = if (ve.bang) ActivityInfo.SCREEN_ORIENTATION_FULL_USER else ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        volumeControlStream = android.media.AudioManager.STREAM_MUSIC

        val debug = applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0
        if (debug) napChup()
        ngu = d.theo(luu.getString("ngu", null) ?: d.theoMay(tiengMay()).ma)
        hinhThat = luu.getBoolean("hinhThat", false)
        nhac = luu.getBoolean("nhac", true)
        sao = luu.getInt("sao", 0)
        tab = luu.getInt("tab", 0).coerceIn(0, 2)
        hangLuu = luu.getString("hangCo", "")!!.split(',').filter { it.isNotEmpty() }
        daMo.addAll(luu.getStringSet("daMo", emptySet())!!)

        dungMan()
        if (debug) intent.getStringExtra("con")?.let { ma -> d.con.firstOrNull { it.id == ma }?.let(moQua::moSan) }
        if (!luu.getBoolean("daChonNgu", false)) moChonNgu(lanDau = true)
    }

    /** Chụp ảnh giới thiệu (tools/chup_android.sh), chỉ bản debug: --es ngu th --ei tab 1 --ez hinhThat true --ez du true --es con ho */
    private fun napChup() {
        val x = intent.extras ?: return
        val e = luu.edit()
        if (x.containsKey("moi")) e.clear()
        x.getString("ngu")?.let { e.putString("ngu", it).putString("hangCo", "") }
        for (k in listOf("daChonNgu", "hinhThat", "nhac")) if (x.containsKey(k)) e.putBoolean(k, x.getBoolean(k))
        for (k in listOf("tab", "sao")) if (x.containsKey(k)) e.putInt(k, x.getInt(k))
        x.getString("daGap")?.let { e.putStringSet("daMo", it.split(",").toSet()) }
        if (x.getBoolean("du")) e.putStringSet("daMo", d.con.map { it.id }.toSet())
        e.commit()
    }

    @Suppress("DEPRECATION")
    private fun tiengMay(): List<String> {
        val c = resources.configuration
        return if (Build.VERSION.SDK_INT >= 24) List(c.locales.size()) { c.locales[it].toLanguageTag() } else listOf(c.locale.toLanguageTag())
    }

    fun docChu(f: String) = assets.open(f).use { it.readBytes().toString(Charsets.UTF_8) }

    // ---- lưu

    fun themDaMo(c: MQDongVat) {
        if (daMo.add(c.id)) luu.edit().putStringSet("daMo", HashSet(daMo)).apply()
    }

    fun themSao() {
        sao += 1
        luu.edit().putInt("sao", sao).apply()
    }

    // ---- dựng màn

    fun nen() = GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM, intArrayOf(Color.rgb(133, 209, 255), Color.rgb(255, 240, 214)))

    private fun dungMan() {
        goc = FrameLayout(this).apply { background = nen(); layoutDirection = View.LAYOUT_DIRECTION_LTR }
        than = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; clipChildren = false; clipToPadding = false }
        thanhTren = LinearLayout(this).apply { gravity = Gravity.CENTER_VERTICAL; setPadding(ve.dk(14), ve.dk(6), ve.dk(14), 0) }
        thanhTren.translationZ = ve.dp(1).toFloat()   // tia sáng của màn mở quà toả ra ngoài khung, nằm dưới các nút
        khung = FrameLayout(this).apply { clipChildren = false; clipToPadding = false }
        hangCo = LinearLayout(this).apply { gravity = Gravity.CENTER; setPadding(0, ve.dp(8), 0, ve.dp(8)); clipChildren = false; clipToPadding = false }
        thanhTab = LinearLayout(this).apply { setBackgroundColor(Ve.trang(0.92f)) }
        than.addView(thanhTren, LinearLayout.LayoutParams(MP, WC))
        than.addView(khung, LinearLayout.LayoutParams(MP, 0, 1f))
        than.addView(hangCo, LinearLayout.LayoutParams(MP, WC))
        than.addView(thanhTab, LinearLayout.LayoutParams(MP, WC))
        goc.addView(than, FrameLayout.LayoutParams(MP, MP))
        moQua = MoQuaView(this)
        doBe = DoBeView(this)
        suuTap = SuuTapView(this)
        setContentView(goc)
        goc.setOnApplyWindowInsetsListener { _, i ->
            val r = leMan(i)
            le = r
            datLe()
            i
        }
        veLai()
        vaoTab()
        toanMan()
    }

    // Chừa tai thỏ / thanh hệ thống (Android 15 trở lên bắt app vẽ tràn viền).
    private var le = intArrayOf(0, 0, 0, 0)

    @Suppress("DEPRECATION")
    private fun leMan(i: WindowInsets): IntArray = when {
        Build.VERSION.SDK_INT >= 30 -> i.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout()).let { intArrayOf(it.left, it.top, it.right, it.bottom) }
        Build.VERSION.SDK_INT >= 28 && i.displayCutout != null -> i.displayCutout!!.let { intArrayOf(it.safeInsetLeft, it.safeInsetTop, it.safeInsetRight, it.safeInsetBottom) }
        else -> intArrayOf(0, 0, 0, 0)
    }

    private fun datLe() {
        than.setPadding(0, le[1], 0, 0)
        thanhTren.setPadding(ve.dk(14) + le[0], ve.dk(6), ve.dk(14) + le[2], 0)
        khung.setPadding(le[0], 0, le[2], 0)
        hangCo.setPadding(le[0], ve.dp(8), le[2], ve.dp(8))
        thanhTab.setPadding(le[0], 0, le[2], le[3])
        for (v in listOf(chonNgu, phuHuynh)) v?.setPadding(le[0], le[1], le[2], le[3])
    }

    private fun toanMan() {
        if (Build.VERSION.SDK_INT >= 28) window.attributes = window.attributes.apply {
            layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
        if (Build.VERSION.SDK_INT >= 30) {
            window.setDecorFitsSystemWindows(false)
            window.insetsController?.apply {
                hide(WindowInsets.Type.systemBars())
                systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            }
        } else @Suppress("DEPRECATION") {
            window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_LAYOUT_STABLE or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
                View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_FULLSCREEN or
                View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
        }
    }

    /** Vẽ lại các thanh theo tiếng + lựa chọn đang dùng. */
    private fun veLai() {
        thanhTren.removeAllViews()
        thanhTren.addView(nutTren(if (hinhThat) R.drawable.ic_may_anh else R.drawable.ic_bang_mau, ngu[if (hinhThat) "hinhThat" else "hinhVe"]) {
            hinhThat = !hinhThat
            luu.edit().putBoolean("hinhThat", hinhThat).apply()
            veLai()
            moQua.invalidate()
            suuTap.capNhat()
            if (tab == 1) doBe.doiHinh()
        })
        thanhTren.addView(nutTren(if (nhac) R.drawable.ic_nhac else R.drawable.ic_tat_loa, ngu["nhac"]) {
            nhac = !nhac
            luu.edit().putBoolean("nhac", nhac).apply()
            am.datNhac(nhac)
            veLai()
        }, LinearLayout.LayoutParams(WC, ve.dk(36)).apply { leftMargin = ve.dp(8) })
        thanhTren.addView(NutPhuHuynh(this) { moPhuHuynh() }, LinearLayout.LayoutParams(0, ve.dk(46), 1f))

        hangCo.removeAllViews()
        for (ma in DuLieu.hangCo(hangLuu, ngu.ma)) {
            val n = d.theo(ma)
            val chon = n === ngu
            val o = FrameLayout(this).apply {
                background = ve.nenBo(Ve.trang(if (chon) 1f else 0.35f), ve.dk(14).toFloat(), Ve.CAM, if (chon) ve.dp(3) else 0)
                addView(co(n), FrameLayout.LayoutParams(ve.dk(38), ve.dk(25), Gravity.CENTER))
                contentDescription = n.ten
                if (chon) { scaleX = 1.08f; scaleY = 1.08f }
                setOnClickListener { doiNgu(n) }
            }
            hangCo.addView(o, LinearLayout.LayoutParams(ve.dk(52), ve.dk(44)).apply { setMargins(ve.dk(5), 0, ve.dk(5), 0) })
        }
        hangCo.addView(FrameLayout(this).apply {
            background = ve.nenBo(Ve.trang(0.85f), ve.dk(14).toFloat())
            addView(ve.icon(R.drawable.ic_dia_cau, Ve.DO_), FrameLayout.LayoutParams(ve.dk(28), ve.dk(28), Gravity.CENTER))
            contentDescription = ngu["chonTieng"]
            setOnClickListener { moChonNgu(lanDau = false) }
        }, LinearLayout.LayoutParams(ve.dk(52), ve.dk(44)).apply { setMargins(ve.dk(5), 0, ve.dk(5), 0) })

        thanhTab.removeAllViews()
        val ds = listOf(R.drawable.ic_qua to "moQua", R.drawable.ic_hoi to "doBe", R.drawable.ic_luoi to "suuTap")
        ds.forEachIndexed { i, (icon, khoa) ->
            val mau = if (i == tab) Ve.DO_ else Color.GRAY
            thanhTab.addView(LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                gravity = Gravity.CENTER
                setPadding(ve.dp(4), ve.dp(8), ve.dp(4), ve.dp(8))
                addView(ve.icon(icon, mau), LinearLayout.LayoutParams(ve.dk(26), ve.dk(26)))
                addView(chuVua(ngu[khoa], 13f, mau).apply { gravity = Gravity.CENTER }, LinearLayout.LayoutParams(MP, ve.dk(18)))
                contentDescription = ngu[khoa]
                isSelected = i == tab
                setOnClickListener { doiTab(i) }
            }, LinearLayout.LayoutParams(0, WC, 1f))
        }
    }

    private fun doiTab(i: Int) {
        if (i == tab) return
        tab = i
        luu.edit().putInt("tab", i).apply()
        veLai()
        vaoTab()
    }

    private fun vaoTab() {
        val v = when (tab) { 1 -> doBe; 2 -> suuTap; else -> moQua }
        if (tab != 1) doBe.ra()
        khung.removeAllViews()
        khung.addView(v, FrameLayout.LayoutParams(MP, MP))
        if (tab == 2) suuTap.capNhat()
        if (tab == 1 && chonNgu == null) doBe.vao()
    }

    private fun doiNgu(n: MQNgu) {
        hangLuu = DuLieu.hangCo(hangLuu, ngu.ma).let { DuLieu.hangCo(it, n.ma) }
        ngu = n
        luu.edit().putString("ngu", n.ma).putString("hangCo", hangLuu.joinToString(",")).apply()
        veLai()
        when (tab) { 0 -> moQua.doiNgu(); 1 -> doBe.doiNgu(); else -> suuTap.capNhat() }
    }

    // ---- các lớp phủ

    private fun moChonNgu(lanDau: Boolean) {
        val v = ChonNguView(this, dongDuoc = !lanDau, dong = { dongChonNgu() }) { n ->
            // Lần đầu: bỏ hàng cờ đoán theo máy, dựng lại quanh tiếng vừa chọn.
            if (lanDau) { ngu = n; hangLuu = emptyList() }
            dongChonNgu()
            luu.edit().putBoolean("daChonNgu", true).apply()
            doiNgu(n)
            if (lanDau && tab == 1) doBe.vao()
        }
        chonNgu = v
        phu(v)
    }

    private fun dongChonNgu() {
        chonNgu?.let(goc::removeView)
        chonNgu = null
        than.visibility = View.VISIBLE
    }

    private fun moPhuHuynh() {
        am.tamDung()
        doBe.ra()
        val v = PhuHuynhView(this) { dongPhuHuynh() }
        phuHuynh = v
        phu(v)
    }

    private fun dongPhuHuynh() {
        phuHuynh?.let(goc::removeView)
        phuHuynh = null
        than.visibility = View.VISIBLE
        am.batDau(nhac)
        if (tab == 1) doBe.vao()
    }

    fun hoiPhuHuynh(chu: String, qua: () -> Unit) {
        val v = HoiPhuHuynhView(this, chu, dong = { dongHoi() }) { dongHoi(); qua() }
        hoi = v
        goc.addView(v, FrameLayout.LayoutParams(MP, MP))
    }

    private fun dongHoi() {
        hoi?.let(goc::removeView)
        hoi = null
    }

    /** Lớp phủ kín màn: ẩn màn dưới để TalkBack không đọc lẫn và khỏi vẽ thừa. */
    private fun phu(v: View) {
        goc.addView(v, FrameLayout.LayoutParams(MP, MP))
        than.visibility = View.INVISIBLE
        datLe()
    }

    fun moWeb(url: String) {
        try { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))) } catch (e: ActivityNotFoundException) { }
    }

    @Deprecated("Android 5–12 vẫn gọi đường này")
    @Suppress("DEPRECATION")
    override fun onBackPressed() {
        when {
            hoi != null -> dongHoi()
            phuHuynh != null -> dongPhuHuynh()
            chonNgu != null && luu.getBoolean("daChonNgu", false) -> dongChonNgu()
            else -> super.onBackPressed()
        }
    }

    // ---- vòng đời

    override fun onStart() {
        super.onStart()
        if (phuHuynh == null) am.batDau(nhac)
        if (tab == 1 && phuHuynh == null && chonNgu == null) doBe.vao()
    }

    override fun onStop() {
        super.onStop()
        doBe.ra()
        am.tamDung()
    }

    override fun onDestroy() {
        super.onDestroy()
        am.giaiPhong()
        ve.xoaKho()
    }

    override fun onWindowFocusChanged(co: Boolean) {
        super.onWindowFocusChanged(co)
        if (co) toanMan()
    }

    @Suppress("DEPRECATION")
    override fun onTrimMemory(muc: Int) {
        super.onTrimMemory(muc)
        if (muc >= TRIM_MEMORY_RUNNING_CRITICAL) ve.xoaKho()
    }

    // ---- mảnh dùng chung

    /** Chữ một dòng, tự nhỏ lại khi hẹp (setAutoSize chỉ có từ Android 8). */
    @SuppressLint("ViewConstructor")
    private class ChuVua(m: MainActivity, private val co: Float) : TextView(m) {
        override fun onMeasure(w: Int, h: Int) {
            val rong = View.MeasureSpec.getSize(w) - paddingLeft - paddingRight
            if (View.MeasureSpec.getMode(w) != View.MeasureSpec.UNSPECIFIED && rong > 0) {
                setTextSize(TypedValue.COMPLEX_UNIT_PX, co)
                val can = paint.measureText(text.toString())
                if (can > rong) setTextSize(TypedValue.COMPLEX_UNIT_PX, co * maxOf(0.55f, rong / can * 0.98f))
            }
            super.onMeasure(w, h)
        }
    }

    fun chuVua(s: String, co: Float, mau: Int): TextView = ChuVua(this, co * ve.k * ve.matDo).apply {
        text = s
        setTextColor(mau)
        typeface = Ve.DAM
        includeFontPadding = false
        maxLines = 1
    }

    fun co(n: MQNgu) = ImageView(this).apply {
        setImageBitmap(ve.anh("co/co_${n.co}.png"))
        scaleType = ImageView.ScaleType.FIT_XY
        clipToOutline = true
        outlineProvider = object : ViewOutlineProvider() {
            override fun getOutline(v: View, o: Outline) = o.setRoundRect(0, 0, v.width, v.height, v.width * 0.12f)
        }
    }

    fun nutTron(icon: Int, moTa: String, lam: () -> Unit) = FrameLayout(this).apply {
        addView(ImageView(this@MainActivity).apply {
            setImageResource(icon)
            imageTintList = android.content.res.ColorStateList.valueOf(Color.WHITE)
            background = ve.nenBo(Color.argb(90, 0, 0, 0), ve.dk(20).toFloat())
            setPadding(ve.dk(6), ve.dk(6), ve.dk(6), ve.dk(6))
        }, FrameLayout.LayoutParams(ve.dk(32), ve.dk(32), Gravity.CENTER))
        contentDescription = moTa
        setOnClickListener { lam() }
    }

    private fun nutTren(icon: Int, chu: String, lam: () -> Unit) = LinearLayout(this).apply {
        gravity = Gravity.CENTER_VERTICAL
        background = ve.nenBo(Ve.trang(0.85f), ve.dk(18).toFloat())
        setPadding(ve.dk(12), 0, ve.dk(12), 0)
        minimumHeight = ve.dk(36)
        addView(ve.icon(icon, Ve.DO_), LinearLayout.LayoutParams(ve.dk(18), ve.dk(18)))
        addView(ve.chu(chu, 14f).apply { maxLines = 1 }, LinearLayout.LayoutParams(WC, WC).apply { leftMargin = ve.dk(5) })
        contentDescription = chu
        setOnClickListener { lam() }
    }

    /** Nút trang phụ huynh: phải GIỮ 1 giây — bé bấm nhầm không lọt vào. Chạm nhẹ thì hiện lời nhắc. */
    @SuppressLint("ViewConstructor")
    private class NutPhuHuynh(m: MainActivity, private val mo: () -> Unit) : LinearLayout(m) {
        private val nhac = m.ve.chu(m.ngu["phuHuynh"], 13f, Color.argb(153, 0, 0, 0)).apply {
            gravity = Gravity.RIGHT or Gravity.CENTER_VERTICAL
            maxLines = 2
            visibility = View.INVISIBLE
        }
        private val tron = m.ve.icon(R.drawable.ic_khoa, Color.WHITE).apply {
            background = m.ve.nenBo(Color.argb(64, 0, 0, 0), m.ve.dk(17).toFloat())
            val dem = m.ve.dk(8)
            setPadding(dem, dem, dem, dem)
            contentDescription = m.ngu["phuHuynh"]
        }
        private val an = Runnable { nhac.visibility = View.INVISIBLE }
        private val lau = Runnable { mo() }

        init {
            gravity = Gravity.RIGHT or Gravity.CENTER_VERTICAL
            addView(nhac, LayoutParams(0, WC, 1f).apply { rightMargin = m.ve.dk(6); leftMargin = m.ve.dk(6) })
            addView(tron, LayoutParams(m.ve.dk(34), m.ve.dk(34)))
            @SuppressLint("ClickableViewAccessibility")
            tron.setOnTouchListener { v, e ->
                when (e.actionMasked) {
                    MotionEvent.ACTION_DOWN -> {
                        nhac.visibility = View.VISIBLE
                        removeCallbacks(an)
                        postDelayed(an, 2500)
                        postDelayed(lau, 1000)
                        v.animate().scaleX(1.25f).scaleY(1.25f).setDuration(1000).start()
                    }
                    MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                        removeCallbacks(lau)
                        v.animate().scaleX(1f).scaleY(1f).setDuration(150).start()
                    }
                }
                true
            }
            // TalkBack: chạm đúp mở thẳng.
            tron.setOnClickListener { mo() }
        }
    }
}
