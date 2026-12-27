import XCTest
import UIKit
@testable import AnimalGifts

/// Con nào cũng đủ ảnh, tên và giọng đọc cả 25 tiếng; bốc hết túi mới lặp; câu đố luôn có đáp án.
final class AnimalGiftsTests: XCTestCase {
    func testConNaoCungDuAnhTenVaGiongDoc() {
        XCTAssertEqual(MQDongVat.tatCa.count, 60)
        XCTAssertEqual(MQNgu.tatCa.count, 25)
        XCTAssertEqual(Set(MQDongVat.tatCa.map(\.id)).count, 60)
        for con in MQDongVat.tatCa {
            XCTAssertNotNil(UIImage(named: con.anh(that: false)), "Thiếu hình vẽ \(con.id)")
            if con.that { XCTAssertNotNil(UIImage(named: "MQT_" + con.id), "Thiếu hình thật \(con.id)") }
            for ngu in MQNgu.tatCa {
                XCTAssertFalse(con.ten(ngu).isEmpty, "Thiếu tên \(ngu.ma) \(con.id)")
                XCTAssertNotNil(Bundle.main.url(forResource: con.tiengDoc(ngu), withExtension: "m4a"), "Thiếu giọng \(con.tiengDoc(ngu))")
            }
        }
        for ngu in MQNgu.tatCa {
            XCTAssertEqual(Set(MQDongVat.tatCa.map { $0.ten(ngu) }).count, 60, "Trùng tên tiếng \(ngu.ma)")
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
        XCTAssertTrue(MQPhuHuynhView.giayPhep.contains("MIT License"))
    }

    func testDuChuVaCo_HangCoLuonBonTieng() {
        for n in MQNgu.tatCa {
            XCTAssertNotNil(MQCo.anh(n.co), "Thiếu cờ \(n.co)")
            XCTAssertTrue(n.cauHoi("Voi").lowercased().contains("voi"), n.ma)
            for chu in [n.moQua, n.doBe, n.suuTap, n.cham, n.phRiengTuND, n.phHoi] { XCTAssertFalse(chu.isEmpty, n.ma) }
        }
        XCTAssertEqual(MQNgu.hangCo([], chon: "th"), ["th", "en", "zh", "es"])
        XCTAssertEqual(MQNgu.hangCo(["th", "en", "zh", "es"], chon: "zh"), ["th", "en", "zh", "es"])
        XCTAssertEqual(MQNgu.hangCo(["th", "en", "zh", "es"], chon: "ko"), ["ko", "th", "en", "zh"])
    }

    func testChamNapHoacVuotDocThiDongHop() {
        let khung = CGSize(width: 400, height: 600), rong: CGFloat = 300
        let day = (khung.height + 74 * MQ.k + rong * 1.52) / 2
        func cham(_ x: CGFloat, _ y: CGFloat, keo: CGSize = .zero) -> MQCham {
            .doc(tu: CGPoint(x: x, y: y), den: CGPoint(x: x + keo.width, y: y + keo.height), khung: khung, rong: rong)
        }
        XCTAssertEqual(cham(200, day - 60), .hop)                                   // thân hộp
        XCTAssertEqual(cham(200 + rong * 0.27, day - rong * 1.32), .hop)            // giữa cái nắp đang bay
        XCTAssertEqual(cham(200, day - rong * 0.8), .conVat)                        // giữa con vật
        XCTAssertEqual(cham(200 - rong * 0.3, day - rong * 1.32), .conVat)          // bên kia nắp
        XCTAssertEqual(cham(200, day - rong * 0.8, keo: CGSize(width: 6, height: 12)), .conVat)   // tay bé rê nhẹ vẫn là chạm
        XCTAssertEqual(cham(200, day - rong * 0.8, keo: CGSize(width: 10, height: -90)), .vuotDoc)
        XCTAssertEqual(cham(200, day - rong * 0.8, keo: CGSize(width: 10, height: 90)), .vuotDoc)
        XCTAssertEqual(cham(200, day - rong * 0.8, keo: CGSize(width: 90, height: 10)), .boQua)
    }
}
