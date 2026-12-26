import XCTest

@MainActor
final class MusicAppUITests: XCTestCase {
    func testPushAndPreview() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        #if os(macOS)
        // macOS can restore a previous session with no open windows.
        if !app.windows.firstMatch.waitForExistence(timeout: 3) {
            app.typeKey("n", modifierFlags: .command)
        }
        #endif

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

        let forward = app.buttons["history-forward"].firstMatch
        #if os(macOS)
        let back = app.buttons["history-back"].firstMatch
        #else
        let back = app.navigationBars.buttons.element(boundBy: 0)
        #endif
        XCTAssertTrue(forward.waitForExistence(timeout: 5))
        XCTAssertFalse(forward.isEnabled)
        XCTAssertFalse(back.isEnabled)

        let close = app.buttons["Close"].firstMatch
        activate(app.descendants(matching: .any)["album-golden-hour"].firstMatch)
        expectAlbum("golden-hour")
        activate(app.buttons["recommend-echoes"].firstMatch)
        expectAlbum("echoes")
        activate(back)
        expectAlbum("golden-hour")
        activate(forward)
        expectAlbum("echoes")
        XCTAssertFalse(forward.isEnabled)
        activate(back)
        expectAlbum("golden-hour")
        activate(app.buttons["recommend-midnight-blue"].firstMatch)
        expectAlbum("midnight-blue")
        XCTAssertFalse(forward.isEnabled)
        activate(close)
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

        // Navigating inside the sheet must leave both library entries intact.
        activate(forward)
        expectAlbum("golden-hour")
        activate(forward)
        expectAlbum("midnight-blue")
    }
}
