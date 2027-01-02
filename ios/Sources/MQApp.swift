import SwiftUI
import UIKit

@main
struct MQApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            MQManChinh(moSan: MQChup.con)
            #else
            MQManChinh()
            #endif
        }
    }
}

#if DEBUG
/// Chụp ảnh store trên máy ảo (tools/chup.sh): -chupCon <mã>; còn lại truyền thẳng khoá lưu: -mq.tab
/// moQua|doBe|suuTap, -mq.ngu, -mq.hinhThat, -mq.daChonNgu.
enum MQChup {
    static var con: MQDongVat? {
        let ma = UserDefaults.standard.string(forKey: "chupCon")
        return MQDongVat.tatCa.first { $0.id == ma }
    }
}
#endif

enum MQTab: String, CaseIterable {
    case moQua, doBe, suuTap

    func chu(_ n: MQNgu) -> String {
        switch self {
        case .moQua: return n.moQua
        case .doBe: return n.doBe
        case .suuTap: return n.suuTap
        }
    }

    var icon: String {
        switch self {
        case .moQua: return "gift.fill"
        case .doBe: return "questionmark.circle.fill"
        case .suuTap: return "square.grid.3x3.fill"
        }
    }
}

/// Các con bé đã mở được + các con phụ huynh đã ẩn — lưu trên máy.
@MainActor
final class MQKho: ObservableObject {
    private static let khoa = "mq.daMo"
    private static let khoaVong = "mq.vong"
    private static let khoaVuaRa = "mq.vuaRa"
    private static let khoaAn = "mq.an"
    /// Câu đố cần 4 hình khác nhau → luôn phải còn ít nhất chừng này con.
    static let itNhat = 4

    private let luu: UserDefaults
    @Published private var luot: MQLuotMo
    var daMo: Set<String> { luot.daMo }
    /// Phụ huynh ẩn (chủ quán 28/12/2026): không ra trong hộp quà, câu đố, bộ sưu tập. Lưu con ẨN chứ không lưu con hiện → bản sau thêm
    /// con mới thì con mới tự hiện.
    @Published private(set) var an: Set<String>

    init(luu: UserDefaults = .standard) {
        self.luu = luu
        luot = MQLuotMo(daMo: Set(luu.stringArray(forKey: Self.khoa) ?? []),
                        vong: Set(luu.stringArray(forKey: Self.khoaVong) ?? []),
                        vuaRa: luu.string(forKey: Self.khoaVuaRa))
        let cu = Set(luu.stringArray(forKey: Self.khoaAn) ?? [])
        an = MQDongVat.dung(that: true, an: cu).count >= Self.itNhat ? cu : []
    }

    var hien: [MQDongVat] { MQDongVat.dung(that: false, an: an) }

    /// Mở một hộp quà: chọn con vật, ghi vào bộ sưu tập và lưu lượt ngay.
    func moHop(that: Bool) -> MQDongVat? {
        guard let con = luot.boc(tu: MQDongVat.dung(that: that, an: an)) else { return nil }
        luuLuot()
        return con
    }

    private func luuLuot() {
        luu.set(luot.daMo.sorted(), forKey: Self.khoa)
        luu.set(luot.vong.sorted(), forKey: Self.khoaVong)
        luu.set(luot.vuaRa, forKey: Self.khoaVuaRa)
    }

    /// Ẩn ↔ hiện một con. Trả false khi không ẩn được nữa vì chỉ còn `itNhat` con.
    func doiAn(_ con: MQDongVat) -> Bool {
        var moi = an
        if moi.remove(con.id) == nil {
            moi.insert(con.id)
            guard MQDongVat.dung(that: true, an: moi).count >= Self.itNhat else { return false }
        }
        datAn(moi)
        return true
    }

    func hienHet() { datAn([]) }

    private func datAn(_ moi: Set<String>) {
        an = moi
        luu.set(moi.sorted(), forKey: Self.khoaAn)
        // Con bị ẩn rời khỏi vòng → lúc hiện lại được tính là chưa ra. Bộ sưu tập vẫn giữ con đó.
        luot.vong.subtract(moi)
        luuLuot()
    }
}

