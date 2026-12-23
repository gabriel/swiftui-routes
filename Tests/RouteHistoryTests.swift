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
            var route: Route { Route("/album/42") }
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
}
