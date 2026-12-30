import XCTest

/// Đi qua mọi màn của app cho video gửi người duyệt App Store (Apple đòi 30/12/2026, điều 1.2). Chỉ chạy khi có file /tmp/quay-video
/// (job `quay` trong ios.yml quay màn máy ảo cùng lúc).
final class QuayVideoTests: XCTestCase {
    func testDiQuaMoiMan() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: "/tmp/quay-video"))
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        func nut(_ ten: String) -> XCUIElement { app.buttons[ten].firstMatch }
        func bam(_ ten: String, _ nghi: UInt32 = 3) {
            XCTAssertTrue(nut(ten).waitForExistence(timeout: 90), "Không thấy nút \(ten)")
            (app.buttons.matching(identifier: ten).allElementsBoundByIndex.last(where: { $0.isHittable }) ?? nut(ten)).tap()
            sleep(nghi)
        }
        func diem(_ y: CGFloat) -> XCUICoordinate { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y)) }
        // Kéo có giữ tay ở cuối để danh sách không trôi, đủ thời gian nhìn từng hàng.
        func keo(_ lan: Int) {
            for _ in 0..<lan { diem(0.78).press(forDuration: 0.05, thenDragTo: diem(0.32), withVelocity: .default, thenHoldForDuration: 0.3) }
            sleep(1)
        }

        XCTAssertTrue(nut("English").waitForExistence(timeout: 120))
        sleep(3)
        // Lá cờ English ở màn chính nằm sẵn dưới lớp chọn tiếng, trùng nhãn → chạm theo toạ độ ô đầu của bảng chọn.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.26, dy: 0.285)).tap()
        sleep(3)
        for _ in 0..<2 {
            XCTAssertTrue(nut("Tap the gift!").waitForExistence(timeout: 60))
            diem(0.5).tap(); sleep(4)
            diem(0.5).tap(); sleep(2)
        }
        bam("Cartoon", 2)
        diem(0.5).tap(); sleep(4)
        diem(0.5).tap(); sleep(2)
        bam("Choose a language", 2)
        keo(3)
        bam("Close", 2)
        bam("Quiz", 5)
        let hoi = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Where is the'")).firstMatch
        XCTAssertTrue(hoi.waitForExistence(timeout: 60))
        let cau = hoi.label
        if let dap = app.buttons.allElementsBoundByIndex.first(where: {
            !$0.label.isEmpty && $0.label != cau && cau.lowercased().hasPrefix("where is the \($0.label.lowercased())?")
        }) { dap.tap(); sleep(5) }
        bam("My animals")
        keo(8)

        nut("Parents: press and hold").press(forDuration: 2)
        XCTAssertTrue(nut("Close").waitForExistence(timeout: 60))
        sleep(4)
        bam("Choose animals (90 / 90)", 2)
        let phep = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '×'")).firstMatch
        XCTAssertTrue(phep.waitForExistence(timeout: 60))
        let so = phep.label.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        for c in String(so[0] * so[1]) { app.buttons[String(c)].tap(); sleep(1) }
        bam("Cat", 2)
        keo(9)
        bam("Close", 2)
        keo(3)
        bam("Close", 3)
    }
}
