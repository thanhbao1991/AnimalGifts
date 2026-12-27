import XCTest

/// Chạm thật trên máy ảo: một lần là mở, một lần nữa là đóng, chỗ nào trên màn cũng vậy, vuốt cũng tính. Ảnh từng bước ở /tmp/cham.
final class ChamHopTests: XCTestCase {
    private let app = XCUIApplication()
    private var buoc = 0

    func testChamMotLanMoMotLanDong() throws {
        continueAfterFailure = false
        app.launchArguments = ["-mq.daChonNgu", "YES", "-mq.ngu", "en", "-mq.nhac", "NO", "-mq.tab", "moQua"]
        app.launch()
        let hop = app.buttons["Tap the gift!"]
        XCTAssertTrue(hop.waitForExistence(timeout: 90))
        let f = hop.frame
        func diem(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.minX + f.width * x, dy: f.minY + f.height * y))
        }
        // Thân hộp, con vật, cái nắp đang bay.
        for (x, y) in [(0.5, 0.9), (0.5, 0.45), (0.77, 0.12)] as [(CGFloat, CGFloat)] {
            diem(x, y).tap()
            XCTAssertTrue(cho(hop, dong: false), "Chạm (\(x), \(y)) không mở")
            diem(x, y).tap()
            XCTAssertTrue(cho(hop, dong: true), "Chạm (\(x), \(y)) không đóng")
        }
        diem(0.5, 0.9).tap()
        XCTAssertTrue(cho(hop, dong: false))
        diem(0.5, 0.7).press(forDuration: 0.05, thenDragTo: diem(0.5, 0.3))
        XCTAssertTrue(cho(hop, dong: true), "Vuốt không đóng")
    }

    /// Máy ảo trên runner Intel chậm: hỏi lại tới một phút, xong nghỉ thêm cho qua lúc khoá chạm dồn.
    private func cho(_ hop: XCUIElement, dong: Bool) -> Bool {
        var duoc = false
        let het = Date().addingTimeInterval(60)
        repeat { duoc = hop.exists == dong; if !duoc { sleep(1) } } while !duoc && Date() < het
        sleep(2)
        buoc += 1
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/cham/\(buoc)-\(dong ? "dong" : "mo").png"))
        if !duoc { print("CÁC NÚT:", app.buttons.allElementsBoundByIndex.map(\.label)) }
        return duoc
    }
}
