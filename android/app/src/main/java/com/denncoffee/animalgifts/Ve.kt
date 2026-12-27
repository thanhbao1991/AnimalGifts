package com.denncoffee.animalgifts

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.text.TextPaint
import android.util.LruCache
import android.view.View
import android.widget.ImageView
import android.widget.TextView
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/** Màu, cỡ, hình dùng chung. */
class Ve(private val ctx: Context) {
    val matDo = ctx.resources.displayMetrics.density
    val bang = ctx.resources.configuration.smallestScreenWidthDp >= 600

    /** Máy tính bảng: chữ và nút to hơn cho vừa màn. */
    val k = if (bang) 1.5f else 1f

    fun dp(x: Number) = (x.toFloat() * matDo + 0.5f).toInt()
    fun dk(x: Number) = (x.toFloat() * k * matDo + 0.5f).toInt()

    fun nenBo(mau: Int, bo: Float, vien: Int = 0, day: Int = 0) = GradientDrawable().apply {
        setColor(mau)
        cornerRadius = bo
        if (day > 0) setStroke(day, vien)
    }

    fun chu(s: String, co: Float, mau: Int = DO_, dam: Boolean = true) = TextView(ctx).apply {
        text = s
        // Cỡ chữ theo dp chứ không theo cỡ chữ hệ thống: chỗ chứa cố định, chữ phóng to sẽ tràn khung.
        setTextSize(android.util.TypedValue.COMPLEX_UNIT_PX, co * k * matDo)
        setTextColor(mau)
        if (dam) typeface = DAM
        includeFontPadding = false
    }

    fun icon(id: Int, mau: Int) = ImageView(ctx).apply {
        setImageResource(id)
        imageTintList = ColorStateList.valueOf(mau)
    }

    private val kho = object : LruCache<String, Bitmap>((Runtime.getRuntime().maxMemory() / 1024 / 6).toInt()) {
        override fun sizeOf(key: String, value: Bitmap) = value.byteCount / 1024
    }

    /** Ảnh trong assets, giải mã vừa cỡ cần dùng để máy ít RAM không tràn. */
    fun anh(ten: String, canRong: Int = 0): Bitmap? {
        val o = BitmapFactory.Options()
        if (canRong > 0) {
            o.inJustDecodeBounds = true
            ctx.assets.open(ten).use { BitmapFactory.decodeStream(it, null, o) }
            var s = 1
            while (o.outWidth / (s * 2) >= canRong) s *= 2
            o.inSampleSize = s
            o.inJustDecodeBounds = false
        }
        val khoa = "$ten@${o.inSampleSize}"
        kho.get(khoa)?.let { return it }
        return ctx.assets.open(ten).use { BitmapFactory.decodeStream(it, null, o) }?.also { kho.put(khoa, it) }
    }

    fun xoaKho() = kho.evictAll()

    companion object {
        val DO_ = Color.rgb(204, 31, 51)
        val CAM = Color.rgb(255, 158, 41)
        val XANH = Color.rgb(69, 191, 110)
        val DEN = Color.argb(217, 0, 0, 0)
        val DAM: Typeface = Typeface.create("sans-serif-black", Typeface.NORMAL)

        fun trang(a: Float) = Color.argb((a * 255).toInt(), 255, 255, 255)
    }
}

/** Chữ to viền trắng, tự nhỏ lại cho vừa một dòng. */
class ButChuTo(private val ve: Ve) {
    private val p = TextPaint(Paint.ANTI_ALIAS_FLAG).apply { typeface = Ve.DAM; textAlign = Paint.Align.CENTER; strokeJoin = Paint.Join.ROUND }

    /** Đặt cỡ vừa `rong`, trả về bề ngang thật. */
    fun dat(s: String, co: Float, rong: Float): Float {
        p.textSize = co * ve.k * ve.matDo
        val w = p.measureText(s)
        if (w > rong) p.textSize *= max(0.4f, rong / w)
        return p.measureText(s)
    }

    /** Chữ căn giữa điểm (x, y). */
    fun viet(c: Canvas, s: String, x: Float, y: Float, mo: Float = 1f) {
        val nen = y - (p.ascent() + p.descent()) / 2
        p.style = Paint.Style.STROKE
        p.strokeWidth = 6 * ve.matDo
        p.color = Color.WHITE
        p.alpha = (255 * mo).toInt()
        c.drawText(s, x, nen, p)
        p.style = Paint.Style.FILL
        p.color = Ve.DO_
        p.alpha = (255 * mo).toInt()
        c.drawText(s, x, nen, p)
    }
}

