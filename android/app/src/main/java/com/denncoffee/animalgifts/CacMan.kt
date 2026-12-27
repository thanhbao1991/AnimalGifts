package com.denncoffee.animalgifts

import android.annotation.SuppressLint
import android.graphics.Color
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.View
import android.view.ViewGroup
import android.view.animation.CycleInterpolator
import android.view.animation.OvershootInterpolator
import android.widget.BaseAdapter
import android.widget.FrameLayout
import android.widget.GridView
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import kotlin.math.max
import kotlin.math.min

private const val MP = ViewGroup.LayoutParams.MATCH_PARENT
private const val WC = ViewGroup.LayoutParams.WRAP_CONTENT

/** Tab Đố bé: đọc tên một con, bé chạm đúng hình trong 4 hình. Sai không phạt — con sai mờ đi, đọc lại tên cho bé thử tiếp. */
@SuppressLint("ViewConstructor")
class DoBeView(private val app: MainActivity) : FrameLayout(app) {
    private val ve = app.ve
    private val tui = MQTui(app.d)
    private var cau: MQCauDo? = null
    private val daSai = HashSet<String>()
    private var dung = false
    private val sao = ve.chu("", 22f).apply {
        gravity = Gravity.CENTER
        compoundDrawablePadding = ve.dk(6)
    }
    private val hoi = ChuTo(app, ve, 34f, loa = true)
    private val o = List(4) { ImageView(app).apply { scaleType = ImageView.ScaleType.FIT_CENTER } }
    private val phao = PhaoGiayView(app, ve)
    private val henCau = Runnable { cauMoi(350) }

    init {
        clipChildren = false
        val icon = app.getDrawable(R.drawable.ic_sao)!!.mutate()
        icon.setTint(Ve.CAM)
        icon.setBounds(0, 0, ve.dk(24), ve.dk(24))
        sao.setCompoundDrawables(icon, null, null, null)
        addView(sao)
        addView(hoi)
        hoi.setOnClickListener { cau?.let { app.am.doc(it.dap, app.ngu) } }
        o.forEachIndexed { i, v ->
            v.setOnClickListener { cau?.chon?.getOrNull(i)?.let { c -> chon(c, v) } }
            addView(v)
        }
        addView(phao)
    }