/// Màn chính: mở hộp quà gặp con vật và nghe tên (25 thứ tiếng), đố tìm con vật, xem lại bộ sưu tập.
struct MQManChinh: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var am = MQAm()
    @StateObject private var kho = MQKho()
    @AppStorage("mq.ngu") private var nguLuu = MQNgu.theoMay().ma
    @AppStorage("mq.hangCo") private var hangCoLuu = ""
    @AppStorage("mq.daChonNgu") private var daChonNgu = false
    @AppStorage("mq.hinhThat") private var hinhThat = false
    @AppStorage("mq.nhac") private var nhac = true
    @AppStorage("mq.tab") private var tab = MQTab.moQua
    @State private var phuHuynh = false
    @State private var chonNgu = false
    @State private var anTruoc: Set<String> = []
    @State private var luotMan = 0
    private let moSan: MQDongVat?

    /// `moSan` chỉ dùng khi chụp ảnh giới thiệu: hộp đã mở sẵn một con.
    init(moSan: MQDongVat? = nil) { self.moSan = moSan }

    private var ngu: MQNgu { .theo(nguLuu) }
    private var hang: [MQNgu] {
        MQNgu.hangCo(hangCoLuu.split(separator: ",").map(String.init), chon: nguLuu).map(MQNgu.theo)
    }

    private func chon(_ n: MQNgu) {
        hangCoLuu = MQNgu.hangCo(hang.map(\.ma), chon: n.ma).joined(separator: ",")
        nguLuu = n.ma
    }

    var body: some View {
        VStack(spacing: 0) {
            thanhTren.zIndex(1)   // tia sáng của màn mở quà toả ra ngoài khung, nằm dưới các nút
            Group {
                switch tab {
                case .moQua: MQMoQuaView(ngu: ngu, that: hinhThat, moSan: moSan)
                case .doBe: MQDoBeView(ngu: ngu, that: hinhThat)
                case .suuTap: MQSuuTapView(ngu: ngu, that: hinhThat)
                }
            }
            .id(luotMan)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            hangCo
            thanhTab
        }
        .background(MQ.nen.ignoresSafeArea())
        .overlay {
            if !daChonNgu || chonNgu {
                MQChonNguView(dangChon: ngu, dong: daChonNgu ? { withAnimation { chonNgu = false } } : nil) { n in
                    // Lần đầu: bỏ hàng cờ đoán theo máy, dựng lại quanh tiếng vừa chọn.
                    if !daChonNgu { hangCoLuu = "" }
                    chon(n)
                    withAnimation(.easeInOut(duration: 0.3)) { daChonNgu = true; chonNgu = false }
                }
                .transition(.opacity)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .environmentObject(am)
        .environmentObject(kho)
        .preferredColorScheme(.light)
        .statusBar(hidden: true)
        .modifier(MQChongQuet())
        .onAppear { am.batDau(nhac: nhac) }
        .onChange(of: scenePhase) { pha in
            if pha == .active, !phuHuynh { am.batDau(nhac: nhac) } else { am.tamDung() }
        }
        .onChange(of: phuHuynh) { mo in
            if mo {
                anTruoc = kho.an
                am.tamDung()
            } else {
                am.batDau(nhac: nhac)
                // Vừa ẩn/hiện con vật: dựng lại màn đang chơi, để con vừa ẩn không còn nằm trong hộp đang mở hay câu đố đang hỏi.
                if kho.an != anTruoc { luotMan += 1 }
            }
        }
        .fullScreenCover(isPresented: $phuHuynh) { MQPhuHuynhView(ngu: ngu, that: hinhThat).environmentObject(kho) }
    }

    private var thanhTren: some View {
        HStack(spacing: 8) {
            nutTren(hinhThat ? "camera.fill" : "paintpalette.fill", hinhThat ? ngu.hinhThat : ngu.hinhVe) { hinhThat.toggle() }
            nutTren(nhac ? "music.note" : "speaker.slash.fill", ngu.nhac) {
                nhac.toggle()
                am.datNhac(nhac)
            }
            Spacer(minLength: 4)
            MQNutPhuHuynh(nhacChu: ngu.phuHuynh) { phuHuynh = true }
        }
        .padding(.horizontal, 14 * MQ.k)
        .padding(.top, 6 * MQ.k)
    }

    private func nutTren(_ icon: String, _ chu: String, _ lam: @escaping () -> Void) -> some View {
        Button(action: lam) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 14 * MQ.k, weight: .bold))
                Text(chu).font(.system(size: 14 * MQ.k, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(MQ.do_)
            .padding(.horizontal, 12 * MQ.k)
            .frame(height: 36 * MQ.k)
            .background(Capsule().fill(Color.white.opacity(0.85)))
        }
        .buttonStyle(.plain)
    }

    /// Chọn tiếng: đang mở quà mà chạm cờ khác thì nghe luôn tên con đó bằng tiếng ấy. Quả địa cầu mở đủ 25 tiếng.
    private var hangCo: some View {
        HStack(spacing: 10 * MQ.k) {
            ForEach(hang) { n in
                Button { chon(n) } label: {
                    MQCo(ngu: n, rong: 38 * MQ.k)
                        .frame(width: 52 * MQ.k, height: 44 * MQ.k)
                        .background(RoundedRectangle(cornerRadius: 14 * MQ.k, style: .continuous).fill(Color.white.opacity(n == ngu ? 1 : 0.35)))
                        .overlay(RoundedRectangle(cornerRadius: 14 * MQ.k, style: .continuous).stroke(n == ngu ? MQ.cam : Color.clear, lineWidth: 3))
                        .scaleEffect(n == ngu ? 1.08 : 1)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(n.ten)
                .accessibilityAddTraits(n == ngu ? .isSelected : [])
            }
            Button { withAnimation { chonNgu = true } } label: {
                Image(systemName: "globe")
                    .font(.system(size: 24 * MQ.k, weight: .semibold))
                    .foregroundStyle(MQ.do_)
                    .frame(width: 52 * MQ.k, height: 44 * MQ.k)
                    .background(RoundedRectangle(cornerRadius: 14 * MQ.k, style: .continuous).fill(Color.white.opacity(0.85)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(ngu.chonTieng)
        }
        .animation(.easeOut(duration: 0.2), value: nguLuu)
        .padding(.vertical, 8)
    }

    private var thanhTab: some View {
        HStack(spacing: 0) {
            ForEach(MQTab.allCases, id: \.self) { t in
                Button {
                    tab = t
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: t.icon).font(.system(size: 22 * MQ.k, weight: .bold))
                        Text(t.chu(ngu)).font(.system(size: 13 * MQ.k, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(tab == t ? MQ.do_ : Color.gray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == t ? .isSelected : [])
            }
        }
        .background(Color.white.opacity(0.92).ignoresSafeArea(edges: .bottom))
    }
}

/// Lá cờ bo góc (ảnh trong app, không dùng emoji để máy cũ cũng hiện đủ).
struct MQCo: View {
    let ngu: MQNgu
    let rong: CGFloat

    var body: some View {
        Group {
            if let a = Self.anh(ngu.co) { Image(uiImage: a).resizable() } else { Color.gray }
        }
        .frame(width: rong, height: rong * 2 / 3)
        .clipShape(RoundedRectangle(cornerRadius: rong * 0.12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: rong * 0.12, style: .continuous).stroke(Color.black.opacity(0.12), lineWidth: 0.7))
    }

    static func anh(_ ma: String) -> UIImage? {
        Bundle.main.url(forResource: "co_" + ma, withExtension: "png").flatMap { UIImage(contentsOfFile: $0.path) }
    }
}

/// Mời chọn ngôn ngữ (chủ quán 27/12/2026): hiện ở lần đầu mở app, sau đó mở lại bằng nút quả địa cầu.
struct MQChonNguView: View {
    /// Tiếng của máy, hoặc tiếng đang dùng — đứng đầu, có viền sẵn.
    let dangChon: MQNgu
    /// Có nút đóng khi mở từ màn chính; lần đầu thì phải chọn một tiếng.
    let dong: (() -> Void)?
    let chon: (MQNgu) -> Void

    var body: some View {
        let ds = [dangChon] + MQNgu.tatCa.filter { $0 != dangChon }
        VStack(spacing: 10) {
            HStack {
                Color.clear.frame(width: 44, height: 44)
                Spacer(minLength: 0)
                Image("MQQuaDong").resizable().scaledToFit().frame(height: 92 * MQ.k)
                Spacer(minLength: 0)
                if let dong {
                    Button(action: dong) {
                        Image(systemName: "xmark.circle.fill").font(.system(size: 32)).foregroundStyle(Color.white, Color.black.opacity(0.25))
                    }
                    .buttonStyle(.plain)
                    .frame(width: 44, height: 44)
                    .accessibilityLabel(dangChon.phDong)
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            Text(dangChon.chonTieng)
                .font(.system(size: 24 * MQ.k, weight: .heavy, design: .rounded))
                .foregroundStyle(MQ.do_)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 16)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: MQ.k > 1 ? 270 : 138), spacing: 12)], spacing: 12) {
                    ForEach(ds) { n in nut(n) }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .padding(.bottom, 20)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
        }
        .background(MQ.nen.ignoresSafeArea())
    }

    private func nut(_ n: MQNgu) -> some View {
        Button { chon(n) } label: {
            HStack(spacing: 10 * MQ.k) {
                MQCo(ngu: n, rong: 42 * MQ.k)
                Text(n.ten).font(.system(size: 17 * MQ.k, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.black.opacity(0.8))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12 * MQ.k)
            .frame(height: 58 * MQ.k)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.92)))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(n == dangChon ? MQ.cam : Color.clear, lineWidth: 4))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(n == dangChon ? .isSelected : [])
    }
}

/// Bé hay quẹt lung tung: mép màn hình phải vuốt 2 lần mới ra ngoài (máy từ iOS 16; máy cũ hơn không có thì thôi).
private struct MQChongQuet: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.persistentSystemOverlays(.hidden).defersSystemGestures(on: .all)
        } else {
            content
        }
    }
}

