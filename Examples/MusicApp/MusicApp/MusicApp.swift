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
    @State private var path = RoutePath()
    @State private var sheet: Routable?

    var body: some View {
        NavigationStack(path: $path) {
            AlbumListView(sheet: $sheet)
                .routesDestination(routes: routes, path: $path)
        }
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
        path = [AnyRoutable(route)]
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
