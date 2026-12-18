import Foundation
import os
import SwiftUI
import SwiftUIRoutes
import Testing

@MainActor
struct RouteEdgeCaseTests {
    @Test
    func fallbackReceivesTheRouteThatActuallyMissed() {
        final class Selection: Routable {
            let reads = OSAllocatedUnfairLock(initialState: 0)
            var route: Route {
                reads.withLock {
                    $0 += 1
                    return Route("/selection/\($0)")
                }
            }
        }
        let routes = Routes()
        var missing: Route?
        routes.registerFallback { route in
            missing = route
            return EmptyView()
        }

        let selection = Selection()
        _ = routes.view(selection)
        #expect(missing?.path == "/selection/1")
        #expect(selection.reads.withLock { $0 } == 1)
    }

    @Test
    func trailingSlashKeepsTheExactDestinationAndLegacyFallback() {
        let routes = Routes()
        var selected: [String] = []
        for path in ["/album", "/album/", "/archive"] {
            routes.register(path: path) { _ in
                selected.append(path)
                return EmptyView()
            }
        }
        _ = routes.view("/album/")
        _ = routes.view("/album/?view=list")
        _ = routes.view("/album")
        _ = routes.view("https://example.org/archive/")
        #expect(selected == ["/album/", "/album/", "/album", "/archive"])
    }

    @Test
    func escapedSlashInCustomHostCannotSelectAnotherExactPath() throws {
        let routes = Routes()
        routes.register(path: "/a/b/42") { _ in EmptyView() }
        routes.register(path: "/:name/:id") { _ in EmptyView() }
        let url = try #require(URL(string: "myapp://a%2Fb/42"))
        guard case let .path(pattern, route) = routes.resolver.resolve(url) else {
            Issue.record("The custom host should be one component")
            return
        }
        #expect(pattern == "/:name/:id")
        #expect(route.param("name") == "a/b")
        #expect(route.param("id") == "42")
    }

    @Test
    func trailingEncodedSlashIsData() {
        let route = Route(string: "/album/AC%2F")
        #expect(route.path == "/album/AC/")
        let routes = Routes()
        routes.register(path: "/album/:id") { _ in EmptyView() }
        guard case let .path(_, match) = routes.resolver.resolve(route) else {
            Issue.record("Expected an album match")
            return
        }
        #expect(match.param("id") == "AC/")
    }

    @Test
    func literalDataCannotIntroduceExtraParameters() {
        #expect(Route("/time/12:30").param("30") == nil)
        #expect(Route(string: "/album/AC%2F:presentation=sheet").param("presentation") == nil)
        #expect(Route("/album/:format=lossless").param("format") == "lossless")
    }

    @Test
    func slashBeforeCombiningMarkIsStillASeparator() {
        let routes = Routes()
        routes.register(path: "/album/:id") { _ in EmptyView() }
        guard case let .path(_, route) = routes.resolver.resolve("/album/%CC%81blue") else {
            Issue.record("A combining mark absorbed the slash")
            return
        }
        #expect(route.param("id") == "\u{301}blue")
    }

    @Test
    func malformedUTF8DoesNotOpenTheRoot() {
        let routes = Routes()
        routes.register(path: "/") { _ in EmptyView() }
        #expect(!routes.canOpen("/album/%FF"))
        #expect(Route(string: "/album/%FF").path == "/album/%FF")
    }

    @Test
    func indexedLookupAgreesWithOrderedSearch() {
        let patterns = [
            "/album/:id/live/end", "/album/:id/studio/end", "/album/:id/:kind/:track",
            "/:collection/42/live/:track", "/:collection/:id/:kind/end",
            "/:a/:b/:c/:d", "/album/42/live/end", "/album/:id", "/time/12:30"
        ]
        var paths = ["/album", "/album/42", "/time/12:30", "/missing", "/album/42/live"]
        for prefix in ["album", "artist", "time"] {
            for id in ["42", "7", "12:30"] {
                for kind in ["live", "studio", "other"] {
                    for track in ["end", "1"] {
                        paths.append("/\(prefix)/\(id)/\(kind)/\(track)")
                    }
                }
            }
        }
        for offset in patterns.indices {
            let order = Array(patterns[offset...] + patterns[..<offset])
            let routes = Routes()
            routes.register(paths: order) { _ in EmptyView() }
            for path in paths {
                let input = Route(path, ["id": "query"])
                let expected = orderedMatch(input, patterns: order)
                switch routes.resolver.resolve(input) {
                case let .path(pattern, route):
                    #expect(pattern == expected?.pattern, "Input \(path), order \(offset)")
                    #expect(route == expected?.route, "Input \(path), order \(offset)")
                case .value:
                    Issue.record("Unexpected type registration for \(path)")
                case nil:
                    #expect(expected == nil, "Missed \(path), order \(offset)")
                }
            }
        }
    }

    private func orderedMatch(_ input: Route, patterns: [String]) -> (pattern: String, route: Route)? {
        if patterns.contains(input.path) { return (input.path, input) }
        let values = input.path.split(separator: "/")
        search: for pattern in patterns {
            let segments = pattern.split(separator: "/")
            guard segments.count == values.count else { continue }
            var params = input.params
            for (segment, value) in zip(segments, values) {
                if segment.hasPrefix(":") {
                    let name = String(segment.dropFirst())
                    params[name] = input.param(name) ?? String(value)
                    params[String(segment)] = params[name]
                } else if segment != value {
                    continue search
                }
            }
            return (pattern, Route(input.path, params))
        }
        return nil
    }
}
