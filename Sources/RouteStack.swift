import SwiftUI

public struct RouteStack<Content: View>: View {
    @State private var localHistory = RouteHistory()
    private var suppliedHistory: RouteHistory?

    let routes: Routes
    let content: Content

    public init(routes: Routes, content: () -> Content) {
        self.routes = routes
        self.content = content()
    }

    /// Use a caller-owned history, for example one restored from a snapshot.
    public init(routes: Routes, history: RouteHistory, content: () -> Content) {
        self.init(routes: routes, content: content)
        suppliedHistory = history
    }

    public var body: some View {
        @Bindable var history = suppliedHistory ?? localHistory
        NavigationStack(path: $history.path) {
            content
                .routesDestination(routes: routes, path: $history.path)
        }
        .environment(history)
    }
}

#Preview {
    RouteStack(routes: previewRoutes) {
        Text("Root View")
    }
}
