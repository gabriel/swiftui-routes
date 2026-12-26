import SwiftUI

public struct RouteStack<Content: View>: View {
    @State private var history = RouteHistory()

    let routes: Routes
    let content: Content

    public init(routes: Routes, content: () -> Content) {
        self.routes = routes
        self.content = content()
    }

    public var body: some View {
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
