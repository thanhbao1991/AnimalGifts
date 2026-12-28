import SwiftUI
import UIKit

/// Phụ huynh chọn con nào được hiện (chủ quán 28/12/2026): chạm để ẩn/hiện, lưu ngay. Vào từ trang phụ huynh, sau phép nhân.
struct MQChonConView: View {
    let ngu: MQNgu
    let that: Bool
    @EnvironmentObject private var kho: MQKho
    @Environment(\.dismiss) private var dismiss
    /// Vừa thử ẩn quá mức → tô đậm lời nhắc còn ít nhất 4 con.
    @State private var hetMuc = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(ngu.phChonCon).font(.system(size: 22 * MQ.k, weight: .heavy, design: .rounded)).foregroundStyle(MQ.do_)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 4)
                Text("\(kho.hien.count) / \(MQDongVat.tatCa.count)")
                    .font(.system(size: 18 * MQ.k, weight: .bold, design: .rounded)).foregroundStyle(Color.gray)
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 30 * MQ.k)).foregroundStyle(Color.gray)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(ngu.phDong)
            }
            .padding(16)
            HStack(spacing: 12) {
                Text(ngu.phChonConND)
                    .font(.system(size: 15 * MQ.k, weight: hetMuc ? .bold : .regular))
                    .foregroundStyle(hetMuc ? MQ.do_ : Color.black.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    kho.hienHet()
                    hetMuc = false
                } label: {
                    Text(ngu.phHienHet)
                        .font(.system(size: 15 * MQ.k, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(kho.an.isEmpty ? Color.gray.opacity(0.4) : MQ.do_))
                        .fixedSize()
                }
                .buttonStyle(.plain)
                .disabled(kho.an.isEmpty)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 88 * MQ.k), spacing: 12)], spacing: 12) {
                    ForEach(MQDongVat.tatCa) { con in o(con) }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
        }
        .background(Color.white.ignoresSafeArea())
        .environment(\.layoutDirection, ngu.phaiSangTrai ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.light)
    }

    private func o(_ con: MQDongVat) -> some View {
        let an = kho.an.contains(con.id)
        return Button {
            hetMuc = !kho.doiAn(con)
            if hetMuc { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
        } label: {
            VStack(spacing: 4) {
                MQHinh(con: con, that: that, co: 72 * MQ.k)
                    .grayscale(an ? 1 : 0)
                    .opacity(an ? 0.3 : 1)
                Text(con.ten(ngu))
                    .font(.system(size: 14 * MQ.k, weight: .bold, design: .rounded))
                    .foregroundStyle(an ? Color.gray : Color.black.opacity(0.8))
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.black.opacity(an ? 0.03 : 0.06)))
            .overlay(alignment: .topTrailing) {
                Image(systemName: an ? "eye.slash.fill" : "checkmark.circle.fill")
                    .font(.system(size: 18 * MQ.k, weight: .bold))
                    .foregroundStyle(an ? Color.gray : Color(red: 0.27, green: 0.75, blue: 0.43))
                    .padding(6)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(con.ten(ngu))
        .accessibilityAddTraits(an ? [] : .isSelected)
    }
}
