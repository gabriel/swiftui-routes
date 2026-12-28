import SwiftUIRoutes
import XCTest

@MainActor
final class MusicAppUITests: XCTestCase {
    private let app = XCUIApplication()
    private let session = UUID().uuidString

    private func launch() {
        continueAfterFailure = false
        app.launchEnvironment["MUSICAPP_TEST_SESSION"] = session
        #if os(macOS)
        // Tests persist navigation themselves; ignore unrelated windows restored by macOS.
        app.launchArguments = ["-ApplePersistenceIgnoreState", "YES"]
        #endif
        app.launch()
        #if os(macOS)
        // macOS can restore a previous session with no open windows.
        if !app.windows.firstMatch.waitForExistence(timeout: 3) {
            app.typeKey("n", modifierFlags: .command)
        }
        app.activate()
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 5))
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
        let root = app.buttons["history-back"].firstMatch
        return root.exists ? root : detailBar.buttons.element(boundBy: 0)
        #endif
    }

    #if os(iOS)
    private var detailBar: XCUIElement {
        app.navigationBars.containing(.button, identifier: "history-forward").firstMatch
    }
    #endif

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

    private struct RowPosition {
        let id: String
        let y: CGFloat
    }

    private func rows(in node: any XCUIElementSnapshot, prefix: String) -> [any XCUIElementSnapshot] {
        if node.identifier.hasPrefix(prefix) {
            return [node]
        }
        return node.children.flatMap { rows(in: $0, prefix: prefix) }
    }

    private func scrollAndLocateRow(prefix: String) async throws -> RowPosition {
        let window = app.windows.firstMatch
        #if os(macOS)
        let container = app.sheets.firstMatch.exists ? app.sheets.firstMatch : window
        #else
        let container = window
        #endif
        // A split view and a preview sheet can each have several scroll views.
        let form = container.scrollViews.containing(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
        #if os(macOS)
        form.scroll(byDeltaX: 0, deltaY: -550)
        #else
        let start = form.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        let end = form.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: 600, thenHoldForDuration: 0.2)
        #endif
        // Pick the row nearest the middle so this works with different window sizes.
        let snapshot = try window.snapshot()
        let middle = snapshot.frame.midY
        let row = try XCTUnwrap(rows(in: snapshot, prefix: prefix).min {
            abs($0.frame.midY - middle) < abs($1.frame.midY - middle)
        })
        // The scroll event can finish before the last frame of momentum.
        let button = app.buttons[row.identifier].firstMatch
        var y = button.frame.midY
        let deadline = ContinuousClock.now + .seconds(5)
        repeat {
            try await Task.sleep(for: .milliseconds(150))
            let next = button.frame.midY
            if next == y {
                break
            }
            y = next
        } while ContinuousClock.now < deadline
        XCTAssertTrue(button.isHittable)
        return RowPosition(id: row.identifier, y: y - window.frame.minY)
    }

    private func expectPosition(_ position: RowPosition, file: StaticString = #filePath, line: UInt = #line) {
        let row = app.buttons[position.id].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), file: file, line: line)
        XCTAssertTrue(row.isHittable, file: file, line: line)
        XCTAssertEqual(row.frame.midY - app.windows.firstMatch.frame.minY, position.y,
                       accuracy: 3, position.id, file: file, line: line)
    }

    #if os(iOS)
    func testScrollRestorationWithLargerText() async throws {
        app.launchArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
        launch()
        XCTAssertTrue(app.buttons["album-midnight-blue"].firstMatch.waitForExistence(timeout: 5))
        _ = try await scrollAndLocateRow(prefix: "album-")
        let top = detailBar.frame.maxY
        let snapshot = try app.windows.firstMatch.snapshot()
        let albums = rows(in: snapshot, prefix: "album-")
        let first = try XCTUnwrap(albums.filter { $0.frame.maxY > top }.min { $0.frame.minY < $1.frame.minY })
        let y = first.frame.minY - top

        app.terminate()
        app.launchArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"]
        launch()
        let album = app.buttons[first.identifier].firstMatch
        XCTAssertTrue(album.waitForExistence(timeout: 5))
        let frame = album.frame
        let restoredY = frame.minY - detailBar.frame.maxY
        let expectedY = y < 0 ? y * frame.height / first.frame.height : y
        XCTAssertGreaterThan(frame.height, first.frame.height)
        XCTAssertEqual(restoredY, expectedY, accuracy: 3, first.identifier)
    }
    #endif

    private func showSidebarAtRoot() {
        XCTAssertTrue(forward.waitForExistence(timeout: 5))
        #if os(iOS)
        if !app.buttons["sidebar-albums"].firstMatch.exists {
            activate(back)
        }
        #endif
        XCTAssertTrue(app.buttons["sidebar-albums"].firstMatch.waitForExistence(timeout: 5))
    }

    private func expectRoot() {
        #if os(iOS)
        // In a compact split view the system Back button opens the sidebar.
        if !app.buttons["sidebar-albums"].firstMatch.exists {
            XCTAssertTrue(back.isEnabled)
            return
        }
        #endif
        XCTAssertFalse(back.isEnabled)
    }

    func testSidebarNavigation() {
        launch()
        showSidebarAtRoot()
        activate(app.buttons["sidebar-artists"].firstMatch)
        let lanterns = app.buttons["album-lanterns"].firstMatch
        XCTAssertTrue(lanterns.waitForExistence(timeout: 5))
        XCTAssertTrue(lanterns.isHittable)
        activate(lanterns)
        expectAlbum("lanterns")
        activate(back)
        XCTAssertTrue(lanterns.waitForExistence(timeout: 5))

        app.terminate()
        launch()
        XCTAssertTrue(lanterns.waitForExistence(timeout: 5))
        XCTAssertTrue(lanterns.isHittable)
        activate(forward)
        expectAlbum("lanterns")
        activate(back)
        activate(back)
        showSidebarAtRoot()
        activate(app.buttons["sidebar-years"].firstMatch)
        XCTAssertTrue(app.buttons["album-zenith"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["album-zenith"].firstMatch.isHittable)
        XCTAssertFalse(forward.isEnabled)
    }

    func testSidebarSearch() {
        launch()
        showSidebarAtRoot()
        let search = app.searchFields.firstMatch
        activate(search)
        search.typeText("Yellow Arch")
        XCTAssertTrue(app.buttons["sidebar-artists"].firstMatch.waitForNonExistence(timeout: 5))
        activate(app.buttons["sidebar-zenith"].firstMatch)
        expectAlbum("zenith")

        app.terminate()
        launch()
        expectAlbum("zenith")
        #if os(macOS)
        XCTAssertTrue(app.buttons["sidebar-zenith"].firstMatch.isHittable)
        #else
        if app.navigationBars["Music"].exists {
            let selection = app.buttons["sidebar-zenith"].firstMatch
            XCTAssertTrue(selection.isHittable)
            XCTAssertTrue(selection.isSelected)
        }
        #endif
        activate(back)
        XCTAssertTrue(app.buttons["Preview second album"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(forward.isEnabled)
    }

    func testLibraryDeepLinkKeepsForwardHistory() throws {
        app.launchEnvironment["MUSICAPP_TEST_SESSION"] = session
        let artists = try XCTUnwrap(URL(string: "myapp://library/artists"))
        app.open(artists)
        let lanterns = app.buttons["album-lanterns"].firstMatch
        activate(lanterns)
        expectAlbum("lanterns")
        activate(back)
        XCTAssertTrue(lanterns.waitForExistence(timeout: 5))
        app.terminate()

        // Opening the current pane again must not push another visit.
        app.open(artists)
        XCTAssertTrue(lanterns.waitForExistence(timeout: 5))
        activate(forward)
        expectAlbum("lanterns")
    }

    func testScrollRestoration() async throws {
        launch()
        XCTAssertTrue(app.buttons["album-midnight-blue"].firstMatch.waitForExistence(timeout: 5))
        let library = try await scrollAndLocateRow(prefix: "album-")
        let albumID = String(library.id.dropFirst("album-".count))
        XCTAssertFalse(app.buttons["album-midnight-blue"].firstMatch.isHittable)
        activate(app.buttons[library.id].firstMatch)
        expectAlbum(albumID)
        let recommendations = try await scrollAndLocateRow(prefix: "recommend-")
        XCTAssertFalse(sortOption("Album").isHittable)

        activate(back)
        expectPosition(library)
        activate(forward)
        expectPosition(recommendations)

        // The scroll alone must trigger a save, even without another push or pop.
        let furtherDown = try await scrollAndLocateRow(prefix: "recommend-")
        XCTAssertNotEqual(furtherDown.id, recommendations.id)
        app.terminate()
        launch()
        expectPosition(furtherDown)
        activate(back)
        expectPosition(library)

        // Restart at the root with the scrolled detail in Forward history.
        app.terminate()
        launch()
        expectPosition(library)
        activate(forward)
        expectPosition(furtherDown)

        // Pushing the same album again starts a new visit.
        activate(back)
        activate(app.buttons[library.id].firstMatch)
        expectAlbum(albumID)
        XCTAssertTrue(sortOption("Album").isHittable)
        XCTAssertFalse(forward.isEnabled)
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

    func testPushAndPreview() async throws {
        launch()
        XCTAssertTrue(forward.waitForExistence(timeout: 5))
        XCTAssertFalse(forward.isEnabled)
        expectRoot()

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
        let previewRow = try await scrollAndLocateRow(prefix: "recommend-")
        XCTAssertFalse(sortOption("Album").isHittable)
        XCTAssertTrue(close.isHittable)
        activate(close)
        expectAlbum("sunrise-drive")
        expectSort("Year")
        // Both stacks expose history buttons while a sheet is presented.
        #if os(macOS)
        let sheet = app.sheets.firstMatch
        let previewForward = sheet.buttons["history-forward"].firstMatch
        let previewBack = sheet.buttons["history-back"].firstMatch
        #else
        let previewForward = app.navigationBars["Sunrise Drive"].buttons["history-forward"].firstMatch
        let previewBack = app.navigationBars["Midnight Blue"].buttons.element(boundBy: 0)
        #endif
        activate(previewForward)
        expectPosition(previewRow)
        activate(previewBack)
        expectAlbum("sunrise-drive")
        activate(close)
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        XCTAssertTrue(preview.isHittable)

        // At the root the only history left is Forward. The preview must
        // leave both library visits intact, even after a cold launch.
        app.terminate()
        launch()
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        expectRoot()
        activate(forward)
        expectAlbum("golden-hour")
        expectSort("Album")
        activate(forward)
        expectAlbum("midnight-blue")
    }
}

@MainActor
final class LibrarySessionTests: XCTestCase {
    func testReadsOlderSnapshotsFromSceneStorageAndUserDefaults() throws {
        let history = RouteHistory()
        history.path.push("/album/sunrise-drive")
        let data = try JSONEncoder().encode(history.snapshot)
        let key = UUID().uuidString
        UserDefaults.standard.set(data, forKey: key)
        defer { UserDefaults.standard.removeObject(forKey: key) }

        let session = LibrarySession(directory: .temporaryDirectory, key: key)
        XCTAssertEqual(session.restore(nil)?.snapshot, history.snapshot)
        XCTAssertEqual(session.restore(data)?.snapshot, history.snapshot)
    }

    func testRestoresTheNewestCopyOnlyForTheMatchingWindow() throws {
        let directory = URL.temporaryDirectory.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let key = UUID().uuidString
        let session = LibrarySession(directory: directory, key: key)
        let history = RouteHistory()
        history.path.push("/album/sunrise-drive")
        history.path.push("/album/golden-hour")
        history.goBack()
        let previous = LibrarySession.Record(history.snapshot)
        let staleScene = try XCTUnwrap(session.save(previous))
        let otherWindow = LibrarySession.Record(RouteHistory().snapshot)
        let otherScene = try XCTUnwrap(session.save(otherWindow))
        history.goForward()
        let latest = LibrarySession.Record(history.snapshot, after: previous)
        _ = try XCTUnwrap(session.save(latest))

        let relaunched = LibrarySession(directory: directory, key: key)
        XCTAssertEqual(relaunched.restore(otherScene)?.snapshot, otherWindow.snapshot)
        XCTAssertEqual(relaunched.restore(staleScene)?.snapshot, latest.snapshot)
        XCTAssertNil(relaunched.restore(nil))

        let coldLaunch = LibrarySession(directory: directory, key: key)
        XCTAssertEqual(coldLaunch.restore(nil)?.snapshot, latest.snapshot)
        XCTAssertNil(coldLaunch.restore(nil))

        history.goBack()
        let newerScene = LibrarySession.Record(history.snapshot, after: latest)
        let data = try JSONEncoder().encode(newerScene)
        XCTAssertEqual(relaunched.restore(data)?.snapshot, newerScene.snapshot)
    }
}
