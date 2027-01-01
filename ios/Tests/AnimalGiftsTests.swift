import XCTest
import UIKit
@testable import AnimalGifts

/// Con nào cũng đủ ảnh, tên và giọng đọc cả 25 tiếng; bốc hết túi mới lặp; câu đố luôn có đáp án.
final class AnimalGiftsTests: XCTestCase {
    func testConNaoCungDuAnhTenVaGiongDoc() {
        XCTAssertEqual(MQDongVat.tatCa.count, 90)
        XCTAssertEqual(MQNgu.tatCa.count, 25)
        XCTAssertEqual(Set(MQDongVat.tatCa.map(\.id)).count, 90)
        for con in MQDongVat.tatCa {
            XCTAssertNotNil(UIImage(named: con.anh(that: false)), "Thiếu hình vẽ \(con.id)")
            if con.that { XCTAssertNotNil(UIImage(named: "MQT_" + con.id), "Thiếu hình thật \(con.id)") }
            for ngu in MQNgu.tatCa {
                XCTAssertFalse(con.ten(ngu).isEmpty, "Thiếu tên \(ngu.ma) \(con.id)")
                XCTAssertNotNil(Bundle.main.url(forResource: con.tiengDoc(ngu), withExtension: "m4a"), "Thiếu giọng \(con.tiengDoc(ngu))")
            }
        }
        for ngu in MQNgu.tatCa {
            XCTAssertEqual(Set(MQDongVat.tatCa.map { $0.ten(ngu) }).count, 90, "Trùng tên tiếng \(ngu.ma)")
        }
        for ten in ["MQQuaDong", "MQThan", "MQThanTruoc", "MQNap"] { XCTAssertNotNil(UIImage(named: ten), ten) }
        for ten in ["mq_nhac", "mq_mo", "mq_dung", "mq_sai"] {
            XCTAssertNotNil(Bundle.main.url(forResource: ten, withExtension: "m4a"), ten)
        }
    }

    func testBocHetTuiMoiLap_KhongRaHaiLanLien() throws {
        for that in [false, true] {
            var tui = MQTui()
            let n = MQDongVat.dung(that: that).count
            var truoc: MQDongVat?
            for _ in 0..<20 {
                var daRa = Set<String>()
                for _ in 0..<n {
                    let con = try XCTUnwrap(tui.boc(that: that))
                    XCTAssertNotEqual(con, truoc)
                    if that { XCTAssertTrue(con.that) }
                    truoc = con
                    daRa.insert(con.id)
                }
                XCTAssertEqual(daRa.count, n)
            }
        }
    }

    func testCauDo_BonConKhacNhauCoDapAn() {
        for dap in MQDongVat.tatCa where dap.that {
            let cau = MQCauDo(dap: dap, that: true)
            XCTAssertEqual(Set(cau.chon.map(\.id)).count, 4)
            XCTAssertTrue(cau.chon.contains(dap))
            XCTAssertTrue(cau.chon.allSatisfy(\.that))
        }
    }

    func testConPhuHuynhAnThiKhongRaODauCa() throws {
        let an: Set<String> = ["nhen", "bo_cap", "khung_long_bao_chua"]
        XCTAssertEqual(MQDongVat.dung(that: false, an: an).count, 87)
        var tui = MQTui()
        // Túi đã xếp sẵn từ trước khi ẩn: con vừa ẩn vẫn phải bị bỏ ra.
        _ = tui.boc(that: false)
        for _ in 0..<300 {
            let con = try XCTUnwrap(tui.boc(that: false, an: an))
            XCTAssertFalse(an.contains(con.id))
            XCTAssertTrue(MQCauDo(dap: con, that: true, an: an).chon.allSatisfy { !an.contains($0.id) })
        }
    }

