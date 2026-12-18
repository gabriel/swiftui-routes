import Foundation
import SwiftUI
import SwiftUIRoutes
import Testing

@MainActor
struct RouteResolverTests {
    @Test
    func snapshotResolvesOffMainActorWithoutBuildingViews() async throws {
        let routes = Routes()
        var builds = 0
        routes.register(path: "/album/:id") { _ in
            builds += 1
            return EmptyView()
        }
        let snapshot = routes.resolver
        routes.register(path: "/album/featured") { _ in
            builds += 1
            return EmptyView()
        }

        let match = await Task.detached {
            snapshot.resolve("myapp://album/featured?tab=tracks")
        }.value
        guard case let .path(pattern, route) = match else {
            Issue.record("The snapshot should match the original pattern")
            return
        }
        #expect(pattern == "/album/:id")
        #expect(route.param("id") == "featured")
        #expect(route.param("tab") == "tracks")
        guard case let .path(current, _) = routes.resolver.resolve("/album/featured") else {
            Issue.record("The live registry should match the new exact path")
            return
        }
        #expect(current == "/album/featured")
        #expect(routes.canOpen("/album/42"))
        #expect(builds == 0)
    }

    @Test
    func overlappingBucketsKeepGlobalRegistrationOrder() {
        let patterns = ["/:a/:b/:c", "/:a/songs/new", "/artist/:b/:c", "/artist/:b/new"]
        for first in patterns {
            let routes = Routes()
            var selected: [String] = []
            routes.register(paths: ["/artist/:id", "/artist/albums/:id", "/:a/other/new"]) { _ in
                Issue.record("A different segment count or middle literal matched")
                return EmptyView()
            }
            routes.register(paths: [first] + patterns) { _ in
                selected.append("other")
                return EmptyView()
            }
            routes.register(path: first) { _ in
                selected.append("replacement")
                return EmptyView()
            }
            _ = routes.view("/artist/songs/new")
            #expect(selected == ["replacement"])
        }
    }

    @Test
    func missingRouteUsesOnlyTheLatestFallback() {
        let routes = Routes()
        var misses: [Route] = []
        routes.registerFallback { _ in
            Issue.record("The replaced fallback was used")
            return EmptyView()
        }
        routes.registerFallback { route in
            misses.append(route)
            return EmptyView()
        }
        routes.register(path: "/album/:id") { _ in EmptyView() }
        #expect(!routes.canOpen("/missing?tab=one"))
        #expect(routes.resolver.resolve("/missing") == nil)
        #expect(misses.isEmpty)
        _ = routes.view("/album/42")
        _ = routes.view(AnyRoutable("/missing?tab=one"))
        #expect(misses == [Route("/missing", ["tab": "one"])])
    }

    @Test
    func explicitTypesAndWrappedPayloadsResolveWithoutRendering() {
        struct Album: Routable {
            var route: Route { "/album/1" }
        }
        let routes = Routes()
        let item = AnyRoutable(Album())
        #expect(!routes.canOpen(item))
        routes.register(type: Album.self) { _ in
            Issue.record("Preflight should not invoke the builder")
            return EmptyView()
        }
        #expect(routes.canOpen(item))
        guard case .value(let payload) = routes.resolver.resolve(item) else {
            Issue.record("Expected the registered type")
            return
        }
        #expect(payload is Album)
    }

    @Test
    func originalUnconstrainedTypeRegistrationStillWorks() {
        let routes = Routes()
        var received: Int?
        routes.register(type: Int.self) { value in
            received = value
            return EmptyView()
        }
        _ = routes.view(registeredValue: 42)
        #expect(received == 42)
    }
}