    // Tự xếp: máy tính bảng nằm ngang thì 4 hình một hàng, còn lại 2 hàng 2 hình.
    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        val rong = r - l
        val cao = b - t
        val cach = ve.dp(16)
        val cot = if (rong > cao * 1.15f) 4 else 2
        val hang = 4 / cot
        val co = max(ve.dp(60), min((rong - cach * (cot + 1)) / cot, (cao - ve.dk(118) - cach * hang) / hang))
        val caoSao = ve.dk(28)
        val caoHoi = ve.dk(56)
        val tong = caoSao + caoHoi + cach + co * hang + cach * (hang - 1)
        var y = max(0, (cao - tong) / 2)
        sao.measure(MeasureSpec.UNSPECIFIED, MeasureSpec.UNSPECIFIED)
        xep(sao, (rong - sao.measuredWidth) / 2, y, sao.measuredWidth, caoSao)
        y += caoSao
        xep(hoi, cach, y, rong - 2 * cach, caoHoi)
        y += caoHoi + cach
        val x0 = (rong - co * cot - cach * (cot - 1)) / 2
        for (i in 0 until 4) {
            val v = o[i]
            val dem = (co * 0.08f).toInt()
            v.setPadding(dem, dem, dem, dem)
            xep(v, x0 + i % cot * (co + cach), y + i / cot * (co + cach), co, co)
        }
        xep(phao, 0, 0, rong, cao)
    }

    private fun xep(v: View, x: Int, y: Int, w: Int, h: Int) {
        v.measure(MeasureSpec.makeMeasureSpec(w, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(h, MeasureSpec.EXACTLY))
        v.layout(x, y, x + w, y + h)
    }

    /** Vào tab, hoặc từ nền trở lại. */
    fun vao() {
        capNhatSao()
        if (cau == null || dung) cauMoi(300)
    }

    fun ra() { removeCallbacks(henCau) }

    fun doiNgu() {
        ghiChu()
        cau?.takeIf { !dung }?.let { app.am.doc(it.dap, app.ngu) }
    }

    fun doiHinh() = cauMoi(200)

    private fun capNhatSao() {
        sao.text = app.sao.toString()
        sao.requestLayout()
    }

    private fun ghiChu() {
        val c = cau ?: return
        hoi.chu = app.ngu.cauHoi(c.dap.ten(app.ngu))
        c.chon.forEachIndexed { i, x -> o[i].contentDescription = x.ten(app.ngu) }
    }

    private fun cauMoi(tre: Long) {
        removeCallbacks(henCau)
        dung = false
        daSai.clear()
        val c = MQCauDo(app.d, tui.boc(app.hinhThat), app.hinhThat)
        cau = c
        c.chon.forEachIndexed { i, x ->
            val v = o[i]
            v.animate().cancel()
            v.scaleX = 1f; v.scaleY = 1f; v.translationX = 0f
            v.background = ve.nenBo(Ve.trang(0.75f), ve.dp(26).toFloat())
            v.setImageBitmap(ve.anh(x.anh(app.hinhThat), 360))
            v.alpha = 0f
            v.animate().alpha(1f).setStartDelay(0).setDuration(250).setInterpolator(null).start()
        }
        ghiChu()
        app.am.doc(c.dap, app.ngu, tre)
    }

    private fun chon(x: MQDongVat, v: View) {
        val c = cau ?: return
        if (dung || x.id in daSai) return
        if (x === c.dap) {
            dung = true
            app.am.keu("dung")
            app.am.doc(x, app.ngu, 600)
            v.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
            v.background = ve.nenBo(Ve.trang(0.75f), ve.dp(26).toFloat(), Ve.XANH, ve.dp(6))
            v.bringToFront()
            phao.bringToFront()
            v.animate().scaleX(1.08f).scaleY(1.08f).setDuration(350).setInterpolator(OvershootInterpolator(3f)).start()
            for (k in o) if (k !== v) k.animate().alpha(0.35f).setDuration(250).start()
            app.themSao()
            capNhatSao()
            phao.ban()
            postDelayed(henCau, 2800)
        } else {
            daSai.add(x.id)
            app.am.keu("sai")
            app.am.doc(c.dap, app.ngu, 700)
            v.animate().alpha(0.35f).setDuration(400).start()
            android.animation.ObjectAnimator.ofFloat(v, "translationX", 0f, ve.dp(9).toFloat()).apply {
                interpolator = CycleInterpolator(3f)
                duration = 400
                start()
            }
        }
    }
}

/** Tab Sưu tập: các con bé đã mở được; chạm để nghe lại tên. Con chưa gặp vẫn hiện hình con đó nhưng tối đi, giữ nguyên dáng cho bé đoán. */
@SuppressLint("ViewConstructor")
class SuuTapView(private val app: MainActivity) : LinearLayout(app) {
    private val ve = app.ve
    private val dem = ChuTo(app, ve, 28f)
    private val luoi = GridView(app)

    private val toi = ColorMatrixColorFilter(ColorMatrix().apply { setScale(0.22f, 0.22f, 0.22f, 1f) })

    private class O(val khung: LinearLayout, val hinh: ImageView, val ten: TextView)

