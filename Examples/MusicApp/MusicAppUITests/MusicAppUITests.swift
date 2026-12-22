import XCTest

@MainActor
final class MusicAppUITests: XCTestCase {
    func testPushAndPreview() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()

        func activate(_ element: XCUIElement) {
            XCTAssertTrue(element.waitForExistence(timeout: 5))
            #if os(macOS)
            element.click()
            #else
            element.tap()
            #endif
        }

        func expectAlbum(_ id: String) {
            XCTAssertTrue(app.descendants(matching: .any)["detail-\(id)"].firstMatch.waitForExistence(timeout: 5))
        }

        let close = app.buttons["Close"].firstMatch
        activate(app.descendants(matching: .any)["album-golden-hour"].firstMatch)
        expectAlbum("golden-hour")
        activate(close)

        let preview = app.buttons["Preview second album"].firstMatch
        activate(preview)
        expectAlbum("sunrise-drive")
        activate(app.buttons["recommend-midnight-blue"].firstMatch)
        expectAlbum("midnight-blue")
        activate(close)
        expectAlbum("sunrise-drive")
        activate(close)
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        XCTAssertTrue(preview.isHittable)
    }
}
