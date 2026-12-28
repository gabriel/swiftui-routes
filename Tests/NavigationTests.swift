#if os(iOS) || os(macOS)
import SwiftUI
@testable import SwiftUIRoutes
import Testing

@MainActor
@Suite(.serialized)
struct NavigationTests {
    @Test
    func pushButtonOpensRegisteredDestinationAndPopsToRoot() async throws {
        let routes = Routes()
        var root: Binding<RoutePath>?
        var detail: Binding<RoutePath>?
        var history: RouteHistory?
        var trigger: (() -> Void)?
        var completions = 0

        routes.register(path: "/album/:id") { route in
            Probe { path, detailHistory in
                #expect(detailHistory === history)
                #expect(route.param("id") == "42")
                detail = path
            }
        }

        let stack = RouteStack(routes: routes) {
            VStack {
                Probe { path, rootHistory in
                    root = path
                    history = rootHistory
                }
                Text("Open").push("/album/42", style: .button(.default)) {
                    completions += 1
                }
            }
            .buttonStyle(CaptureButton { trigger = $0 })
        }
        try await withWindow(stack) { _ in
            try await waitUntil { root != nil && trigger != nil }
            let rootPath = try #require(root)
            #expect(rootPath.wrappedValue.isEmpty)
            trigger?()
            try await waitUntil { detail != nil }
            let path = try #require(detail)
            #expect(path.wrappedValue.map(\.route) == [Route("/album/42")])
            #expect(rootPath.wrappedValue == path.wrappedValue)
            #expect(completions == 1)
            path.pop()
            #expect(rootPath.wrappedValue.isEmpty)
            let stackHistory = try #require(history)
            #expect(stackHistory.canGoForward)
            stackHistory.goForward()
            #expect(rootPath.wrappedValue.map(\.route) == [Route("/album/42")])
            #expect(completions == 1)
        }
    }

    @Test
    func routeStorageBelongsToEachVisitAndSurvivesRestoration() async throws {
        let routes = Routes()
        var root: Binding<String>?
        // UIKit can deliver another onAppear for the previous screen during
        // a push. Keep all the bindings instead of assuming the last one is on top.
        var details: [Binding<String>] = []
        routes.register(path: "/album") { _ in
            StorageProbe { details.append($0) }
        }

        func stack(_ history: RouteHistory) -> some View {
            RouteStack(routes: routes, history: history) {
                StorageProbe { root = $0 }
            }
        }

        let history = RouteHistory()
        let album = AnyRoutable("/album")
        try await withWindow(stack(history)) { _ in
            try await waitUntil { root != nil }
            root?.wrappedValue = "library"
            history.path.push(album)
            try await waitUntil { !details.isEmpty }
            let first = try #require(details.first)
            #expect(first.wrappedValue == "default")
            first.wrappedValue = "artist"
            details.removeAll()
            history.path.push(album)
            try await waitUntil { details.contains { $0.wrappedValue == "default" } }
            let second = try #require(details.first { $0.wrappedValue == "default" })
            second.wrappedValue = "year"
            #expect(first.wrappedValue == "artist")
            #expect(root?.wrappedValue == "library")
            #expect(history.path == [album, album])
            history.goBack()
            #expect(history.canGoForward)
        }

        let data = try JSONEncoder().encode(history.snapshot)
        let restored = RouteHistory(snapshot: try JSONDecoder().decode(RouteHistory.Snapshot.self, from: data))
        details.removeAll()
        root = nil
        try await withWindow(stack(restored)) { _ in
            try await waitUntil { !details.isEmpty }
            #expect(details.first?.wrappedValue == "artist")
            restored.goForward()
            try await waitUntil { details.contains { $0.wrappedValue == "year" } }
            restored.path = []
            try await waitUntil { root?.wrappedValue == "library" }
        }
    }

