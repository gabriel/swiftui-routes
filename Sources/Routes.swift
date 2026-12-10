import SwiftUI

@MainActor
public final class Routes {
    private var objects: [ObjectIdentifier: (any Routable) -> AnyView] = [:]
    private var exactPaths: [String: (Route) -> AnyView] = [:]
    private var parameterizedPaths: [ParameterizedPath] = []

    public init() {}

    public func register<T: Routable>(type: T.Type, _ build: @escaping (T) -> some View) {
        objects[ObjectIdentifier(type)] = { value in
            guard let typed = value as? T else { return AnyView(Text("SwiftUIRoutes: Type mismatch")) }
            return AnyView(build(typed))
        }
    }

    public func register(path: String, @ViewBuilder _ build: @escaping (Route) -> some View) {
        let builder: (Route) -> AnyView = { AnyView(build($0)) }
        guard let pattern = ParameterizedPath(pattern: path, builder: builder) else {
            exactPaths[path] = builder
            return
        }
        if let index = parameterizedPaths.firstIndex(where: { $0.pattern == path }) {
            parameterizedPaths[index] = pattern
        } else {
            parameterizedPaths.append(pattern)
        }
    }

    public func register(paths: [String], @ViewBuilder _ build: @escaping (Route) -> some View) {
        for path in paths {
            register(path: path, build)
        }
    }

    @ViewBuilder
    public func view(_ routable: Routable) -> some View {
        if let builder = objects[ObjectIdentifier(type(of: routable))] {
            builder(routable)
        } else if let boxed = routable as? AnyRoutable,
                  let builder = objects[ObjectIdentifier(type(of: boxed.base))] {
            builder(boxed.base)
        } else {
            view(route: routable.route)
        }
    }

    @ViewBuilder
    private func view(route: Route) -> some View {
        if route.componentsWithEscapedSlash == nil, let builder = exactPaths[route.path] {
            builder(route)
        } else if let destination = matchParameterizedPath(route) {
            destination
        } else {
            let registeredPaths = (Array(exactPaths.keys) + parameterizedPaths.map(\.pattern)).sorted()

            VStack(alignment: .leading) {
                Text("Oops")
                    .font(.title)
                Text("No destination registered for path \(route.path)")
                Text("# of paths: \(registeredPaths.count)")
                ForEach(registeredPaths, id: \.self) { p in
                    Text("Path: \(p)")
                }
            }
            .padding()
        }
    }

    private func matchParameterizedPath(_ route: Route) -> AnyView? {
        let parts = route.componentsWithEscapedSlash ?? route.path.split(separator: "/").map(String.init)
        for candidate in parameterizedPaths {
            if let params = candidate.match(parts: parts, params: route.params) {
                var matched = route
                matched.params = params
                return candidate.builder(matched)
            }
        }
        return nil
    }

    private struct ParameterizedPath {
        enum Segment {
            case literal(String)
            case parameter(String)
        }

        let pattern: String
        let segments: [Segment]
        let builder: (Route) -> AnyView

        init?(pattern: String, builder: @escaping (Route) -> AnyView) {
            var hasParameter = false
            let segments = pattern.split(separator: "/").map { part -> Segment in
                if part.hasPrefix(":"), part.count > 1 {
                    hasParameter = true
                    return .parameter(String(part.dropFirst()))
                }
                return .literal(String(part))
            }
            guard hasParameter else { return nil }
            self.pattern = pattern
            self.segments = segments
            self.builder = builder
        }

        func match(parts: [String], params: [String: String]) -> [String: String]? {
            guard parts.count == segments.count else { return nil }
            var combined = params
            for (segment, part) in zip(segments, parts) {
                switch segment {
                case .literal(let value):
                    guard value == part else { return nil }
                case .parameter(let name):
                    let alias = ":\(name)"
                    let value = params[name] ?? params[alias] ?? part
                    combined[name] = value
                    combined[alias] = value
                }
            }
            return combined
        }
    }
}
