import XCTest

/// Chạm thật trên máy ảo: một lần là mở, một lần nữa là đóng — chỗ nào trên màn cũng vậy, rê tay cũng tính.
final class ChamHopTests: XCTestCase {
    func testChamMotLanMoMotLanDong() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-mq.daChonNgu", "YES", "-mq.ngu", "en", "-mq.nhac", "NO", "-mq.tab", "moQua"]
        app.launch()
        let hopDong = app.buttons["Tap the gift!"]
        XCTAssertTrue(hopDong.waitForExistence(timeout: 90))
        let f = hopDong.frame
        func diem(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.minX + f.width * x, dy: f.minY + f.height * y))
        }
        // Thân hộp, con vật, cái nắp đang bay, mép trái màn.
        for (x, y) in [(0.5, 0.9), (0.5, 0.45), (0.77, 0.12), (0.02, 0.5)] as [(CGFloat, CGFloat)] {
            diem(x, y).tap()
            XCTAssertTrue(cho(hopDong, con: false), "Chạm (\(x), \(y)) không mở")
            sleep(2)
            diem(x, y).tap()
            XCTAssertTrue(cho(hopDong, con: true), "Chạm (\(x), \(y)) không đóng")
            sleep(1)
        }
        // Vuốt lên, vuốt xuống khi đang mở cũng đóng.
        for (tu, den) in [(0.7, 0.3), (0.3, 0.7)] as [(CGFloat, CGFloat)] {
            diem(0.5, 0.9).tap()
            XCTAssertTrue(cho(hopDong, con: false))
            sleep(2)
            diem(0.5, tu).press(forDuration: 0.05, thenDragTo: diem(0.5, den))
            XCTAssertTrue(cho(hopDong, con: true), "Vuốt từ \(tu) tới \(den) không đóng")
            sleep(1)
        }
    }

    private func cho(_ e: XCUIElement, con: Bool) -> Bool {
        let x = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == %@", NSNumber(value: con)), object: e)
        return XCTWaiter().wait(for: [x], timeout: 10) == .completed
    }
}