    @Test
    func scrollViewsRestoreSeparatePositionsInOneVisit() async throws {
        guard #available(iOS 18, *) else { return }

        let history = RouteHistory()
        let empty = history.snapshot
        try await withWindow(RouteStack(routes: Routes(), history: history) {
            SavedScrollPositions()
        }) { _ in
            try await waitUntil { history.snapshot != empty }
        }

        let saved = history.snapshot
        let restored = RouteHistory(snapshot: saved)
        var offsets: [String: CGFloat] = [:]
        let stack = RouteStack(routes: Routes(), history: restored) {
            HStack {
                ForEach(["left", "right"], id: \.self) { key in
                    ScrollView {
                        Color.clear.frame(height: 2000)
                    }
                    .routeScrollPosition(key)
                    .onScrollGeometryChange(for: CGFloat.self) {
                        $0.contentOffset.y + $0.contentInsets.top
                    } action: { _, y in
                        offsets[key] = y
                    }
                }
            }
        }
        try await withWindow(stack) { _ in
            try await waitUntil { offsets == ["left": 120, "right": 450] }
            #expect(restored.snapshot == saved)
        }
    }

    private func restoredHistory(scrolledTo id: String) throws -> RouteHistory {
        // A quarter of this row was above the top edge when the app quit.
        let bookmark = RouteScrollBookmark(
            offset: 125,
            rows: [id: CGRect(x: 0, y: -25, width: 300, height: 100)],
            viewportHeight: 300
        )
        let history = RouteHistory()
        history.rootState.values["scrollPosition"] = try JSONEncoder().encode(bookmark)
        return RouteHistory(snapshot: history.snapshot)
    }

    @Test
    func scrollFollowsTheSameItemWhenRowsMoveAndResize() async throws {
        guard #available(iOS 18, *) else { return }

        let history = try restoredHistory(scrolledTo: "album")
        let saved = history.snapshot
        let rows = ScrollRows()
        let stack = RouteStack(routes: Routes(), history: history) {
            ScrollRowsView(rows: rows)
        }
        try await withWindow(stack) { _ in
            try await waitUntil { rows.offset == 180 } // Two 80-point rows, plus a quarter.
            rows.ids.swapAt(0, 2)
            try await waitUntil { rows.offset == 20 }
            rows.ids.insert("new", at: 0)
            rows.height = 120
            try await waitUntil { rows.offset == 150 }
            rows.ids.removeAll { $0 == "album" }
            try await waitUntil { rows.offset == 125 } // The saved point fallback.
            #expect(history.snapshot == saved)
        }
    }

    @Test(arguments: [false, true])
    func restoresAnItemOutsideTheInitialLazyStackLayout(loadLater: Bool) async throws {
        guard #available(iOS 18, *) else { return }

        let history = try restoredHistory(scrolledTo: "50")
        let rows = ScrollRows()
        let ids = (0 ..< 100).map(String.init)
        rows.ids = loadLater ? [] : ids
        rows.height = 60
        let stack = RouteStack(routes: Routes(), history: history) {
            ScrollRowsView(rows: rows, lazy: true)
        }
        try await withWindow(stack) { _ in
            if loadLater {
                try await waitUntil { rows.offset == 125 }
                rows.ids = ids
            }
            // Lazy stacks estimate the height of offscreen rows, so verify the
            // item itself is a quarter of its height above the viewport.
            try await waitUntil { abs((rows.origins["50"] ?? 0) + 15) < 0.5 }
        }
    }

    @Test(arguments: [true, false])
    func routeSheetExposesItemAndOptionalStack(stacked: Bool) async throws {
        let routes = Routes()
        var presented: Binding<Routable?>?
        var sheetPath: Binding<RoutePath>?
        var dismissals = 0
        var selection: Binding<Routable?>?
        routes.register(path: "/preview") { _ in
            SheetContent { item, path in
                presented = item
                sheetPath = path
            }
        }

        routes.register(path: "/next") { _ in Text("Next") }

        let view = SheetHost(routes: routes, stacked: stacked, capture: { selection = $0 }) {
            dismissals += 1
        }
        try await withWindow(view) { window in
            try await waitUntil { selection != nil }
            let item = try #require(selection)
            item.wrappedValue = "/preview"
            #if os(iOS)
            // Swift package tests run without a UIWindowScene. Lay out the presented controller
            // explicitly so SwiftUI delivers onAppear to the destination.
            try await waitUntil { window.rootViewController?.presentedViewController != nil }
            let modal = try #require(window.rootViewController?.presentedViewController)
            modal.beginAppearanceTransition(true, animated: false)
            modal.view.layoutIfNeeded()
            modal.endAppearanceTransition()
            #endif
            try await waitUntil { presented != nil }
            let binding = try #require(presented)
            #expect(binding.wrappedValue?.route == Route("/preview"))
            let path = try #require(sheetPath)
            path.push("/next")
            #expect(path.wrappedValue.map(\.route) == (stacked ? [Route("/next")] : []))
            binding.wrappedValue = nil
            #expect(item.wrappedValue == nil)
            #if os(macOS)
            // The scene-less iOS runner cannot finish UIKit dismissal transitions.
            // MusicAppUITests verifies returning to the library in a live scene.
            try await waitUntil { dismissals == 1 }
            #endif
        }
    }
}