    private val bo = object : BaseAdapter() {
        override fun getCount() = app.d.con.size
        override fun getItem(i: Int) = app.d.con[i]
        override fun getItemId(i: Int) = i.toLong()

        override fun getView(i: Int, cu: View?, cha: ViewGroup): View {
            val o = cu?.tag as? O ?: taoO()
            val c = app.d.con[i]
            val co = c.id in app.daMo
            o.khung.background = ve.nenBo(Ve.trang(if (co) 0.75f else 0.35f), ve.dp(20).toFloat())
            o.hinh.setImageBitmap(ve.anh(c.anh(app.hinhThat), ve.dk(80)))
            o.hinh.colorFilter = if (co) null else toi
            o.ten.text = if (co) c.ten(app.ngu) else "?"
            o.ten.setTextColor(if (co) Ve.DO_ else Color.GRAY)
            return o.khung
        }

        override fun isEnabled(i: Int) = app.d.con[i].id in app.daMo
        override fun areAllItemsEnabled() = false
    }

    private fun taoO(): O {
        val k = LinearLayout(app).apply {
            orientation = VERTICAL
            gravity = Gravity.CENTER
            setPadding(ve.dp(4), ve.dp(8), ve.dp(4), ve.dp(8))
        }
        val h = ImageView(app)
        val t = app.chuVua("", 14f, Ve.DO_).apply { gravity = Gravity.CENTER }
        k.addView(h, LayoutParams(ve.dk(80), ve.dk(80)))
        k.addView(t, LayoutParams(MP, ve.dk(20)))
        return O(k, h, t).also { k.tag = it }
    }

    init {
        orientation = VERTICAL
        addView(dem, LayoutParams(MP, ve.dk(44)))
        luoi.apply {
            numColumns = GridView.AUTO_FIT
            columnWidth = ve.dk(92)
            stretchMode = GridView.STRETCH_COLUMN_WIDTH
            horizontalSpacing = ve.dp(12)
            verticalSpacing = ve.dp(12)
            clipToPadding = false
            setPadding(ve.dp(14), ve.dp(8), ve.dp(14), ve.dp(12))
            setSelector(android.R.color.transparent)
            isVerticalScrollBarEnabled = false
            adapter = bo
            setOnItemClickListener { _, v, i, _ ->
                app.am.doc(app.d.con[i], app.ngu)
                val h = (v.tag as O).hinh
                h.scaleX = 1.18f; h.scaleY = 1.18f
                h.animate().scaleX(1f).scaleY(1f).setDuration(500).setInterpolator(OvershootInterpolator(4f)).start()
            }
        }
        addView(luoi, LayoutParams(MP, 0, 1f))
    }

    fun capNhat() {
        dem.chu = "${app.d.con.count { it.id in app.daMo }} / ${app.d.con.size}"
        bo.notifyDataSetChanged()
    }
}

/** Mời chọn ngôn ngữ: hiện ở lần đầu mở app (chưa có nút đóng), sau đó mở lại bằng nút quả địa cầu. */
@SuppressLint("ViewConstructor")
class ChonNguView(private val app: MainActivity, dongDuoc: Boolean, dong: () -> Unit, chon: (MQNgu) -> Unit) : LinearLayout(app) {
    init {
        val ve = app.ve
        orientation = VERTICAL
        gravity = Gravity.CENTER_HORIZONTAL
        background = app.nen()
        isClickable = true

        val dau = FrameLayout(app)
        val hop = ImageView(app).apply { setImageBitmap(ve.anh("hinh/hop_dong.webp")); scaleType = ImageView.ScaleType.FIT_CENTER }
        dau.addView(hop, FrameLayout.LayoutParams(MP, ve.dk(92)).apply { topMargin = ve.dp(8) })
        if (dongDuoc) dau.addView(app.nutTron(R.drawable.ic_dong, app.ngu["phDong"], dong),
            FrameLayout.LayoutParams(ve.dk(44), ve.dk(44), Gravity.TOP or Gravity.RIGHT).apply { setMargins(0, ve.dp(8), ve.dp(12), 0) })
        addView(dau, LayoutParams(MP, WC))
        addView(ve.chu(app.ngu["chonTieng"], 24f).apply { gravity = Gravity.CENTER; setPadding(ve.dp(16), ve.dp(10), ve.dp(16), ve.dp(10)) }, LayoutParams(MP, WC))

        val ds = listOf(app.ngu) + app.d.ngu.filter { it !== app.ngu }
        val hang = LinearLayout(app).apply { orientation = VERTICAL; setPadding(ve.dp(10), 0, ve.dp(10), ve.dp(20)) }
        val rongMan = resources.displayMetrics.widthPixels
        val cot = (min(rongMan, ve.dp(900)) / ve.dk(152)).coerceIn(2, 5)
        for (nhom in ds.chunked(cot)) {
            val h = LinearLayout(app)
            for (i in 0 until cot) {
                val n = nhom.getOrNull(i)
                h.addView(if (n == null) View(app) else nut(n, n === app.ngu, chon), LayoutParams(0, ve.dk(58), 1f).apply { setMargins(ve.dp(6), ve.dp(6), ve.dp(6), ve.dp(6)) })
            }
            hang.addView(h, LayoutParams(MP, WC))
        }
        val cuon = ScrollView(app).apply { isVerticalScrollBarEnabled = false }
        val giua = FrameLayout(app)
        giua.addView(hang, FrameLayout.LayoutParams(min(rongMan, ve.dp(900)), WC, Gravity.CENTER_HORIZONTAL))
        cuon.addView(giua)
        addView(cuon, LayoutParams(MP, 0, 1f))
    }

