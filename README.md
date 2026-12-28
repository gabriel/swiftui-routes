# 🧭 SwiftUI Routes

SwiftUI Routes is a library to register routes using values or URLs and optional helpers to navigate to them via SwiftUI. No weird abstractions, just route definitions and view helpers.

## 🎵 Routes in action

[MusicApp](Examples/MusicApp) uses [SettingsUI](https://github.com/gabriel/swift-settings-ui) for its Mac sidebar and grouped forms. Try the [searchable sidebar](Examples/MusicApp/README.md#browse-the-library) on macOS 15+ or iOS 18+. Its selections share the same Back and Forward history as album links. Opening `myapp://album/sunrise-drive` pushes the album onto the navigation stack. Add `?presentation=sheet` and the [app's deep link handler](Examples/MusicApp/MusicApp/MusicApp.swift) presents the same [registered destination](Examples/MusicApp/MusicApp/Routes.swift) in a sheet.

| Album library | Push onto the stack | Present a sheet |
| :---: | :---: | :---: |
| <img src="docs/media/albums.png" width="225" alt="MusicApp library with four albums and quick actions"> | <img src="docs/media/push.gif" width="225" alt="Sunrise Drive slides in over the library with a back button"> | <img src="docs/media/sheet.gif" width="225" alt="Sunrise Drive slides up in a sheet above the library"> |
| [Xcode project](Examples/MusicApp/MusicApp.xcodeproj) | [Watch push (MP4)](docs/media/push.mp4) | [Watch sheet (MP4)](docs/media/sheet.mp4) |

## ✨ Features

- 🎯 **Flexible Navigation**: Works seamlessly with custom navigation frameworks or presenters, or Apple's `NavigationStack` and sheets
- 🎨 **Simple & Declarative**: Centralized route registration with minimal boilerplate
- 🔒 **Type-Safe Routing**: Navigate using strings (`"/album/123"`) or strongly-typed values (`Album(id: "123")`)
- 📦 **Multi-Package Support**: Register and share a single `Routes` instance across SPM packages
- 🔗 **Deep Linking Ready**: Built-in URL parsing and route matching for deep link handling
- 📈 **Scalable Architecture**: Clean separation of concerns that grows with your project

## 📝 Register

Create the registry once in `Routes.swift` and share it across your navigation stacks and sheets. Register destinations by path or type. A path can capture parameters such as `id`.

```swift
import SwiftUIRoutes

@MainActor
let routes: Routes = {
    let routes = Routes()
    routes.register(path: "/album/:id") { route in
        if let id = route.param("id") {
            AlbumView(id: id)
        }
    }

    routes.register(type: Album.self) { album in
        AlbumDetailView(album: album)
    }
    return routes
}()
```

- 🛤️ Path registrations use URL-style patterns. The closure receives a `Route` so you can pull out parameters or query items with `route.param(_:)` or `route.params`. Exact paths take precedence over patterns. For exact paths, a request for `/album/` tries `/album/` first and then `/album`. A percent-encoded slash stays inside its path component. Re-registering a path or pattern replaces its builder. A query item with the same name as a path parameter overrides the captured value for both `id` and `:id` lookups.
- 🏷️ Type registrations work with any `Routable`. An explicit type registration takes precedence over path matching, including for `String`, `URL`, and `Route`. An `AnyRoutable` uses its own type registration when present, then the wrapped type. Without a type registration, the router resolves the value’s route by path.

```swift
struct Album: Routable {
    var id: String

    var route: Route { Route("/album/\(id)") }
}
```

## Checking and resolving destinations

Use `routes.canOpen(url)` to check a link without creating a view. To inspect a match, copy `routes.resolver` on the main actor. This sendable snapshot contains the matching rules and can run off the main actor. Capture a new snapshot to see later registrations.

```swift
let resolver = routes.resolver
if case let .path(pattern, route) = resolver.resolve("/album/42?tab=tracks") {
    print(pattern, route.param("id") ?? "") // /album/:id 42
}
```

When multiple patterns match, the first registered pattern wins. Replacing its builder preserves that order. For an explicit type registration that accepts a value outside `Routable`, use `routes.view(registeredValue: value)`. It returns `nil` when the type has no builder.

Register a fallback to customize the screen for unmatched routes. The fallback leaves `canOpen` false for those inputs. The default screen shows a short message in release builds and includes the requested path and registration count in debug builds.

```swift
routes.registerFallback { _ in
    Text("This page is unavailable.")
}
```

## 📱 Requirements

- iOS 17+, macOS 15+, tvOS 18+, watchOS 11+, visionOS 2+
- Swift 6.0+

## 📦 Installation

### Swift Package Manager

```swift
dependencies: [
    .package(url: "https://github.com/gabriel/swiftui-routes", from: "0.4.0")
]

.target(
    dependencies: [
        .product(name: "SwiftUIRoutes", package: "swiftui-routes"),
    ]
)
```

## 🔗 Deep Linking

All the routes that are defined by URL paths, can be used to support deep linking.
Handle deep links by converting incoming URLs to routes and pushing them onto the navigation path. Use `onOpenURL(perform:)` and create a `Route` from the URL:

```swift
struct AppScene: App {
    @State private var path = RoutePath()
    @State private var sheet: Routable?

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $path) {
                HomeView()
                    .routesDestination(routes: routes, path: $path)
            }
            .routeSheet(routes: routes, item: $sheet)
            .onOpenURL(perform: handleDeepLink(_:))
        }
    }

    private func handleDeepLink(_ url: URL) {
        let route = Route(url: url)

        // Check for sheet presentation parameter
        if route.param("presentation") == "sheet" {
            sheet = route
            return
        }

        // Push onto the navigation stack
        sheet = nil
        path.push(route)
    }
}
```

The `Route(url:)` initializer extracts the path and query parameters from the URL, matching them against your registered patterns:

- 🎵 `myapp://album/123` → matches `/album/:id` with `id=123`
- 📄 `myapp://album/123?presentation=sheet` → same route but presented as a sheet via the `presentation` parameter
- 🌐 `myapp://album/featured?lang=en` → matches `/album/:id` with `id=featured` and query param `lang=en`

## 👁️ View from a Route

Use `Routes.view(_:)` to render a destination directly from a registered path or type, if you don't want to use NavigationStack or have a custom setup.

*This is another way of saying, when routes are defined you can use them anywhere, including your own app.*

```swift
struct MyRouteViews: View {
    var body: some View {
        VStack(spacing: 16) {
            routes.view("/album/123")
            routes.view(Album(id: "featured"))
        }
    }
}
```

## 🚀 NavigationStack

**Using View helpers and Environment values are optional and might not be useful in your projects.**

You can attach your routes to a `NavigationStack` by keeping a `RoutePath` binding. The modifier installs every registered destination and exposes the binding through `EnvironmentValues.routePath`. Define `routesDestination` on the root view.

```swift
struct AppScene: View {
    @State private var path = RoutePath()

    var body: some View {
        NavigationStack(path: $path) {
            HomeView()
                .routesDestination(routes: routes, path: $path)
        }
    }    
}
```

Views can access the routePath from the environment (view hierarchy) and can push routes directly or use the provided view modifiers.

```swift
struct HomeView: View {
    @Environment(\.routePath) private var path

    var body: some View {
        VStack {
            Button("Album (123)") {
                path.push("/album/123")
            }

            Button("Featured Album") {
                path.push(Album(id: "featured"))
            }

            Text("Tap to open Latest")
                .push(Album(id: "123"), style: .tap)
        }
    }
}
```

The `push(_:style:)` modifier wraps any view in a navigation trigger while still using the same registrations.

### Back and Forward

Each `RouteStack` exposes its own `RouteHistory` to the root and pushed destinations. The current `path` is the back stack. Native Back, swipe gestures and `routePath.pop()` save the removed destinations for Forward, including their original typed values. Pushing a new destination or replacing the stack with a different branch clears Forward.

```swift
struct HistoryButtons: View {
    @Environment(RouteHistory.self) private var history

    var body: some View {
        HStack {
            Button("Back", action: history.goBack)
                .disabled(!history.canGoBack)
            Button("Forward", action: history.goForward)
                .disabled(!history.canGoForward)
        }
    }
}
```

To own the history, pass it to `RouteStack(routes: routes, history: history)`. For a custom `NavigationStack`, pass `$history.path` to both `NavigationStack` and `routesDestination`, then apply `.environment(history)` to the stack. Each stacked sheet gets a separate history that ends when the sheet closes.

### Remembering screen state

Keep the information needed to open a destination in its `Route`, such as an album ID or a tab named in a deep link. Use `@RouteStorage` for small, JSON-encodable choices that belong to one visit. Two visits to the same album can have different sort orders without changing the route, its hash or the URL.

```swift
struct RecommendationOrder: View {
    @RouteStorage("sortOrder") private var order = "album"

    var body: some View {
        Picker("Sort by", selection: $order) {
            Text("Album").tag("album")
            Text("Artist").tag("artist")
            Text("Year").tag("year")
        }
    }
}
```

Use distinct keys within a screen. Each push gets fresh storage. Back and Forward reuse the original storage, including at the root. Starting a new branch drops the abandoned visits and their values. Outside a history, the property behaves like local `@State`. Ordinary `@State` stays local to the view, and edits to shared data belong in your model store.

### Remembering scroll position

Apply `.routeScrollPosition()` to a vertical SwiftUI `ScrollView` and mark each row with `.routeScrollTarget(id:)`. Use a stable string ID that is unique in that scroll view and survives relaunches. A model ID works even when the row moves to a different index.

```swift
ScrollView {
    VStack {
        ForEach(albums) { album in
            Text(album.title)
                .push(album)
                .routeScrollTarget(id: album.id)
        }
    }
}
.routeScrollPosition()
```

When scrolling stops, the visit remembers the first visible marked row and how much of it is above the top edge. If a quarter of an album row is clipped, Back and Forward restore it a quarter of the way through, even after other albums move or the text grows. Saving the history snapshot preserves this across restarts. A gap above the row keeps its size in points.

The saved distance from the top is a fallback for missing items, unmarked content and older snapshots. Give each scroll view on the same screen a distinct storage key, such as `.routeScrollPosition("recommendations")`. The default is `"scrollPosition"`.

In a `LazyVStack`, apply `.routeScrollTarget(id:)` last on each direct child. This lets SwiftUI locate a saved row outside the initial layout. The modifier retries the lookup as more content loads.

These modifiers require iOS 18+, macOS 15+, tvOS 18+, watchOS 11+ or visionOS 2+. Use a `ScrollView`. On iOS, `Form` and `List` use different scrolling behavior.

### Restoring after a restart

Persistence is opt-in. Save `history.snapshot` when it changes so both navigation and screen edits are covered. It contains the root values, current path and Forward destinations, including route parameters and each visit’s stored values. Choose storage appropriate for that data and avoid putting secrets in routes or snapshots.

```swift
struct LibraryWindow: View {
    @State private var history: RouteHistory

    init(saved: Data?) {
        let snapshot = saved.flatMap { try? JSONDecoder().decode(RouteHistory.Snapshot.self, from: $0) }
        _history = State(initialValue: snapshot.map { RouteHistory(snapshot: $0) } ?? RouteHistory())
    }

    var body: some View {
        RouteStack(routes: routes, history: history) {
            HomeView()
        }
        .onChange(of: history.snapshot) { _, snapshot in
            if let data = try? JSONEncoder().encode(snapshot) {
                UserDefaults.standard.set(data, forKey: "library.v1")
            }
        }
    }
}
```

For this single-window example, pass `UserDefaults.standard.data(forKey: "library.v1")` as `saved`. Restoring uses the saved `Route` values by default, so register matching paths. Live model objects aren't serialized. For typed destinations, supply a resolver to rebuild each value from current data. This example also uses the registered `/album/:id` pattern to extract the ID. Returning `nil` stops at the last reachable destination and drops everything after it.

```swift
let history = RouteHistory(snapshot: snapshot) { route in
    guard case let .path(_, match) = routes.resolver.resolve(route),
          let id = match.param("id") else { return nil }
    return AlbumStore.album(id: id)
}
```

[MusicApp](Examples/MusicApp/MusicApp/MusicApp.swift) shows how to keep windows independent, restore a library after quitting and handle a deep link on launch.

## 📄 Sheets

**Using View helpers and Environment values are optional and might not be useful in your projects.**

Define a sheet binding and use `routeSheet`. If `stacked` is `true`, it will wrap the route view in another NavigationStack in case those views also push or pop.

```swift
struct HomeView: View {
    @State private var sheet: Routable?
    
    let album: Album

    var body: some View {
        VStack {
            Button("Open Album") {
                sheet = album
            }
        }
        // If stacked is true will wrap in a new NavigationStack configured with these routes
        .routeSheet(routes: routes, item: $sheet, stacked: true) 
    }
}
```

Inside a presented destination, `@Environment(\.routeSheet)` gives you the binding for the nearest route sheet. Set `routeSheet.wrappedValue = nil` to close the whole sheet. Use `routePath.pop()` to go back one level inside a stacked sheet. [MusicApp](Examples/MusicApp/MusicApp/MusicApp.swift) uses both so Close also works at the root of a macOS navigation stack.

## 📦 Multiple Packages

Share a single `Routes` instance across packages without creating cyclical dependencies by letting each package contribute its own registrations. The app owns the `Routes` instance and passes it to package-level helpers that fill in the routes it knows about. Create a `public func register(routes: Routes)` method in each package.

```swift
import PackageA
import PackageB
import SwiftUI
import SwiftUIRoutes

@MainActor
let routes: Routes = {
    let routes = Routes()
    PackageA.register(routes: routes)
    PackageB.register(routes: routes)
    return routes
}()
```

In PackageC:

```swift
import SwiftUI
import SwiftUIRoutes

public struct ExampleView: View {
    let routes: Routes
    @State private var path = RoutePath()

    public var body: some View {
        NavigationStack(path: $path) {
            List {
                Button("A view in PackageA") {
                    path.push(path: "/a/1", params: ["text": "Hello!"])
                }

                Button("A view in PackageB") {
                    path.push(path: "/b/2", params: ["systemName": "heart"])
                }
            }
            .routesDestination(routes: routes, path: $path)
        }
    }
}
```

Each package exposes a simple `register(routes:)` entry point so it never needs to import another package’s views.

In PackageA:

```swift
import SwiftUI
import SwiftUIRoutes

@MainActor
public func register(routes: Routes) {
    routes.register(path: "/a/:id") { url in
        Text(url.params["text"] ?? "")
    }
}
```

In PackageB:

```swift
import SwiftUI
import SwiftUIRoutes

@MainActor
public func register(routes: Routes) {
    routes.register(path: "/b/:id") { url in
        Image(systemName: url.params["systemName"] ?? "heart.fill")
    }
}
```

This keeps navigation declarative and avoids mutual dependencies between packages because the shared `Routes` instance lives in the root target while features register themselves.

## Running the tests

[GitHub Actions](.github/workflows/ci.yml) runs the full suite on macOS and iOS for every pull request and push to `main`. To reproduce the checks with the Xcode versions listed in the workflow, run these commands from the package root.

```sh
swift test --force-resolved-versions

xcodebuild test -scheme SwiftUIRoutes \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.0' \
  -parallel-testing-enabled NO -onlyUsePackageVersionsFromResolvedFile
```

The package tests host live SwiftUI views to exercise push, pop, and both kinds of sheet. [MusicApp UI tests](Examples/MusicApp/README.md) also exercise album selection, independent sheet navigation and restoration across process restarts.

The iOS snapshot filenames include the simulator name and OS version. The local command uses an `iPhone 17` on iOS 26.0. GitHub hosts iOS 26.0.1, so the workflow temporarily links its patch-specific filenames to the same 26.0 images. Keep parallel testing off to avoid renamed simulator clones. Snapshot recording is disabled. When a comparison fails, download the macOS images or the iOS test result bundle from the workflow run to inspect the difference.
