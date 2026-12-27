import AVFoundation

/// Toàn bộ âm thanh của game: nhạc nền lặp, tiếng động, giọng đọc tên. File nằm trong app — không cần mạng.
/// Mọi lệnh chạy ở hàng đợi riêng `hang`, KHÔNG ở luồng vẽ: `setActive`/`prepareToPlay` có lúc phải chờ hệ thống âm thanh nhiều
/// giây (vừa tắt app đã mở lại) — gọi thẳng lúc mở app thì màn hình đứng trắng theo.
final class MQAm: ObservableObject {
    enum Tieng: String { case mo = "mq_mo", dung = "mq_dung", sai = "mq_sai" }

    private static let toNhac: Float = 0.22
    private static let toNhacKhiDoc: Float = 0.06

    private let hang = DispatchQueue(label: "com.denncoffee.animalgifts.am", qos: .userInitiated)

    // Các biến dưới đây chỉ được đụng tới bên trong `hang`.
    private var nhac: AVAudioPlayer?
    private var giong: AVAudioPlayer?
    private var dong: [String: AVAudioPlayer] = [:]
    private var henToLai: DispatchWorkItem?
    private var henDoc: DispatchWorkItem?

    /// Vào game / từ nền trở lại. Dùng .playback để máy gạt nút im lặng vẫn có tiếng.
    func batDau(nhac bat: Bool) {
        hang.async { [self] in
            let s = AVAudioSession.sharedInstance()
            try? s.setCategory(.playback, mode: .default)
            try? s.setActive(true)
            if nhac == nil {
                nhac = tao("mq_nhac")
                nhac?.numberOfLoops = -1
                nhac?.volume = Self.toNhac
                for t in [Tieng.mo, .dung, .sai] { dong[t.rawValue] = tao(t.rawValue) }
            }
            phatNhac(bat)
        }
    }

    /// Xuống nền, hoặc phụ huynh mở trang riêng: dừng hết tiếng.
    func tamDung() {
        hang.async { [self] in
            henDoc?.cancel()
            nhac?.pause()
            giong?.stop()
        }
    }

    func datNhac(_ bat: Bool) {
        hang.async { [self] in phatNhac(bat) }
    }

    func keu(_ t: Tieng) {
        hang.async { [self] in
            let p = dong[t.rawValue]
            p?.currentTime = 0
            p?.volume = 0.5
            p?.play()
        }
    }

    /// Đọc tên con vật, sau `tre` giây (chừa chỗ cho tiếng mở quà). Nhạc nhỏ lại trong lúc đọc.
    func doc(_ con: MQDongVat, _ ngu: MQNgu, tre: Double = 0) {
        let ten = con.tiengDoc(ngu)
        hang.async { [self] in
            henDoc?.cancel()
            henToLai?.cancel()
            giong?.stop()
            guard let p = tao(ten) else { return }
            giong = p
            nhac?.setVolume(Self.toNhacKhiDoc, fadeDuration: 0.15)
            henDoc = hen(tre) { p.play() }
            henToLai = hen(tre + p.duration + 0.2) { [weak self] in self?.nhac?.setVolume(Self.toNhac, fadeDuration: 0.6) }
        }
    }

    private func hen(_ giay: Double, _ lam: @escaping () -> Void) -> DispatchWorkItem {
        let v = DispatchWorkItem(block: lam)
        hang.asyncAfter(deadline: .now() + giay, execute: v)
        return v
    }

    private func phatNhac(_ bat: Bool) {
        if bat { nhac?.play() } else { nhac?.pause() }
    }

    private func tao(_ ten: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: ten, withExtension: "m4a") else { return nil }
        let p = try? AVAudioPlayer(contentsOf: url)
        p?.prepareToPlay()
        return p
    }
}
