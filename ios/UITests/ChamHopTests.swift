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

    /// Phụ huynh ẩn một con: giữ nút → trang phụ huynh → giải phép nhân → chạm con mèo → bộ sưu tập còn 89 con, mở lại app vẫn 89.
    func testPhuHuynhAnMotCon() throws {
        continueAfterFailure = false
        app.launchArguments = ["-mq.daChonNgu", "YES", "-mq.ngu", "en", "-mq.nhac", "NO", "-mq.daMo", "()", "-mq.tab", "suuTap"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["0 / 90"].firstMatch.waitForExistence(timeout: 90))
        let nut = app.buttons["Parents: press and hold"]
        nut.press(forDuration: 2)
        let chonCon = app.buttons["Choose animals (90 / 90)"]
        XCTAssertTrue(chonCon.waitForExistence(timeout: 60), "Không mở được trang phụ huynh")
        chup("phu-huynh")
        chonCon.tap()
        let phep = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '×'")).firstMatch
        XCTAssertTrue(phep.waitForExistence(timeout: 60), "Không hỏi phép nhân")
        chup("phep-nhan")
        let so = phep.label.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        for c in String(so[0] * so[1]) { app.buttons[String(c)].tap() }
        let meo = app.buttons["Cat"]
        XCTAssertTrue(meo.waitForExistence(timeout: 60), "Không vào được màn chọn con vật")
        meo.tap()
        XCTAssertTrue(app.staticTexts["89 / 90"].waitForExistence(timeout: 60), "Chạm mà không ẩn")
        chup("chon-con")
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Choose animals (89 / 90)"].waitForExistence(timeout: 60))
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["0 / 89"].firstMatch.waitForExistence(timeout: 60), "Bộ sưu tập chưa bỏ con đã ẩn")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["0 / 89"].firstMatch.waitForExistence(timeout: 90), "Mở lại app thì mất danh sách ẩn")
        chup("suu-tap-con-89")
    }

    private func chup(_ ten: String) {
        sleep(2)
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/cham/an-\(ten).png"))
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
