import Foundation

// Animal Gifts ("Bé mở quà") — app miễn phí cho các bé trên toàn thế giới, tên app chỉ dùng tiếng Anh (tách từ mini app trong AppQuanLyIOS, 27/12/2026). Mở hộp quà gặp con vật, nghe tên bằng
// 25 thứ tiếng. KHÔNG gọi mạng, không thu thập gì, không quảng cáo. Mọi tên bắt đầu bằng MQ.
// Nguồn: hình vẽ Fluent Emoji (MIT, MQGiayPhepFluentEmoji.txt phải đi kèm); hình "giống thật" vẽ bằng Gemini (không phải ảnh chụp — ghi rõ ở trang phụ huynh); giọng vi, ja,
// id của Vivibe (điều khoản 3.6 cho đóng gói vào app), 22 tiếng còn lại của Gemini TTS (tools/giong); nhạc tự tổng hợp. Thêm con/tiếng: D:\Code\scripts\be-mo-qua (README).

/// Một thứ tiếng: giọng đọc + chữ trên màn hình. Danh sách ở ios/Chu/MQChu.json (tools/tao_chu.py sinh cùng lúc với bản Android ở chung/).
struct MQNgu: Decodable, Equatable, Identifiable {
    let ma, ten, co: String
    let moQua, doBe, suuTap, cham, hinhVe, hinhThat, nhac, phuHuynh, chonTieng, dongHop: String
    private let hoi: String
    private let hoiThuong: Bool
    let phTieuDe, phDong, phGioiThieu, phRiengTu, phRiengTuND, phNutWeb, phNguon, phNguonND, phHoi: String
    let phConVat, phConVatND, phChonCon, phChonConND, phHienHet: String

    var id: String { ma }
    var phaiSangTrai: Bool { ma == "ar" }

    static func == (a: MQNgu, b: MQNgu) -> Bool { a.ma == b.ma }

    static let tatCa: [MQNgu] = {
        guard let url = Bundle.main.url(forResource: "MQChu", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([MQNgu].self, from: data)) ?? []
    }()

    static func theo(_ ma: String) -> MQNgu { tatCa.first { $0.ma == ma } ?? tatCa.first { $0.ma == "en" } ?? tatCa[0] }

    /// Lần đầu mở app: đoán theo tiếng của máy, không có thì tiếng Anh.
    static func theoMay(_ uuTien: [String] = Locale.preferredLanguages) -> MQNgu {
        for day in uuTien {
            var ma = day.lowercased().split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init) ?? ""
            ma = ["fil": "tl", "in": "id", "yue": "zh"][ma] ?? ma
            if let n = tatCa.first(where: { $0.ma == ma }) { return n }
        }
        return theo("en")
    }

    /// 4 cờ hiện sẵn dưới màn chính. Tiếng vừa chọn mà chưa có trong hàng thì chen lên đầu; đã có thì giữ nguyên chỗ.
    static func hangCo(_ cu: [String], chon: String) -> [String] {
        if cu.contains(chon), cu.count == 4 { return cu }
        let them = [chon] + cu.filter { $0 != chon } + ["en", "zh", "es", "ja", "vi"].filter { $0 != chon && !cu.contains($0) }
        return Array(them.prefix(4))
    }

    /// Câu đố hiện trên màn (chỉ đọc thành tiếng tên con vật).
    func cauHoi(_ ten: String) -> String { hoi.replacingOccurrences(of: "{}", with: hoiThuong ? ten.lowercased() : ten) }
}

struct MQDongVat: Decodable, Equatable, Identifiable {
    /// Mã, cũng là tên ảnh ("MQ_" hình vẽ, "MQT_" hình thật) và tên file tiếng ("mq_<tiếng>_<mã>.m4a").
    let id: String
    private let tenTheoTieng: [String: String]
    /// Có hình "giống thật" không (hiện con nào cũng có).
    let that: Bool

    private enum CodingKeys: String, CodingKey {
        case id, that
        case tenTheoTieng = "ten"
    }

    func ten(_ ngu: MQNgu) -> String { tenTheoTieng[ngu.ma] ?? "" }

    func anh(that dungThat: Bool) -> String { (dungThat && that ? "MQT_" : "MQ_") + id }

    func tiengDoc(_ ngu: MQNgu) -> String { "mq_\(ngu.ma)_\(id)" }

    static func == (a: MQDongVat, b: MQDongVat) -> Bool { a.id == b.id }

    static let tatCa: [MQDongVat] = {
        guard let url = Bundle.main.url(forResource: "MQTen", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let ds = try? JSONDecoder().decode([MQDongVat].self, from: data) else { return [] }
        return ds
    }()

    /// Các con dùng được với kiểu hình đang chọn, bỏ những con phụ huynh đã ẩn (`MQKho.an`).
    static func dung(that: Bool, an: Set<String> = []) -> [MQDongVat] {
        tatCa.filter { (!that || $0.that) && !an.contains($0.id) }
    }
}

/// Túi bốc ngẫu nhiên: ra đủ hết các con rồi mới lặp, và không bao giờ ra 1 con hai lần liền.
struct MQTui {
    private var conLai: [MQDongVat] = []
    private var vuaRa: MQDongVat?

    mutating func boc(that: Bool, an: Set<String> = []) -> MQDongVat? {
        conLai.removeAll { (that && !$0.that) || an.contains($0.id) }
        if conLai.isEmpty {
            conLai = MQDongVat.dung(that: that, an: an).shuffled()
            if conLai.count > 1, conLai.last == vuaRa { conLai.swapAt(0, conLai.count - 1) }
        }
        guard let con = conLai.popLast() else { return nil }
        vuaRa = con
        return con
    }
}

/// Một câu đố: 1 con cần tìm + 3 con khác, xáo thứ tự.
struct MQCauDo: Equatable {
    let dap: MQDongVat
    let chon: [MQDongVat]

    init(dap: MQDongVat, that: Bool, an: Set<String> = []) {
        self.dap = dap
        let khac = MQDongVat.dung(that: that, an: an).filter { $0 != dap }.shuffled().prefix(3)
        chon = (Array(khac) + [dap]).shuffled()
    }
}
