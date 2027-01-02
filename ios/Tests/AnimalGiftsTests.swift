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

    // MARK: Mở hộp quà — con chưa có ra trước

    @MainActor
    private func voiKho(_ ten: String = #function, _ lam: @MainActor (UserDefaults) throws -> Void) throws {
        let luu = try XCTUnwrap(UserDefaults(suiteName: ten))
        luu.removePersistentDomain(forName: ten)
        defer { luu.removePersistentDomain(forName: ten) }
        try lam(luu)
    }

    private var moiMa: Set<String> { Set(MQDongVat.tatCa.map(\.id)) }

    /// Lần nào cũng tạo lại MQKho từ cùng UserDefaults = tắt app mở lại sau mỗi con: bộ sưu tập vẫn đủ sau đúng 90 lần, mỗi vòng sau cũng ra
    /// đủ 90 con, không con nào ra hai lần liền kể cả lúc sang vòng.
    @MainActor
    func testMoHop_TatAppMoLaiVanTiepTuc() throws {
        try voiKho { luu in
            let n = MQDongVat.tatCa.count
            var truoc: MQDongVat?
            for vong in 1...4 {
                var daRa = Set<String>()
                for _ in 0..<n {
                    let con = try XCTUnwrap(MQKho(luu: luu).moHop(that: vong % 2 == 0))
                    XCTAssertNotEqual(con, truoc)
                    truoc = con
                    daRa.insert(con.id)
                }
                XCTAssertEqual(daRa.count, n, "Vòng \(vong) lặp khi chưa ra hết")
            }
        }
    }

    /// Bé dùng bản cũ: chỉ có "mq.daMo" → giữ nguyên, 30 lần đầu ra đúng 30 con còn thiếu.
    @MainActor
    func testMoHop_BoSuuTapBanCuGiuNguyen() throws {
        try voiKho { luu in
            let cu = MQDongVat.tatCa.prefix(60).map(\.id)
            luu.set(cu, forKey: "mq.daMo")
            XCTAssertEqual(MQKho(luu: luu).daMo, Set(cu))
            var daRa = Set<String>()
            for _ in 0..<30 { daRa.insert(try XCTUnwrap(MQKho(luu: luu).moHop(that: false)).id) }
            XCTAssertEqual(daRa, moiMa.subtracting(cu))
            XCTAssertEqual(MQKho(luu: luu).daMo, moiMa)
        }
    }

    /// Bản mới thêm con khi bé đang dở vòng 2: con mới ra trước, rồi mới tới phần còn lại của vòng.
    @MainActor
    func testMoHop_ConMoiRaTruocKhiDangVongHai() throws {
        try voiKho { luu in
            let ds = MQDongVat.tatCa.map(\.id)
            let moi = Set(ds.suffix(5)), daRaVongHai = Set(ds.prefix(40))
            luu.set(Array(moiMa.subtracting(moi)), forKey: "mq.daMo")
            luu.set(Array(daRaVongHai), forKey: "mq.vong")
            luu.set(ds[0], forKey: "mq.vuaRa")
            var daRa: [String] = []
            for _ in 0..<50 { daRa.append(try XCTUnwrap(MQKho(luu: luu).moHop(that: false)).id) }
            XCTAssertEqual(Set(daRa.prefix(5)), moi)
            XCTAssertEqual(Set(daRa), moiMa.subtracting(daRaVongHai))
        }
    }

    /// Con ẩn không ra, không làm kẹt vòng, không mất khỏi bộ sưu tập; hiện lại thì tính là chưa ra.
    @MainActor
    func testMoHop_ConAnKhongKetVong_HienLaiLaChuaRa() throws {
        try voiKho { luu in
            let kho = MQKho(luu: luu)
            let an = Array(MQDongVat.tatCa.prefix(3))
            for con in an { XCTAssertTrue(kho.doiAn(con)) }
            for _ in 1...2 {
                var daRa = Set<String>()
                for _ in 0..<87 { daRa.insert(try XCTUnwrap(kho.moHop(that: false)).id) }
                XCTAssertEqual(daRa, moiMa.subtracting(an.map(\.id)))
            }
            // Hiện lại 3 con chưa từng mở: ra ngay 3 lần kế tiếp.
            kho.hienHet()
            XCTAssertEqual(Set(try (0..<3).map { _ in try XCTUnwrap(kho.moHop(that: false)).id }), Set(an.map(\.id)))
            XCTAssertEqual(kho.daMo, moiMa)
            // Hết vòng: cả 90 con đã ra. Ẩn rồi hiện lại một con đã có → vẫn trong bộ sưu tập, và là con duy nhất chưa ra của vòng.
            let con = try XCTUnwrap(MQDongVat.tatCa.first { $0.id != luu.string(forKey: "mq.vuaRa") })
            XCTAssertTrue(kho.doiAn(con))
            XCTAssertEqual(kho.daMo, moiMa)
            XCTAssertTrue(kho.doiAn(con))
            XCTAssertEqual(MQKho(luu: luu).moHop(that: false), con)
        }
    }

    /// Ẩn rồi hiện lại đúng con vừa ra lúc cả vòng đã hết: vẫn không được ra hai lần liền.
    @MainActor
    func testMoHop_HienLaiConVuaRaKhongRaLienHaiLan() throws {
        for _ in 0..<30 {
            try voiKho { luu in
                let con = MQDongVat.tatCa[0]
                luu.set(Array(moiMa), forKey: "mq.daMo")
                luu.set(Array(moiMa), forKey: "mq.vong")
                luu.set(con.id, forKey: "mq.vuaRa")
                let mo = MQKho(luu: luu)
                XCTAssertTrue(mo.doiAn(con))
                XCTAssertTrue(mo.doiAn(con))
                XCTAssertNotEqual(mo.moHop(that: false), con)
            }
        }
    }

    /// Kiểu "Giống thật" chỉ bốc trong danh sách đưa vào; hết danh sách đó thì vòng lại, con chỉ có hình vẽ vẫn là "chưa ra".
    func testLuotMo_ChiBocTrongDanhSach() throws {
        let du = Array(MQDongVat.tatCa.prefix(10)), coThat = Array(du.prefix(6))
        var luot = MQLuotMo()
        for _ in 0..<40 { XCTAssertTrue(coThat.contains(try XCTUnwrap(luot.boc(tu: coThat)))) }
        XCTAssertEqual(luot.daMo, Set(coThat.map(\.id)))
        let bon = Set(try (0..<4).map { _ in try XCTUnwrap(luot.boc(tu: du)).id })
        XCTAssertEqual(bon, Set(du.suffix(4).map(\.id)))
        // Còn đúng một con thì đành ra lại con đó; không còn con nào thì thôi.
        XCTAssertEqual(luot.boc(tu: [du[0]]), du[0])
        XCTAssertEqual(luot.boc(tu: [du[0]]), du[0])
        XCTAssertNil(luot.boc(tu: []))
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