/// Nút trang phụ huynh: phải GIỮ 1 giây — bé bấm nhầm không lọt vào. Chạm nhẹ thì hiện lời nhắc.
private struct MQNutPhuHuynh: View {
    let nhacChu: String
    let mo: () -> Void
    @State private var dangGiu = false
    @State private var hienNhac = false

    var body: some View {
        HStack(spacing: 6) {
            if hienNhac {
                Text(nhacChu)
                    .font(.system(size: 13 * MQ.k, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.black.opacity(0.6))
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.trailing)
                    .transition(.opacity)
            }
            ZStack {
                Circle().fill(Color.black.opacity(0.2))
                Circle()
                    .trim(from: 0, to: dangGiu ? 1 : 0)
                    .stroke(MQ.do_, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: "info")
                    .font(.system(size: 15 * MQ.k, weight: .bold))
                    .foregroundStyle(Color.white)
            }
            .frame(width: 34 * MQ.k, height: 34 * MQ.k)
            .padding(6)
            .contentShape(Rectangle())
            .onLongPressGesture(minimumDuration: 1, maximumDistance: 40, perform: mo) { nhan in
                withAnimation(nhan ? .linear(duration: 1) : .easeOut(duration: 0.2)) { dangGiu = nhan }
                if nhan { nhac() }
            }
            .accessibilityElement()
            .accessibilityLabel(nhacChu)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { mo() }
        }
    }

    private func nhac() {
        withAnimation { hienNhac = true }
        Task {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            withAnimation { hienNhac = false }
        }
    }
}
