import Foundation
import os
import SwiftUI
import SwiftUIRoutes
import Testing

@MainActor
struct RouteResolutionTests {
    @Test
    func registeredAliasesReceiveDecodedParameters() throws {
        let routes = Routes()
        var received: [Route] = []
        routes.register(paths: ["/album/:id/track/:track", "/record/:id/track/:track"]) { route in
            received.append(route)
            return EmptyView()
        }

        for prefix in ["album", "record"] {
            let url = try #require(URL(string: "music://\(prefix)/42/track/2?title=Tea%20%26%20Cake&preview"))
            _ = routes.view(url)
        }

        #expect(received.map(\.path) == ["/album/42/track/2", "/record/42/track/2"])
        for route in received {
            #expect(route.param("id") == "42")
            #expect(route.param(":track") == "2")
            #expect(route.param("title") == "Tea & Cake")
            #expect(route.param("preview") == "")
        }
    }

    @Test
    func exactPathWinsAndDifferentSegmentCountsDoNotMatch() {
        let routes = Routes()
        var destinations: [String] = []
        routes.register(path: "/album/:id") { _ in
            destinations.append("album")
            return EmptyView()
        }
        routes.register(path: "/album/featured") { _ in
            destinations.append("featured")
            return EmptyView()
        }

        for path in ["/album", "/artist/42", "/album/42/extra", "/album/featured", "/album/42"] {
            _ = routes.view(path)
        }
        #expect(destinations == ["featured", "album"])
    }

    @Test
    func stringAndURLReachTheSameDestination() throws {
        let routes = Routes()
        var received: [Route] = []
        routes.register(path: "/album/42") { route in
            received.append(route)
            return EmptyView()
        }
        let link = "/album/42?mode=preview"
        let url = try #require(URL(string: link))
        _ = routes.view(url)
        let expected = Route("/album/42", ["mode": "preview"])
        #expect(received == [expected])

        _ = routes.view(link)
        #expect(received == [expected, expected])
    }

    @Test
    func collidingQueryAndPathParameterHaveConsistentAliases() throws {
        let routes = Routes()
        var received: Route?
        routes.register(path: "/album/:id") { route in
            received = route
            return EmptyView()
        }
        let url = try #require(URL(string: "/album/42?id=99"))
        _ = routes.view(url)
        let route = try #require(received)
        #expect(route.param("id") == "99")
        #expect(route.param(":id") == "99")
        #expect(route.params == ["id": "99", ":id": "99"])
    }

    @Test
    func percentEncodedSlashStaysInOnePathParameter() throws {
        let routes = Routes()
        var id: String?
        routes.register(path: "/artist/:id") { route in
            id = route.param("id")
            return EmptyView()
        }
        let url = try #require(URL(string: "/artist/AC%2FDC"))
        _ = routes.view(url)
        #expect(id == "AC/DC")
    }

    @Test
    func encodedSlashKeepsItsBoundaryThroughSerializationAndDispatch() throws {
        let routes = Routes()
        var matches: [String] = []
        routes.register(path: "/artist/AC/DC") { _ in
            matches.append("exact")
            return EmptyView()
        }
        routes.register(path: "/artist/:name") { route in
            matches.append(route.param("name") ?? "")
            return EmptyView()
        }

        for link in ["music://artist/AC%2fDC", "/artist/AC%252FDC", "/artist/AC/DC"] {
            let encoded = try JSONEncoder().encode(Route(string: link))
            let restored = try JSONDecoder().decode(Route.self, from: encoded)
            _ = routes.view(restored)
        }
        #expect(matches == ["AC/DC", "AC%2FDC", "exact"])
    }

    @Test
    func registrationsForBuiltInTypesAreReachable() throws {
        let routes = Routes()
        var matches: [String] = []
        routes.register(path: "/home") { _ in
            matches.append("path")
            return EmptyView()
        }
        routes.register(type: String.self) { _ in
            matches.append("string")
            return EmptyView()
        }
        routes.register(type: URL.self) { _ in
            matches.append("url")
            return EmptyView()
        }
        routes.register(type: Route.self) { _ in
            matches.append("route")
            return EmptyView()
        }

        _ = routes.view("/home")
        _ = routes.view(try #require(URL(string: "/home")))
        _ = routes.view(AnyRoutable(Route("/home")))

        routes.register(type: AnyRoutable.self) { _ in
            matches.append("wrapper")
            return EmptyView()
        }
        _ = routes.view(AnyRoutable("/home"))
        #expect(matches == ["string", "url", "route", "wrapper"])
    }

    @Test
    func registeringTheSamePatternReplacesTheOriginalBuilder() {
        let routes = Routes()
        var destinations: [String] = []
        for label in ["original", "replacement"] {
            routes.register(paths: ["/home", "/album/:id"]) { _ in
                destinations.append(label)
                return EmptyView()
            }
        }
        _ = routes.view("/home")
        #expect(destinations == ["replacement"])
        _ = routes.view("/album/42")
        #expect(destinations == ["replacement", "replacement"])
    }

    @Test
    func literalColonHasExactPathPrecedence() {
        let routes = Routes()
        var destinations: [String] = []
        routes.register(path: "/time/:value") { _ in
            destinations.append("pattern")
            return EmptyView()
        }
        routes.register(path: "/time/12:30") { _ in
            destinations.append("exact")
            return EmptyView()
        }
        _ = routes.view("/time/12:30")
        #expect(destinations == ["exact"])
    }

    @Test
    func typedPayloadSurvivesErasureAndBindingPushPop() throws {
        struct Album: Routable {
            let title: String
            var route: Route { "/album/42" }
        }
        let routes = Routes()
        var titles: [String] = []
        routes.register(type: Album.self) { album in
            titles.append(album.title)
            return EmptyView()
        }

        var path = RoutePath()
        let binding = Binding(get: { path }, set: { path = $0 })
        binding.push(path: "/home", params: ["tab": "library"])
        binding.push(AnyRoutable(AnyRoutable(Album(title: "Blue"))))
        let last = try #require(path.last)
        _ = routes.view(last)
        #expect(titles == ["Blue"])

        binding.pop()
        #expect(path.map(\.route) == [Route("/home", ["tab": "library"])])
        binding.pop()
        binding.pop()
        #expect(path.isEmpty)
    }

    @Test
    func navigationIdentityIsStableAfterThePayloadChanges() {
        final class Selection: Routable {
            let albumID = OSAllocatedUnfairLock(initialState: "42")

            var route: Route {
                albumID.withLock { Route("/album/\($0)") }
            }
        }

        let selection = Selection()
        let item = AnyRoutable(selection)
        let entries = [item: "original"]
        let originalID = item.id
        selection.albumID.withLock { $0 = "99" }

        #expect(item.id == originalID)
        #expect(entries[AnyRoutable(originalID)] == "original")
        #expect(entries[item] == "original")
    }

    @Test
    func httpsSchemeIsCaseInsensitiveForSingleLabelHosts() throws {
        let lower = try #require(URL(string: "https://localhost/album/42"))
        let upper = try #require(URL(string: "HTTPS://localhost/album/42"))
        let expected = Route("/album/42")
        #expect(lower.route == expected)
        #expect(upper.route == expected)
    }
}
