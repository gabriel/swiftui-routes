import SwiftUI
import SwiftUIRoutes

@main
struct MusicApp: App {
    var body: some Scene {
        WindowGroup {
            LibraryView()
        }
        #if os(macOS)
        .defaultSize(width: 600, height: 680)
        #endif
    }
}

private struct LibraryView: View {
    @State private var history = RouteHistory()
    @State private var sheet: Routable?

    var body: some View {
        NavigationStack(path: $history.path) {
            AlbumListView(sheet: $sheet)
                .routesDestination(routes: routes, path: $history.path)
        }
        .environment(history)
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 420)
        #endif
        .routeSheet(routes: routes, item: $sheet, stacked: true)
        .onOpenURL(perform: handleDeepLink(_:))
    }

    private func handleDeepLink(_ url: URL) {
        let route = Route(url: url)

        if route.param("presentation") == "sheet" {
            sheet = route
            return
        }

        sheet = nil
        if history.path.last?.route != route {
            history.path.push(route)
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
            CloseAlbumButton()
        }
        .padding(32)
        .historyToolbar()
    }
}

struct CloseAlbumButton: View {
    @Environment(\.routePath) private var path
    @Environment(\.routeSheet) private var sheet

    var body: some View {
        Button("Close") {
            if path.wrappedValue.isEmpty {
                sheet.wrappedValue = nil
            } else {
                path.pop()
            }
        }
        .buttonStyle(.borderedProminent)
    }
}

extension View {
    func historyToolbar() -> some View {
        modifier(HistoryToolbar())
    }
}

private struct HistoryToolbar: ViewModifier {
    @Environment(RouteHistory.self) private var history

    func body(content: Content) -> some View {
        content
            #if os(macOS)
            .navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItemGroup(placement: .navigation) {
                    backButton.keyboardShortcut("[")
                    forwardButton.keyboardShortcut("]")
                }
            }
            #else
            // Keep the native Back button, its history menu and the swipe gesture.
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    if !history.canGoBack {
                        backButton
                    }
                    forwardButton
                }
            }
            #endif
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
