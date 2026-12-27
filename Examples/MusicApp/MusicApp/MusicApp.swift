import SwiftUI
import SwiftUIRoutes

@main
struct MusicApp: App {
    private let session = LibrarySession()

    var body: some Scene {
        WindowGroup {
            LibraryView(session: session)
        }
        #if os(macOS)
        .defaultSize(width: 600, height: 680)
        #endif
    }
}

@MainActor
private final class LibrarySession {
    static let key = "libraryHistory.v1" + (ProcessInfo.processInfo.environment["MUSICAPP_TEST_SESSION"] ?? "")

    /// SceneStorage may be absent after quitting the app. Only the first window
    /// should resume the last library in that case. New windows start at Albums.
    private var launchData = UserDefaults.standard.data(forKey: key)

    func restore(_ sceneData: Data?) -> RouteHistory {
        defer { launchData = nil }
        guard let data = sceneData ?? launchData,
              let snapshot = try? JSONDecoder().decode(RouteHistory.Snapshot.self, from: data)
        else { return RouteHistory() }

        return RouteHistory(snapshot: snapshot) { album(for: $0) }
    }

    func album(for route: Route) -> Album? {
        guard case let .path(_, match) = routes.resolver.resolve(route),
              let id = match.param("id") else { return nil }
        return AlbumStore.album(id: id)
    }
}

private struct LibraryView: View {
    let session: LibrarySession
    @SceneStorage(LibrarySession.key) private var sceneData: Data?
    @State private var didRestore = false
    @State private var history = RouteHistory()
    @State private var sheet: Routable?

    var body: some View {
        RouteStack(routes: routes, history: history) {
            AlbumListView(sheet: $sheet)
        }
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 420)
        #endif
        .routeSheet(routes: routes, item: $sheet, stacked: true)
        .onAppear(perform: restoreIfNeeded)
        .onChange(of: history.snapshot) { _, snapshot in
            guard let data = try? JSONEncoder().encode(snapshot) else { return }
            sceneData = data
            UserDefaults.standard.set(data, forKey: LibrarySession.key)
        }
        .onOpenURL(perform: handleDeepLink(_:))
    }

    private func restoreIfNeeded() {
        guard !didRestore else { return }
        didRestore = true
        history = session.restore(sceneData)
    }

    private func handleDeepLink(_ url: URL) {
        restoreIfNeeded()
        let route = Route(url: url)

        if route.param("presentation") == "sheet" {
            sheet = route
            return
        }

        sheet = nil
        // Treat a link to the album already on screen as the same visit.
        let destination = session.album(for: route)?.route ?? route
        if history.path.last?.route != destination {
            history.path.push(destination)
        }
    }
}

struct AlbumUnavailableView: View {
    let id: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(.orange)
            Text("Album not found")
                .font(.headline)
            Text("We couldn't find an album with id \(id).")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .padding(32)
        .historyToolbar()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                CloseAlbumButton()
                    .labelStyle(.iconOnly)
            }
        }
    }
}

struct CloseAlbumButton: View {
    @Environment(\.routePath) private var path
    @Environment(\.routeSheet) private var sheet

    var body: some View {
        Button("Close", systemImage: "xmark") {
            if path.wrappedValue.isEmpty {
                sheet.wrappedValue = nil
            } else {
                path.pop()
            }
        }
    }
}

extension View {
    func historyToolbar() -> some View {
        modifier(HistoryToolbar())
    }
}

private struct HistoryToolbar: ViewModifier {
    @Environment(RouteHistory.self) private var history
    @Environment(\.routeSheet) private var sheet

    func body(content: Content) -> some View {
        #if os(macOS)
        if sheet.wrappedValue != nil {
            // A macOS sheet has no window toolbar. Keep its controls in reach
            // even when the recommendations are scrolled all the way down.
            content
                .navigationBarBackButtonHidden()
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    HStack {
                        historyButtons
                            .labelStyle(.iconOnly)
                        Spacer()
                        CloseAlbumButton()
                            .labelStyle(.titleOnly)
                            .buttonStyle(.borderedProminent)
                    }
                    .padding()
                    .background(.bar)
                }
        } else {
            content
                .navigationBarBackButtonHidden()
                .toolbar {
                    ToolbarItemGroup(placement: .navigation) {
                        historyButtons
                    }
                }
        }
        #else
        // Keep the native Back button, its history menu and the swipe gesture.
        content.toolbar {
            ToolbarItemGroup(placement: .topBarLeading) {
                if !history.canGoBack {
                    backButton
                }
                forwardButton
            }
        }
        #endif
    }

    @ViewBuilder
    private var historyButtons: some View {
        backButton.keyboardShortcut("[")
        forwardButton.keyboardShortcut("]")
    }

    private var backButton: some View {
        Button("Back", systemImage: "chevron.backward", action: history.goBack)
            .disabled(!history.canGoBack)
            .accessibilityIdentifier("history-back")
    }

    private var forwardButton: some View {
        Button("Forward", systemImage: "chevron.forward", action: history.goForward)
            .disabled(!history.canGoForward)
            .accessibilityIdentifier("history-forward")
    }
}