    @MainActor
    func testAnConVat_LuuLaiVaLuonConDuBonCon() throws {
        let ten = "thu-an-con-vat"
        let luu = try XCTUnwrap(UserDefaults(suiteName: ten))
        luu.removePersistentDomain(forName: ten)
        defer { luu.removePersistentDomain(forName: ten) }
        let kho = MQKho(luu: luu)
        for con in MQDongVat.tatCa.prefix(86) { XCTAssertTrue(kho.doiAn(con)) }
        XCTAssertEqual(kho.hien.count, 4)
        XCTAssertFalse(kho.doiAn(MQDongVat.tatCa[88]), "Còn 4 con mà vẫn cho ẩn")
        XCTAssertEqual(MQCauDo(dap: kho.hien[0], that: true, an: kho.an).chon.count, 4)
        XCTAssertEqual(MQKho(luu: luu).an, kho.an, "Mở lại app thì mất danh sách ẩn")
        XCTAssertTrue(kho.doiAn(MQDongVat.tatCa[0]))
        XCTAssertEqual(kho.hien.count, 5)
        kho.hienHet()
        XCTAssertEqual(MQKho(luu: luu).hien.count, 90)
        // Danh sách hỏng (ẩn gần hết) thì coi như chưa ẩn con nào.
        luu.set(MQDongVat.tatCa.prefix(88).map(\.id), forKey: "mq.an")
        XCTAssertEqual(MQKho(luu: luu).hien.count, 90)
    }

    func testLanDauMoTheoTiengCuaMay() {
        XCTAssertEqual(MQNgu.theoMay(["vi-VN"]).ma, "vi")
        XCTAssertEqual(MQNgu.theoMay(["ja-JP", "en-US"]).ma, "ja")
        XCTAssertEqual(MQNgu.theoMay(["id-ID"]).ma, "id")
        XCTAssertEqual(MQNgu.theoMay(["fil-PH"]).ma, "tl")
        XCTAssertEqual(MQNgu.theoMay(["sw-KE", "vi"]).ma, "vi")
        XCTAssertEqual(MQNgu.theoMay(["sw-KE"]).ma, "en")
    }

    func testPhepTinhChanBe_VaDuLoiPhuHuynh() {
        for _ in 0..<50 {
            let p = MQPhepTinh()
            XCTAssertTrue(p.dung(String(p.a * p.b)))
            XCTAssertFalse(p.dung(String(p.a * p.b + 1)))
            XCTAssertEqual(String(p.a * p.b).count, 2)
        }
    }

    /// Bản iOS không còn hình Fluent Emoji: không kèm giấy phép, câu nguồn nói mọi hình do AI vẽ.
    func testNguonHinh_KhongConFluent() {
        XCTAssertNil(Bundle.main.url(forResource: "MQGiayPhepFluentEmoji", withExtension: "txt"))
        XCTAssertEqual(MQNgu.tatCa.count, 25)
        for n in MQNgu.tatCa {
            XCTAssertFalse(n.phNguonND.contains("Fluent") || n.phNguonND.contains("MIT"), n.ma)
            XCTAssertEqual(n.phNguonND.components(separatedBy: "Google Gemini").count, 3, n.ma)
        }
    }

    func testDuChuVaCo_HangCoLuonBonTieng() {
        for n in MQNgu.tatCa {
            XCTAssertNotNil(MQCo.anh(n.co), "Thiếu cờ \(n.co)")
            XCTAssertTrue(n.cauHoi("Voi").lowercased().contains("voi"), n.ma)
            for chu in [n.moQua, n.doBe, n.suuTap, n.cham, n.phRiengTuND, n.phHoi, n.phConVat, n.phConVatND, n.phChonCon, n.phChonConND, n.phHienHet] { XCTAssertFalse(chu.isEmpty, n.ma) }
        }
        XCTAssertEqual(MQNgu.hangCo([], chon: "th"), ["th", "en", "zh", "es"])
        XCTAssertEqual(MQNgu.hangCo(["th", "en", "zh", "es"], chon: "zh"), ["th", "en", "zh", "es"])
        XCTAssertEqual(MQNgu.hangCo(["th", "en", "zh", "es"], chon: "ko"), ["ko", "th", "en", "zh"])
    }
}