private struct SheetHost: View {
    @State private var item: Routable?
    let routes: Routes
    let stacked: Bool
    let capture: (Binding<Routable?>) -> Void
    let onDismiss: () -> Void

    var body: some View {
        Text("Library")
            .routeSheet(routes: routes, item: $item, stacked: stacked, onDismiss: onDismiss)
            .onAppear { capture($item) }
    }
}

@MainActor @Observable
private final class ScrollRows {
    var ids = ["first", "second", "album"]
    var height: CGFloat = 80
    var offset: CGFloat?
    var origins: [String: CGFloat] = [:]
}

@available(iOS 18, *)
private struct ScrollRowsView: View {
    let rows: ScrollRows
    var lazy = false

    var body: some View {
        ScrollView {
            if lazy {
                LazyVStack(spacing: 0) { items }
            } else {
                VStack(spacing: 0) { items }
            }
        }
        .coordinateSpace(name: "viewport")
        .routeScrollPosition()
        .onScrollGeometryChange(for: CGFloat.self) {
            $0.contentOffset.y + $0.contentInsets.top
        } action: { _, y in
            rows.offset = y
        }
    }

    @ViewBuilder
    private var items: some View {
        ForEach(rows.ids, id: \.self) { id in
            Text(id)
                .frame(height: rows.height)
                .onGeometryChange(for: CGFloat.self) {
                    $0.frame(in: .named("viewport")).minY
                } action: { y in
                    rows.origins[id] = y
                }
                .routeScrollTarget(id: id)
        }
        Color.clear.frame(height: 1000)
    }
}

private struct SavedScrollPositions: View {
    @RouteStorage("left") private var left: CGFloat = 0
    @RouteStorage("right") private var right: CGFloat = 0

    var body: some View {
        Color.clear.onAppear {
            left = 120
            right = 450
        }
    }
}

private struct StorageProbe: View {
    @RouteStorage("sort") private var sort = "default"
    let capture: (Binding<String>) -> Void

    var body: some View {
        Text(sort).onAppear { capture($sort) }
    }
}

private struct Probe: View {
    @Environment(\.routePath) var path
    @Environment(RouteHistory.self) var history
    let capture: (Binding<RoutePath>, RouteHistory) -> Void

    var body: some View {
        Text("Probe").onAppear { capture(path, history) }
    }
}

private struct SheetContent: View {
    @Environment(\.routeSheet) var item
    @Environment(\.routePath) var path
    let capture: (Binding<Routable?>, Binding<RoutePath>) -> Void

    var body: some View {
        Text("Preview").onAppear { capture(item, path) }
    }
}

/// Exercise the real SwiftUI button action without synthesizing input events.
private struct CaptureButton: PrimitiveButtonStyle {
    let capture: (@escaping () -> Void) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.onAppear { capture { configuration.trigger() } }
    }
}

@MainActor
private func waitUntil(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
    let deadline = ContinuousClock.now + .seconds(5)
    while !condition(), ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(20))
    }
    try #require(condition(), sourceLocation: sourceLocation)
}

#if os(macOS)
private typealias TestWindow = NSWindow
#else
private typealias TestWindow = UIWindow
#endif

@MainActor
private func withWindow(_ view: some View, test: (TestWindow) async throws -> Void) async throws {
    #if os(macOS)
    _ = NSApplication.shared
    let window = NSWindow(contentViewController: NSHostingController(rootView: view))
    window.isReleasedWhenClosed = false
    window.setContentSize(CGSize(width: 500, height: 600))
    window.setFrameOrigin(NSPoint(x: -10000, y: -10000))
    window.orderFront(nil)
    defer { window.close() }
    #else
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    window.rootViewController = UIHostingController(rootView: view)
    window.makeKeyAndVisible()
    window.layoutIfNeeded()
    defer {
        window.isHidden = true
        window.rootViewController = nil
    }
    #endif
    try await test(window)
}
#endif
