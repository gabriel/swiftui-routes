import SwiftUI

@MainActor
public final class Routes {
    private var objects: [ObjectIdentifier: (Any) -> AnyView] = [:]
    private var paths: [String: (Route) -> AnyView] = [:]
    private var fallback: ((Route) -> AnyView)?

    /// Copy this value to resolve routes off the main actor without retaining view builders.
    public private(set) var resolver = RouteResolver()

    public init() {}

    public func register<T>(type: T.Type, _ build: @escaping (T) -> some View) {
        let id = ObjectIdentifier(type)
        objects[id] = { value in
            guard let typed = value as? T else { return AnyView(Text("SwiftUIRoutes: Type mismatch")) }
            return AnyView(build(typed))
        }
        resolver.register(type: id)
    }

    public func register(path: String, @ViewBuilder _ build: @escaping (Route) -> some View) {
        let builder: (Route) -> AnyView = { AnyView(build($0)) }
        // Replacing a builder keeps the pattern's original position in the resolver.
        if paths.updateValue(builder, forKey: path) == nil {
            resolver.register(path: path)
        }
    }

    public func register(paths: [String], @ViewBuilder _ build: @escaping (Route) -> some View) {
        for path in paths {
            register(path: path, build)
        }
    }

    /// Customize the destination for unmatched routes. This does not affect canOpen.
    public func registerFallback(@ViewBuilder _ build: @escaping (Route) -> some View) {
        fallback = { AnyView(build($0)) }
    }

    public func canOpen(_ value: any Routable) -> Bool {
        resolver.resolve(value) != nil
    }

    /// Look up an explicit type registration, including values that do not conform to Routable.
    public func view(registeredValue value: Any) -> AnyView? {
        objects[ObjectIdentifier(type(of: value))]?(value)
    }

    @ViewBuilder
    public func view(_ routable: Routable) -> some View {
        switch resolver.resolution(for: routable) {
        case .matched(.value(let value)):
            view(registeredValue: value)
        case .matched(.path(let pattern, let route)):
            paths[pattern]?(route)
        case .missing(let route):
            if let fallback {
                fallback(route)
            } else {
                Text("Destination unavailable")
                #if DEBUG
                Text("No destination registered for \(route.path) (\(paths.count) paths)")
                #endif
            }
        }
    }
}