    private fun nut(n: MQNgu, chonSan: Boolean, chon: (MQNgu) -> Unit) = LinearLayout(app).apply {
        val ve = app.ve
        gravity = Gravity.CENTER_VERTICAL
        setPadding(ve.dk(12), 0, ve.dk(8), 0)
        background = ve.nenBo(Ve.trang(0.92f), ve.dp(18).toFloat(), Ve.CAM, if (chonSan) ve.dp(4) else 0)
        addView(app.co(n), LayoutParams(ve.dk(42), ve.dk(28)))
        addView(app.chuVua(n.ten, 17f, Ve.DEN), LayoutParams(0, WC, 1f).apply { leftMargin = ve.dk(10) })
        contentDescription = n.ten
        setOnClickListener { chon(n) }
    }
}

/** Trang cho phụ huynh. Link ra ngoài duy nhất (chính sách trên web) nằm sau một phép nhân — luật chương trình Gia đình của Google. */
@SuppressLint("ViewConstructor")
class PhuHuynhView(private val app: MainActivity, dong: () -> Unit) : LinearLayout(app) {
    init {
        val ve = app.ve
        val n = app.ngu
        orientation = VERTICAL
        setBackgroundColor(Color.WHITE)
        isClickable = true
        layoutDirection = if (n.phaiSangTrai) LAYOUT_DIRECTION_RTL else LAYOUT_DIRECTION_LTR

        val dau = LinearLayout(app).apply { gravity = Gravity.CENTER_VERTICAL; setPadding(ve.dp(16), ve.dp(16), ve.dp(16), ve.dp(12)) }
        dau.addView(app.chuVua(n["phTieuDe"], 22f, Ve.DO_), LayoutParams(0, WC, 1f))
        dau.addView(app.nutTron(R.drawable.ic_dong, n["phDong"], dong), LayoutParams(ve.dk(44), ve.dk(44)))
        addView(dau, LayoutParams(MP, WC))

        val nd = LinearLayout(app).apply { orientation = VERTICAL; setPadding(ve.dp(16), 0, ve.dp(16), ve.dp(24)) }
        fun muc(ten: String, chu: String) {
            nd.addView(ve.chu(ten, 18f, Ve.DEN).apply { setPadding(0, ve.dp(14), 0, ve.dp(6)) }, LayoutParams(MP, WC))
            nd.addView(ve.chu(chu, 16f, Ve.DEN, dam = false).apply { setLineSpacing(0f, 1.2f) }, LayoutParams(MP, WC))
        }
        muc("Animal Gifts", n["phGioiThieu"])
        muc(n["phRiengTu"], n["phRiengTuND"])
        nd.addView(ve.chu(n["phNutWeb"], 16f, Color.WHITE).apply {
            background = ve.nenBo(Ve.DO_, ve.dk(24).toFloat())
            setPadding(ve.dp(18), ve.dp(13), ve.dp(18), ve.dp(13))
            setOnClickListener { app.hoiPhuHuynh(n["phHoi"]) { app.moWeb("https://api.denncoffee.com/privacy/animal-gifts.html") } }
        }, LayoutParams(WC, WC).apply { topMargin = ve.dp(14) })
        muc(n["phNguon"], n["phNguonND"])
        nd.addView(ve.chu(app.docChu("MQGiayPhepFluentEmoji.txt"), 11f, Color.GRAY, dam = false).apply {
            typeface = android.graphics.Typeface.MONOSPACE
            textDirection = TEXT_DIRECTION_LTR
            setPadding(0, ve.dp(12), 0, 0)
        }, LayoutParams(MP, WC))
        addView(ScrollView(app).apply { addView(nd) }, LayoutParams(MP, 0, 1f))
    }
}

