import XCTest

@MainActor
final class MusicAppUITests: XCTestCase {
    private let app = XCUIApplication()
    private let session = UUID().uuidString

    private func launch() {
        continueAfterFailure = false
        app.launchEnvironment["MUSICAPP_TEST_SESSION"] = session
        app.launch()
        #if os(macOS)
        // macOS can restore a previous session with no open windows.
        if !app.windows.firstMatch.waitForExistence(timeout: 3) {
            app.typeKey("n", modifierFlags: .command)
        }
        #endif
    }

    private func activate(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        #if os(macOS)
        element.click()
        #else
        element.tap()
        #endif
    }

    private func expectAlbum(_ id: String) {
        XCTAssertTrue(app.descendants(matching: .any)["detail-\(id)"].firstMatch.waitForExistence(timeout: 5))
    }

    private var forward: XCUIElement {
        app.buttons["history-forward"].firstMatch
    }

    private var back: XCUIElement {
        #if os(macOS)
        app.buttons["history-back"].firstMatch
        #else
        app.navigationBars.buttons.element(boundBy: 0)
        #endif
    }

    private func sortOption(_ name: String) -> XCUIElement {
        #if os(macOS)
        app.radioButtons[name].firstMatch
        #else
        app.segmentedControls["recommendation-order"].buttons[name].firstMatch
        #endif
    }

    private func expectSort(_ name: String) {
        let option = sortOption(name)
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        #if os(macOS)
        XCTAssertEqual(option.value as? Int, 1)
        #else
        XCTAssertTrue(option.isSelected)
        #endif
    }

    func testHistoryAndSortOrderAcrossRestarts() {
        launch()
        activate(app.buttons["album-sunrise-drive"].firstMatch)
        expectAlbum("sunrise-drive")
        activate(sortOption("Artist"))
        activate(app.buttons["recommend-golden-hour"].firstMatch)
        expectAlbum("golden-hour")
        expectSort("Album")
        activate(sortOption("Year"))
        activate(back)
        expectAlbum("sunrise-drive")
        expectSort("Artist")

        app.terminate()
        launch()
        expectAlbum("sunrise-drive")
        expectSort("Artist")
        activate(forward)
        expectAlbum("golden-hour")
        expectSort("Year")

        // A state edit without a navigation event must also be saved.
        activate(sortOption("Artist"))
        expectSort("Artist")
        app.terminate()
        launch()
        expectAlbum("golden-hour")
        expectSort("Artist")
        XCTAssertFalse(forward.isEnabled)
        activate(back)
        expectAlbum("sunrise-drive")
        expectSort("Artist")
    }

    func testPushAndPreview() {
        launch()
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
        activate(sortOption("Year"))
        activate(app.buttons["recommend-midnight-blue"].firstMatch)
        expectAlbum("midnight-blue")
        activate(close)
        expectAlbum("sunrise-drive")
        expectSort("Year")
        activate(close)
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        XCTAssertTrue(preview.isHittable)

        // At the root the only history left is Forward. The preview must
        // leave both library visits intact, even after a cold launch.
        app.terminate()
        launch()
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        XCTAssertFalse(back.isEnabled)
        activate(forward)
        expectAlbum("golden-hour")
        expectSort("Album")
        activate(forward)
        expectAlbum("midnight-blue")
    }
}
