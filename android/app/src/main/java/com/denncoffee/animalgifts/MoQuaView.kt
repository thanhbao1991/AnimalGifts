package com.denncoffee.animalgifts

import android.annotation.SuppressLint
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * Tab Mở quà: chạm hộp → nắp bay, con vật nhảy từ trong hộp lên, đọc tên. Chạm con vật → đọc lại; chạm hộp → đóng lại, lắc chờ
 * lượt mới. Hộp mở tách 3 lớp nắp / thân / mặt trước để con vật chui từ TRONG hộp ra. Vẽ tay một view duy nhất cho nhẹ máy cũ.
 */
@SuppressLint("ViewConstructor")
class MoQuaView(private val app: MainActivity) : View(app) {
    private val ve = app.ve
    private val tui = MQTui(app.d)
    private var con: MQDongVat? = null
    private var daMo = false
    private var tuLuc = 0L          // lúc mở/đóng gần nhất
    private var nhunLuc = 0L
    private var khoaToi = 0L
    private val phao = PhaoGiay(ve.matDo)
    private val tia = TiaSang()
    private val but = ButChuTo(ve)
    private val p = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
    private val bong = Paint(Paint.ANTI_ALIAS_FLAG)
    private val chuCham = ButChuTo(ve)
    private val r = RectF()

    private fun luc() = SystemClock.uptimeMillis()

    init {
        isClickable = true
        contentDescription = app.ngu["cham"]
    }

    /** Đổi tiếng giữa lúc đang mở: nghe ngay tên con này bằng tiếng vừa chọn. */
    fun doiNgu() {
        con?.takeIf { daMo }?.let { app.am.doc(it, app.ngu) }
        capNhatMoTa()
        invalidate()
    }

    /** Chụp ảnh giới thiệu: hộp mở sẵn một con. */
    fun moSan(c: MQDongVat) {
        con = c
        daMo = true
        tuLuc = luc() - 5000
        phao.ban(luc())
        invalidate()
    }

    private fun capNhatMoTa() { contentDescription = con?.takeIf { daMo }?.ten(app.ngu) ?: app.ngu["cham"] }

    private fun rong() = min(width * 0.80f, (height - ve.dk(90)) / 1.52f)
    private fun day() = (height + ve.dk(74) + rong() * 1.52f) / 2

    @SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(e: MotionEvent): Boolean {
        if (e.actionMasked != MotionEvent.ACTION_DOWN) return true
        // Từ miệng hộp trở lên là con vật, trở xuống là hộp — chia cả màn làm hai cho ngón tay bé dễ trúng.
        if (daMo && e.y < day() - rong() * TY_LE_THAN * 0.74f) chamConVat() else chamHop()
        return true
    }

    /** TalkBack bấm: đang mở thì đọc lại rồi đóng ở lần sau. */
    override fun performClick(): Boolean {
        super.performClick()
        chamHop()
        return true
    }

    private fun chamHop() {
        // Bé hay đập liên tục: bỏ qua các lần chạm dồn trong lúc hộp đang bật ra/đóng lại.
        if (luc() < khoaToi) return
        if (daMo) dong() else mo()
        capNhatMoTa()
        invalidate()
    }

    private fun chamConVat() {
        val c = con ?: return
        if (luc() < khoaToi) return
        khoaToi = luc() + 600
        nhunLuc = luc()
        app.am.doc(c, app.ngu)
        invalidate()
    }

    private fun mo() {
        val moi = tui.boc(app.hinhThat)
        // Khoá đủ lâu để bé nghe trọn tên rồi mới đóng được hộp.
        khoaToi = luc() + 1700
        con = moi
        app.themDaMo(moi)
        daMo = true
        tuLuc = luc()
        nhunLuc = 0
        phao.ban(tuLuc)
        performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        app.am.keu("mo")
        app.am.doc(moi, app.ngu, 550)
    }

    private fun dong() {
        khoaToi = luc() + 450
        daMo = false
        tuLuc = luc()
    }