/** Phép nhân hai chữ số cho người lớn; sai thì đổi phép khác. */
@SuppressLint("ViewConstructor", "SetTextI18n")
class HoiPhuHuynhView(private val app: MainActivity, chu: String, private val dong: () -> Unit, private val qua: () -> Unit) : FrameLayout(app) {
    private val ve = app.ve
    private val phep = ve.chu("", 34f).apply { gravity = Gravity.CENTER }
    private var a = 0
    private var b = 0
    private var nhap = ""

    init {
        setBackgroundColor(Color.argb(115, 0, 0, 0))
        setOnClickListener { dong() }
        val hop = LinearLayout(app).apply {
            orientation = LinearLayout.VERTICAL
            background = ve.nenBo(Color.WHITE, ve.dp(24).toFloat())
            setPadding(ve.dp(20), ve.dp(20), ve.dp(20), ve.dp(20))
            isClickable = true
        }
        hop.addView(ve.chu(chu, 16f, Ve.DEN).apply { gravity = Gravity.CENTER })
        hop.addView(phep, LinearLayout.LayoutParams(MP, WC).apply { setMargins(0, ve.dp(10), 0, ve.dp(6)) })
        for (h in listOf("123", "456", "789", "✕0⌫")) {
            val hang = LinearLayout(app)
            // ✕ và ⌫ vẽ bằng biểu tượng: phông chữ Android 5 không có đủ hai ký tự này.
            for (k in h) hang.addView((when (k) {
                '✕' -> ve.icon(R.drawable.ic_dong, Ve.DEN)
                '⌫' -> ve.icon(R.drawable.ic_xoa, Ve.DEN)
                else -> ve.chu(k.toString(), 22f, Ve.DEN).apply { gravity = Gravity.CENTER }
            }).apply {
                if (this is ImageView) { scaleType = ImageView.ScaleType.FIT_CENTER; setPadding(0, ve.dk(11), 0, ve.dk(11)) }
                background = ve.nenBo(Color.argb(18, 0, 0, 0), ve.dp(12).toFloat())
                setOnClickListener { bam(k) }
            }, LinearLayout.LayoutParams(0, ve.dk(46), 1f).apply { setMargins(ve.dp(5), ve.dp(5), ve.dp(5), ve.dp(5)) })
            hop.addView(hang, LinearLayout.LayoutParams(MP, WC))
        }
        addView(hop, LayoutParams(ve.dk(270), WC, Gravity.CENTER))
        moi()
    }

    private fun moi() {
        a = (6..9).random()
        b = (6..9).random()
        nhap = ""
        ghi()
    }

    private fun ghi() { phep.text = "$a × $b = ${nhap.ifEmpty { "?" }}" }

    private fun bam(k: Char) {
        when (k) {
            '✕' -> return dong()
            '⌫' -> nhap = nhap.dropLast(1)
            else -> nhap += k
        }
        ghi()
        if (nhap.length < 2) return
        if (nhap.toInt() == a * b) qua() else moi()
    }
}
