package com.denncoffee.animalgifts

import org.json.JSONArray
import org.json.JSONObject

// Animal Gifts — bản Android. Cùng cách chơi, cùng dữ liệu (thư mục chung/) với bản iOS; sửa bên này thì sửa cả bên kia.
// KHÔNG gọi mạng, không quyền, không thư viện ngoài.

/** Một thứ tiếng: giọng đọc + chữ trên màn hình (chung/MQChu.json). */
class MQNgu(private val o: JSONObject) {
    val ma: String = o.getString("ma")
    val ten: String = o.getString("ten")
    val co: String = o.getString("co")
    val phaiSangTrai get() = ma == "ar"

    /** Chữ theo khoá: moQua, doBe, suuTap, cham, hinhVe, hinhThat, nhac, phuHuynh, chonTieng, dongHop, ph… */
    operator fun get(khoa: String): String = o.getString(khoa)

    /** Câu đố hiện trên màn (chỉ đọc thành tiếng tên con vật). */
    fun cauHoi(ten: String) = o.getString("hoi").replace("{}", if (o.getBoolean("hoiThuong")) ten.lowercase() else ten)
}

/** Mã cũng là tên ảnh (hinh/mq_, hinh/mqt_) và tên file tiếng (am/mq_<tiếng>_<mã>.m4a). */
class MQDongVat(o: JSONObject) {
    val id: String = o.getString("id")
    val that: Boolean = o.getBoolean("that")
    private val ten = o.getJSONObject("ten")

    fun ten(n: MQNgu): String = ten.optString(n.ma)
    fun anh(dungThat: Boolean) = "hinh/" + (if (dungThat && that) "mqt_" else "mq_") + id + ".webp"
    fun tieng(n: MQNgu) = "am/mq_${n.ma}_$id.m4a"
}

class DuLieu(chu: String, ten: String) {
    val ngu: List<MQNgu> = JSONArray(chu).let { a -> List(a.length()) { MQNgu(a.getJSONObject(it)) } }
    val con: List<MQDongVat> = JSONArray(ten).let { a -> List(a.length()) { MQDongVat(a.getJSONObject(it)) } }

    fun theo(ma: String?): MQNgu = ngu.firstOrNull { it.ma == ma } ?: ngu.first { it.ma == "en" }

    /** Lần đầu mở app: đoán theo tiếng của máy, không có thì tiếng Anh. */
    fun theoMay(uuTien: List<String>): MQNgu {
        for (day in uuTien) {
            val ma = day.lowercase().split('-', '_').first()
            val doi = mapOf("fil" to "tl", "in" to "id", "yue" to "zh")[ma] ?: ma
            ngu.firstOrNull { it.ma == doi }?.let { return it }
        }
        return theo("en")
    }

    fun dung(that: Boolean) = if (that) con.filter { it.that } else con

    companion object {
        /** 4 cờ hiện sẵn dưới màn chính. Tiếng vừa chọn mà chưa có trong hàng thì chen lên đầu; đã có thì giữ nguyên chỗ. */
        fun hangCo(cu: List<String>, chon: String): List<String> {
            if (chon in cu && cu.size == 4) return cu
            return (listOf(chon) + cu + listOf("en", "zh", "es", "ja", "vi")).distinct().take(4)
        }
    }
}

/** Túi bốc ngẫu nhiên: ra đủ hết các con rồi mới lặp, và không bao giờ ra 1 con hai lần liền. */
class MQTui(private val d: DuLieu) {
    private val conLai = ArrayList<MQDongVat>()
    private var vuaRa: MQDongVat? = null

    fun boc(that: Boolean): MQDongVat {
        if (that) conLai.removeAll { !it.that }
        if (conLai.isEmpty()) {
            conLai.addAll(d.dung(that).shuffled())
            if (conLai.size > 1 && conLai.last() === vuaRa) {
                val t = conLai[0]; conLai[0] = conLai[conLai.size - 1]; conLai[conLai.size - 1] = t
            }
        }
        return conLai.removeAt(conLai.size - 1).also { vuaRa = it }
    }
}

/** Một câu đố: 1 con cần tìm + 3 con khác, xáo thứ tự. */
class MQCauDo(d: DuLieu, val dap: MQDongVat, that: Boolean) {
    val chon: List<MQDongVat> = (d.dung(that).filter { it !== dap }.shuffled().take(3) + dap).shuffled()
}
