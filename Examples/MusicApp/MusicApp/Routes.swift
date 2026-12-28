import SwiftUIRoutes

enum LibraryPane: String, CaseIterable, Routable {
    case albums, artists, years

    var route: Route { Route("/library/\(rawValue)") }

    var title: String {
        switch self {
        case .albums: "Albums"
        case .artists: "Artists"
        case .years: "Release Years"
        }
    }
}

extension RouteHistory {
    var libraryRoute: Route { path.last?.route ?? LibraryPane.albums.route }

    func open(_ route: Route) {
        guard libraryRoute != route else { return }
        path.push(route)
    }
}

@MainActor
let routes: Routes = {
    let routes = Routes()

    for pane in LibraryPane.allCases {
        routes.register(path: pane.route.path) { _ in
            AlbumListView(pane: pane)
        }
    }

    routes.register(path: "/album/:id") { route in
        if let id = route.param("id"), let album = AlbumStore.album(id: id) {
            AlbumDetailView(album: album)
        } else {
            AlbumUnavailableView(id: route.param("id") ?? route.path)
        }
    }

    routes.register(type: Album.self) { album in
        AlbumDetailView(album: album)
    }

    return routes
}()
