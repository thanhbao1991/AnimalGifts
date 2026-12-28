import SwiftUI
import UIKit

/// Tab Đố bé: đọc tên một con, bé chạm đúng hình trong 4 hình. Sai không phạt — con sai mờ đi, đọc lại tên cho bé thử tiếp.
struct MQDoBeView: View {
    let ngu: MQNgu
    let that: Bool
    @EnvironmentObject private var am: MQAm
    @EnvironmentObject private var kho: MQKho
    @State private var tui = MQTui()
    @State private var cau: MQCauDo?
    @State private var daSai: Set<String> = []
    @State private var dung = false
    @State private var rung: [String: CGFloat] = [:]
    @AppStorage("mq.sao") private var sao = 0
    @State private var luotDung = 0
    @State private var henCau: Task<Void, Never>?

    var body: some View {
        GeometryReader { geo in
            // iPad nằm ngang: 4 hình một hàng; còn lại 2 hàng 2 hình.
            let cot = geo.size.width > geo.size.height * 1.15 ? 4 : 2
            let hang = CGFloat(4 / cot)
            let co = max(60, min((geo.size.width - 16 * CGFloat(cot + 1)) / CGFloat(cot),
                                 (geo.size.height - 118 * MQ.k - 16 * hang) / hang))
            ZStack {
                VStack(spacing: 14) {
                    HStack(spacing: 6) {
                        Image(systemName: "star.fill").foregroundStyle(MQ.cam)
                        Text("\(sao)").foregroundStyle(MQ.do_)
                    }
                    .font(.system(size: 22 * MQ.k, weight: .heavy, design: .rounded))
                    if let cau {
                        Button {
                            am.doc(cau.dap, ngu)
                        } label: {
                            HStack(spacing: 10) {
                                MQChuTo(chu: ngu.cauHoi(cau.dap.ten(ngu)), co: 34)
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.system(size: 22 * MQ.k, weight: .bold))
                                    .foregroundStyle(MQ.do_)
                            }
                            .frame(height: 52 * MQ.k)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 16)
                        LazyVGrid(columns: Array(repeating: GridItem(.fixed(co), spacing: 16), count: cot), spacing: 16) {
                            ForEach(cau.chon) { con in the(con, co) }
                        }
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                MQPhaoGiay(luot: luotDung)
            }
        }
        // `dung`: rời màn ngay sau khi trả lời đúng thì hẹn ra câu mới đã bị huỷ → quay lại phải tự ra câu mới, không thì đứng câu.
        .onAppear { if cau == nil || dung { cauMoi(tre: 0.3) } }
        .onChange(of: ngu) { n in if let cau, !dung { am.doc(cau.dap, n) } }
        .onChange(of: that) { _ in cauMoi(tre: 0.2) }
        .onDisappear { henCau?.cancel() }
    }

    private func the(_ con: MQDongVat, _ co: CGFloat) -> some View {
        let laDap = con == cau?.dap
        return Button {
            chon(con)
        } label: {
            MQHinh(con: con, that: that, co: co * 0.84)
                .frame(width: co, height: co)
                .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white.opacity(0.75)))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(dung && laDap ? Color(red: 0.27, green: 0.75, blue: 0.43) : Color.clear, lineWidth: 6))
        }
        .buttonStyle(.plain)
        .scaleEffect(dung && laDap ? 1.08 : 1)
        .opacity(daSai.contains(con.id) || (dung && !laDap) ? 0.35 : 1)
        .modifier(MQRung(lan: rung[con.id] ?? 0))
        .accessibilityLabel(con.ten(ngu))
    }

    private func chon(_ con: MQDongVat) {
        guard let cau, !dung, !daSai.contains(con.id) else { return }
        if con == cau.dap {
            am.keu(.dung)
            am.doc(con, ngu, tre: 0.6)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.interpolatingSpring(stiffness: 200, damping: 9)) { dung = true }
            sao += 1
            luotDung += 1
            henCau?.cancel()
            henCau = Task {
                try? await Task.sleep(nanoseconds: 2_800_000_000)
                guard !Task.isCancelled else { return }
                cauMoi(tre: 0.35)
            }
        } else {
            am.keu(.sai)
            am.doc(cau.dap, ngu, tre: 0.7)
            withAnimation(.linear(duration: 0.4)) {
                daSai.insert(con.id)
                rung[con.id, default: 0] += 1
            }
        }
    }

    private func cauMoi(tre: Double) {
        henCau?.cancel()
        guard let dap = tui.boc(that: that, an: kho.an) else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            dung = false
            daSai = []
            rung = [:]
            cau = MQCauDo(dap: dap, that: that, an: kho.an)
        }
        am.doc(dap, ngu, tre: tre)
    }
}

/// Lắc ngang khi chọn sai.
private struct MQRung: GeometryEffect {
    var lan: CGFloat
    var animatableData: CGFloat {
        get { lan }
        set { lan = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 9 * sin(lan * .pi * 6), y: 0))
    }
}
