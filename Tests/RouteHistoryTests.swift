import Foundation
import SwiftUIRoutes
import Testing

@MainActor
struct RouteHistoryTests {
    @Test
    func boundariesAndBranching() {
        let history = RouteHistory()
        history.goBack()
        history.goForward()
        #expect(history.path.isEmpty)
        #expect(!history.canGoBack)
        #expect(!history.canGoForward)

        history.path.push("/a")
        history.path.push("/b")
        history.goBack()
        #expect(history.canGoBack)
        #expect(history.canGoForward)
        history.path.push("/c")
        #expect(!history.canGoForward)
        history.goForward()
        #expect(history.path.map(\.route) == [Route("/a"), Route("/c")])
    }

    @Test
    func nativeMultiPopRestoresTypedValuesAndRepeatedRoutesInOrder() {
        struct Album: Routable {
            let title: String
            var route: Route {
                Route("/album/42")
            }
        }
        let original = [
            AnyRoutable(Album(title: "First")),
            AnyRoutable("/other"),
            AnyRoutable(Album(title: "Last"))
        ]
        let history = RouteHistory(path: original)
        history.path.pop()
        history.path = []
        #expect(!history.canGoBack)
        #expect(history.canGoForward)

        history.goForward()
        #expect((history.path.last?.base as? Album)?.title == "First")
        history.goForward()
        #expect(history.path.last?.route == Route("/other"))
        history.goForward()
        #expect(history.path == original)
        #expect((history.path.last?.base as? Album)?.title == "Last")
        #expect(!history.canGoForward)
    }

    @Test
    func equalWritesKeepForwardButReplacementClearsIt() {
        let history = RouteHistory(path: [AnyRoutable("/a"), AnyRoutable("/b"), AnyRoutable("/c")])
        history.goBack()
        history.path = [AnyRoutable("/a"), AnyRoutable("/b")]
        #expect(history.canGoForward)
        history.path = [AnyRoutable("/different")]
        #expect(!history.canGoForward)
        history.goBack()
        history.goForward()
        #expect(history.path == [AnyRoutable("/different")])
    }

    @Test
    func snapshotRestoresBothDirectionsWithoutEncodingLiveModels() throws {
        struct Album: Routable {
            let id: String
            let title: String
            var route: Route {
                Route("/album/\(id)", ["id": id])
            }
        }

        let history = RouteHistory()
        history.path.push(Album(id: "42", title: "Old title"))
        history.path.push(Route(string: "/artist/AC%2FDC?tab=albums"))
        history.path.push("/end")
        history.path.removeLast(2)
        let data = try JSONEncoder().encode(history.snapshot)
        let snapshot = try JSONDecoder().decode(RouteHistory.Snapshot.self, from: data)
        #expect(snapshot == history.snapshot)

        let restored = RouteHistory(snapshot: snapshot) { route in
            if let id = route.param("id") {
                return Album(id: id, title: "New title")
            }
            return route
        }
        #expect((restored.path.last?.base as? Album)?.title == "New title")
        #expect(restored.canGoBack)
        #expect(restored.canGoForward)

        restored.goForward()
        #expect(restored.path.last?.route == Route(string: "/artist/AC%2FDC?tab=albums"))
        restored.goForward()
        #expect(restored.path.last?.route == Route("/end"))
        #expect(!restored.canGoForward)
        #expect(history.snapshot == snapshot)
    }

    @Test
    func restoringAtRootKeepsForwardUntilANewBranchIsSaved() {
        let history = RouteHistory(path: [AnyRoutable("/a"), AnyRoutable("/b")])
        history.path = []
        let restored = RouteHistory(snapshot: history.snapshot)
        #expect(!restored.canGoBack)
        restored.goForward()
        #expect(restored.path == [AnyRoutable("/a")])
        #expect(restored.canGoForward)
        restored.path.push("/new")
        let relaunched = RouteHistory(snapshot: restored.snapshot)
        #expect(!relaunched.canGoForward)
        #expect(relaunched.path.map(\.route) == [Route("/a"), Route("/new")])
    }

    @Test
    func missingDestinationDropsOnlyTheUnreachableSuffix() {
        let history = RouteHistory()
        for path in ["/a", "/removed", "/c", "/d"] {
            history.path.push(path)
        }
        history.goBack()
        let current = RouteHistory(snapshot: history.snapshot) { $0.path == "/removed" ? nil : $0 }
        #expect(current.path == [AnyRoutable("/a")])
        #expect(!current.canGoForward)

        history.path = []
        let root = RouteHistory(snapshot: history.snapshot) { $0.path == "/removed" ? nil : $0 }
        root.goForward()
        #expect(root.path == [AnyRoutable("/a")])
        #expect(!root.canGoForward)
    }
}