    /** Lò xo giống bản iOS (độ cứng 170, cản 12): 0 → 1, vọt nhẹ rồi về. */
    private fun loXo(t: Float): Float {
        val a = 6f
        val w = 11.57f
        return 1 - exp(-a * t) * (cos(w * t) + a / w * sin(w * t))
    }

    override fun onDraw(c: Canvas) {
        val bay = luc()
        val t = (bay - tuLuc) / 1000f
        val h = if (tuLuc == 0L) 0f else if (daMo) loXo(t) else 1 - min(1f, t / 0.35f).let { it * it * (3 - 2 * it) }
        val mo = h.coerceIn(0f, 1f)
        val rong = rong()
        val day = day()
        val caoThan = rong * TY_LE_THAN
        val giua = width / 2f
        val lech = rong * 0.06f     // dải nơ bên phải dài hơn → thân hộp lệch trái trong ảnh

        tia.ve(c, giua, height / 2f, max(width, height).toFloat(), bay, mo)

        val yChu = day - rong * 1.52f - ve.dk(37)
        if (mo < 1) {
            val s = app.ngu["cham"]
            chuCham.dat(s, 24f, width - 2f * ve.dp(16))
            chuCham.viet(c, s, giua, yChu, 1 - mo)
        }

        val x = con
        if (x != null && mo > 0) {
            // Nắp: từ miệng hộp bay lên góc phải, vừa bay vừa nghiêng.
            c.save()
            c.translate(giua + rong * 0.27f * h, day - rong * (0.34f + 0.79f * h))
            c.rotate(14 * h)
            val ty = 0.9f - 0.28f * h
            c.scale(ty, ty)
            anh(c, "hinh/hop_nap.webp", 0f, 0f, rong, mo)
            c.restore()
            anh(c, "hinh/hop_than.webp", giua + lech, day, rong, mo)

            var ty2 = 0.25f + 0.75f * h
            if (nhunLuc > 0) {
                val n = (bay - nhunLuc) / 1000f
                ty2 *= 1 + 0.1f * (if (n < 0.13f) n / 0.13f else exp(-4 * (n - 0.13f)) * cos(14 * (n - 0.13f)))
            }
            val co = rong * 0.76f * ty2
            val duoi = day - caoThan * (0.1f + 0.69f * h)
            anh(c, x.anh(app.hinhThat), giua, duoi, co, mo)
            // Mặt trước của hộp che con vật lúc còn chui lên; lên tới nơi thì cả con ở trên miệng hộp, thấy đủ chân.
            anh(c, "hinh/hop_truoc.webp", giua + lech, day, rong, mo)

            val ten = x.ten(app.ngu)
            c.save()
            val tc = 0.4f + 0.6f * h
            c.scale(tc, tc, giua, yChu)
            but.dat(ten, 46f, width - 2f * ve.dp(16))
            but.viet(c, ten, giua, yChu, mo)
            c.restore()
        }
        if (mo < 1) {
            c.save()
            c.rotate(5 * sin(bay % 100_000 / 1000f * 2 * PI.toFloat() * 2.2f), giua, day)
            val ty = 1 + 0.1f * h
            c.scale(ty, ty, giua, day)
            anh(c, "hinh/hop_dong.webp", giua, day, rong * 0.95f, 1 - mo)
            c.restore()
        }
        phao.ve(c, bay, width, height)
        if (isShown) postInvalidateOnAnimation()
    }

    /** Vẽ ảnh bề ngang `rong`, căn giữa theo x, chạm đáy ở y. */
    private fun anh(c: Canvas, ten: String, x: Float, y: Float, rong: Float, mo: Float) {
        val b = ve.anh(ten, (rong() * 0.8f).toInt()) ?: return
        r.set(x - rong / 2, y - rong * b.height / b.width, x + rong / 2, y)
        p.alpha = (255 * mo).toInt()
        c.drawBitmap(b, null, r, p)
    }

    override fun onVisibilityAggregated(isVisible: Boolean) {
        super.onVisibilityAggregated(isVisible)
        if (isVisible) invalidate()
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        invalidate()
    }

    private companion object { const val TY_LE_THAN = 447f / 823 }
}
