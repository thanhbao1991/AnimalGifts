package com.denncoffee.animalgifts

import android.content.Context
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper

/** Toàn bộ âm thanh: nhạc nền lặp, tiếng động, giọng đọc tên. File nằm trong app — không cần mạng. */
class Am(private val ctx: Context) {
    private val hen = Handler(Looper.getMainLooper())
    private var nhac: MediaPlayer? = null
    private var giong: MediaPlayer? = null
    private val dong = HashMap<String, MediaPlayer>()
    private var batNhac = true
    private var dangChay = false

    fun batDau(nhacBat: Boolean) {
        dangChay = true
        if (nhac == null) {
            nhac = tao("am/mq_nhac.m4a")?.apply { isLooping = true }
            for (t in listOf("mo", "dung", "sai")) tao("am/mq_$t.m4a")?.let { it.setVolume(0.5f, 0.5f); dong[t] = it }
        }
        toNhac(TO_NHAC)
        datNhac(nhacBat)
    }

    /** Xuống nền, hoặc phụ huynh mở trang riêng: dừng hết tiếng. */
    fun tamDung() {
        dangChay = false
        hen.removeCallbacksAndMessages(null)
        nhac?.takeIf { it.isPlaying }?.pause()
        boGiong()
    }

    /** Đóng hẳn app: trả lại bộ giải mã. */
    fun giaiPhong() {
        tamDung()
        nhac?.release()
        nhac = null
        dong.values.forEach { it.release() }
        dong.clear()
    }

    fun datNhac(bat: Boolean) {
        batNhac = bat
        val p = nhac ?: return
        if (bat && dangChay) p.start() else if (p.isPlaying) p.pause()
    }

    fun keu(t: String) {
        val p = dong[t] ?: return
        p.seekTo(0)
        p.start()
    }

    /** Đọc tên con vật sau `tre` mili giây (chừa chỗ cho tiếng mở quà). Nhạc nhỏ lại trong lúc đọc. */
    fun doc(con: MQDongVat, ngu: MQNgu, tre: Long = 0) {
        hen.removeCallbacksAndMessages(null)
        boGiong()
        val p = tao(con.tieng(ngu)) ?: return
        giong = p
        toNhac(TO_NHAC_KHI_DOC)
        p.setOnCompletionListener { hen.postDelayed({ toNhac(TO_NHAC) }, 250) }
        hen.postDelayed({ if (giong === p && dangChay) p.start() }, tre)
    }

    private fun toNhac(v: Float) { nhac?.setVolume(v, v) }

    private fun boGiong() {
        giong?.release()
        giong = null
    }

    @Suppress("DEPRECATION")
    private fun tao(ten: String): MediaPlayer? = try {
        ctx.assets.openFd(ten).use { f ->
            MediaPlayer().apply {
                setAudioStreamType(AudioManager.STREAM_MUSIC)
                setDataSource(f.fileDescriptor, f.startOffset, f.length)
                prepare()
            }
        }
    } catch (e: Exception) { null }

    private companion object {
        const val TO_NHAC = 0.22f
        const val TO_NHAC_KHI_DOC = 0.06f
    }
}
