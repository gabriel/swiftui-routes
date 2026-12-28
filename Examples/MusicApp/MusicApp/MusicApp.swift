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
        .defaultSize(width: 840, height: 680)
        #endif
    }
}

private extension LibrarySession {
    func destination(for route: Route) -> (any Routable)? {
        guard case let .path(pattern, match) = routes.resolver.resolve(route) else { return nil }
        if let pane = LibraryPane.allCases.first(where: { $0.route.path == pattern }) {
            return pane
        }
        guard let id = match.param("id") else { return nil }
        return AlbumStore.album(id: id)
    }
}

private struct LibraryView: View {
    let session: LibrarySession
    @SceneStorage(LibrarySession.key) private var sceneData: Data?
    @State private var didRestore = false
    @State private var record: LibrarySession.Record?
    @State private var history = RouteHistory()
    @State private var sheet: Routable?

    var body: some View {
        LibraryBrowser(history: history) {
            RouteStack(routes: routes, history: history) {
                AlbumListView(pane: .albums)
            }
        }
        // Split views can host the detail toolbar above the navigation stack.
        .environment(history)
        .routeSheet(routes: routes, item: $sheet, stacked: true)
        .onAppear(perform: restoreIfNeeded)
        .onChange(of: history.snapshot) { _, snapshot in
            guard snapshot != record?.snapshot else { return }
            let next = LibrarySession.Record(snapshot, after: record)
            sceneData = session.save(next)
            record = next
        }
        .onOpenURL(perform: handleDeepLink(_:))
    }

    private func restoreIfNeeded() {
        guard !didRestore else { return }
        didRestore = true
        guard let saved = session.restore(sceneData) else { return }
        record = saved
        sceneData = try? JSONEncoder().encode(saved)
        history = RouteHistory(snapshot: saved.snapshot) { session.destination(for: $0) }
    }

    private func handleDeepLink(_ url: URL) {
        restoreIfNeeded()
        let route = Route(url: url)

        if route.param("presentation") == "sheet" {
            sheet = route
            return
        }

        sheet = nil
        history.open(session.destination(for: route)?.route ?? route)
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
    #if os(iOS)
    @Environment(\.dismiss) private var dismiss
    #endif

    var body: some View {
        Button("Close", systemImage: "xmark") {
            if path.wrappedValue.isEmpty {
                sheet.wrappedValue = nil
            } else {
                #if os(iOS)
                // A native pop keeps the compact split view on its detail column.
                dismiss()
                #else
                path.pop()
                #endif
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
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var sizeClass
    #endif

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
                // The compact split view already provides Back to the sidebar.
                if !history.canGoBack && (sizeClass != .compact || sheet.wrappedValue != nil) {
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
