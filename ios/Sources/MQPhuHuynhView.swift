import SwiftUI
import UIKit

/// Trang cho phụ huynh: app làm gì, quyền riêng tư, nguồn hình + giọng. Link ra ngoài duy nhất (chính sách trên web) nằm sau một
/// phép nhân — luật mục Trẻ em của App Store và chương trình Gia đình của Google Play.
struct MQPhuHuynhView: View {
    let ngu: MQNgu
    @Environment(\.dismiss) private var dismiss
    @State private var hoiTinh = false

    static let linkRiengTu = URL(string: "https://api.denncoffee.com/privacy/animal-gifts.html")!

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(ngu.phTieuDe).font(.system(size: 22 * MQ.k, weight: .heavy, design: .rounded)).foregroundStyle(MQ.do_)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 30 * MQ.k)).foregroundStyle(Color.gray)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(ngu.phDong)
            }
            .padding(16)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    muc("Animal Gifts", ngu.phGioiThieu)
                    muc(ngu.phRiengTu, ngu.phRiengTuND)
                    Button { hoiTinh = true } label: {
                        Text(ngu.phNutWeb)
                            .font(.system(size: 16 * MQ.k, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(MQ.do_))
                    }
                    .buttonStyle(.plain)
                    muc(ngu.phNguon, ngu.phNguonND)
                    Text(verbatim: Self.giayPhep).font(.system(size: 11 * MQ.k, design: .monospaced)).foregroundStyle(Color.gray)
                        .environment(\.layoutDirection, .leftToRight)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                .frame(maxWidth: 720, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Color.white.ignoresSafeArea())
        .overlay { if hoiTinh { MQHoiPhuHuynh(chu: ngu.phHoi, dong: { hoiTinh = false }) { hoiTinh = false; UIApplication.shared.open(Self.linkRiengTu) } } }
        .environment(\.layoutDirection, ngu.phaiSangTrai ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.light)
    }

    private func muc(_ ten: String, _ nd: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(ten).font(.system(size: 18 * MQ.k, weight: .bold, design: .rounded))
            Text(nd).font(.system(size: 16 * MQ.k)).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Color.black.opacity(0.85))
    }

    static let giayPhep: String = {
        guard let u = Bundle.main.url(forResource: "MQGiayPhepFluentEmoji", withExtension: "txt") else { return "" }
        return (try? String(contentsOf: u, encoding: .utf8)) ?? ""
    }()
}

/// Phép nhân hai chữ số cho người lớn; sai thì đổi phép khác.
struct MQPhepTinh: Equatable {
    let a: Int
    let b: Int

    init() {
        a = Int.random(in: 6...9)
        b = Int.random(in: 6...9)
    }

    func dung(_ nhap: String) -> Bool { Int(nhap) == a * b }
}

private struct MQHoiPhuHuynh: View {
    let chu: String
    let dong: () -> Void
    let qua: () -> Void
    @State private var phep = MQPhepTinh()
    @State private var nhap = ""

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea().onTapGesture(perform: dong)
            VStack(spacing: 12) {
                Text(chu).font(.system(size: 16, weight: .semibold, design: .rounded)).multilineTextAlignment(.center)
                Text("\(phep.a) × \(phep.b) = \(nhap.isEmpty ? "?" : nhap)").font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(MQ.do_)
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(64), spacing: 10), count: 3), spacing: 10) {
                    ForEach(Array("123456789").map(String.init), id: \.self) { so in phim(so) { them(so) } }
                    phim("✕") { dong() }
                    phim("0") { them("0") }
                    phim("⌫") { nhap = String(nhap.dropLast()) }
                }
            }
            .foregroundStyle(Color.black.opacity(0.85))
            .padding(20)
            .frame(width: 270)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white))
        }
    }

    private func phim(_ chu: String, _ lam: @escaping () -> Void) -> some View {
        Button(action: lam) {
            Text(chu).font(.system(size: 22, weight: .bold, design: .rounded))
                .frame(width: 64, height: 46)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.black.opacity(0.07)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func them(_ so: String) {
        nhap += so
        guard nhap.count >= 2 else { return }
        if phep.dung(nhap) { qua() } else {
            nhap = ""
            phep = MQPhepTinh()
        }
    }
}
