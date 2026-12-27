package com.denncoffee.animalgifts

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertTrue
import org.junit.Test

class DuLieuTest {
    private val chung = File("../../chung")
    private val d = DuLieu(File(chung, "MQChu.json").readText(), File(chung, "MQTen.json").readText())

    @Test fun duHinhTenGiongCoMoiTieng() {
        assertEquals(60, d.con.size)
        assertEquals(25, d.ngu.size)
        for (c in d.con) {
            for (that in listOf(false, true)) assertTrue(c.anh(that), File("src/main/assets", c.anh(that)).exists())
            for (n in d.ngu) {
                assertTrue("${n.ma} ${c.id}", c.ten(n).isNotBlank())
                assertTrue(c.tieng(n), File(chung, c.tieng(n)).length() > 1000)
            }
        }
        for (n in d.ngu) {
            assertTrue(n.co, File(chung, "co/co_${n.co}.png").exists())
            assertEquals("Trùng tên tiếng ${n.ma}", 60, d.con.map { it.ten(n).lowercase() }.toSet().size)
        }
    }

    @Test fun tuiRaDuRoiMoiLap() {
        val t = MQTui(d)
        val dau = List(60) { t.boc(false) }
        assertEquals(60, dau.toSet().size)
        assertNotSame(dau.last(), t.boc(false))
    }

    @Test fun cauDoCoDapAnVaBonHinhKhacNhau() {
        for (c in d.con) MQCauDo(d, c, false).let { q ->
            assertEquals(4, q.chon.toSet().size)
            assertTrue(c in q.chon)
        }
    }

    @Test fun tiengTheoMayVaHangCo() {
        assertEquals("vi", d.theoMay(listOf("vi-VN")).ma)
        assertEquals("zh", d.theoMay(listOf("zh-Hant-TW")).ma)
        assertEquals("tl", d.theoMay(listOf("fil-PH")).ma)
        assertEquals("id", d.theoMay(listOf("in-ID")).ma)
        assertEquals("en", d.theoMay(listOf("sw-KE")).ma)
        assertEquals(listOf("th", "en", "zh", "es"), DuLieu.hangCo(emptyList(), "th"))
        assertEquals(listOf("th", "en", "zh", "es"), DuLieu.hangCo(listOf("th", "en", "zh", "es"), "zh"))
        assertEquals(listOf("ko", "th", "en", "zh"), DuLieu.hangCo(listOf("th", "en", "zh", "es"), "ko"))
    }
}