/** View chữ to viền trắng, có thể kèm biểu tượng loa. */
class ChuTo(ctx: Context, private val ve: Ve, private val co: Float, private val loa: Boolean = false) : View(ctx) {
    private val but = ButChuTo(ve)
    var chu = ""
        set(v) { field = v; contentDescription = v; invalidate() }

    override fun onDraw(c: Canvas) {
        val coLoa = if (loa) ve.dk(24) else 0
        val cach = if (loa) ve.dk(12) else 0
        val w = but.dat(chu, co, width - paddingLeft - paddingRight - coLoa - cach - 8 * ve.matDo)
        val trai = (width - w - coLoa - cach) / 2
        but.viet(c, chu, trai + w / 2, height / 2f)
        if (!loa) return
        @Suppress("DEPRECATION")
        val d = resources.getDrawable(R.drawable.ic_loa).mutate()
        d.setTint(Ve.DO_)
        val x = (trai + w + cach).toInt()
        d.setBounds(x, (height - coLoa) / 2, x + coLoa, (height + coLoa) / 2)
        d.draw(c)
    }
}

/** Pháo giấy: gọi ban(), rồi mỗi khung hình gọi ve() tới khi trả về false. */
class PhaoGiay(private val matDo: Float) {
    private class Manh(val ngang: Float, val len: Float, val xoay: Float, val co: Float, val mau: Int)

    private var manh = emptyList<Manh>()
    private var tu = 0L
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)
    private val r = RectF()

    fun ban(luc: Long) {
        tu = luc
        manh = List(46) { i ->
            Manh(so(-0.62f, 0.62f), so(0.45f, 1.15f), so(-320f, 320f), so(4f, 7.5f) * matDo, MAU[i % MAU.size])
        }
    }

    private fun so(a: Float, b: Float) = a + Random.nextFloat() * (b - a)

    fun ve(c: Canvas, luc: Long, rong: Int, cao: Int): Boolean {
        val t = (luc - tu) / 1000f
        if (manh.isEmpty() || t !in 0f..DAI) return false
        for (m in manh) {
            // Bắn lên rồi rơi (có cản gió theo chiều ngang).
            val x = 0.5f * rong + m.ngang * rong * (1 - exp(-2.2f * t))
            val y = 0.6f * cao - m.len * cao * t + 0.55f * cao * t * t
            val day = max(1.5f, m.co * abs(cos(t * 5 + m.xoay)))
            p.color = m.mau
            p.alpha = (255 * min(1f, (DAI - t) / 0.7f)).toInt()
            c.save()
            c.translate(x, y)
            c.rotate(m.xoay * t)
            r.set(-m.co, -day / 2, m.co, day / 2)
            c.drawRoundRect(r, matDo, matDo, p)
            c.restore()
        }
        return true
    }

    private companion object {
        const val DAI = 2.6f
        val MAU = intArrayOf(Color.rgb(255, 89, 97), Color.rgb(255, 191, 41), Color.rgb(69, 191, 110), Color.rgb(79, 140, 255), Color.rgb(191, 110, 242))
    }
}

/** Lớp pháo giấy phủ lên trên một màn. */
class PhaoGiayView(ctx: Context, ve: Ve) : View(ctx) {
    private val phao = PhaoGiay(ve.matDo)

    fun ban() {
        phao.ban(android.os.SystemClock.uptimeMillis())
        invalidate()
    }

    override fun onDraw(c: Canvas) {
        if (phao.ve(c, android.os.SystemClock.uptimeMillis(), width, height)) postInvalidateOnAnimation()
    }
}

/** Chùm 12 tia sáng, xoay 40 giây một vòng. */
class TiaSang {
    private val p = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.WHITE }
    private val duong = Path()
    private var co = 0f

    fun ve(c: Canvas, x: Float, y: Float, dai: Float, luc: Long, mo: Float) {
        if (mo <= 0f) return
        if (co != dai) {
            co = dai
            duong.reset()
            for (i in 0 until 12) {
                val a = i * Math.PI / 6
                duong.moveTo(0f, 0f)
                duong.lineTo(dai * cos(a).toFloat(), dai * sin(a).toFloat())
                duong.lineTo(dai * cos(a + Math.PI / 12).toFloat(), dai * sin(a + Math.PI / 12).toFloat())
                duong.close()
            }
        }
        p.alpha = (66 * min(1f, mo)).toInt()
        c.save()
        c.translate(x, y)
        c.rotate(luc % 40_000 * 360f / 40_000)
        c.drawPath(duong, p)
        c.restore()
    }
}
