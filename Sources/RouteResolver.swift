/// A snapshot of registered destinations that can be queried without building a view.
/// Get a fresh snapshot from Routes after adding destinations.
public struct RouteResolver: Sendable {
    public enum Match: Sendable {
        case value(any Routable)
        case path(pattern: String, route: Route)
    }

    private var types: Set<ObjectIdentifier> = []
    private var exactPaths: Set<String> = []
    private typealias Buckets = [LiteralValues: [Pattern]]
    private var groupsByCount: [Int: [LiteralPositions: Buckets]] = [:]
    private var nextOrder = 0

    mutating func register(type: ObjectIdentifier) {
        types.insert(type)
    }

    mutating func register(path: String) {
        let parts = Route.splitPath(path)
        var parameters: [(index: Int, name: String)] = []
        var literals: [(index: Int, value: String)] = []
        for (index, part) in parts.enumerated() {
            if part.hasPrefix(":"), part.count > 1 {
                parameters.append((index, String(part.dropFirst())))
            } else {
                literals.append((index, part))
            }
        }

        guard !parameters.isEmpty else {
            exactPaths.insert(path)
            return
        }

        let positions = LiteralPositions(first: literals.first?.index, last: literals.last?.index)
        let values = LiteralValues(first: literals.first?.value, last: literals.last?.value)
        let pattern = Pattern(path: path, order: nextOrder, literals: literals, parameters: parameters)
        groupsByCount[parts.count, default: [:]][positions, default: [:]][values, default: []].append(pattern)
        nextOrder += 1
    }

    /// Returns the same destination selected by Routes.view, or nil for an unregistered input.
    public func resolve(_ value: any Routable) -> Match? {
        guard case let .matched(match) = resolution(for: value) else { return nil }
        return match
    }

    enum Resolution {
        case matched(Match)
        case missing(Route)
    }

    // Keep the exact value used during lookup for the fallback. A Routable may
    // compute a different route on its next read.
    func resolution(for value: any Routable) -> Resolution {
        if types.contains(ObjectIdentifier(type(of: value))) {
            return .matched(.value(value))
        }
        if let boxed = value as? AnyRoutable, types.contains(ObjectIdentifier(type(of: boxed.base))) {
            return .matched(.value(boxed.base))
        }

        let route = value.route
        if route.componentsWithEscapedSlash == nil {
            if exactPaths.contains(route.path) {
                return .matched(.path(pattern: route.path, route: route))
            }
            // Preserve the previous URL lookup when only the unsuffixed path exists.
            if route.path.hasSuffix("/"), route.path != "/" {
                var trimmed = route.path[...]
                while trimmed.last == "/", trimmed.utf8.count > 1 {
                    trimmed.removeLast()
                }
                let path = String(trimmed)
                if exactPaths.contains(path) {
                    return .matched(.path(pattern: path, route: Route(path, route.params)))
                }
            }
        }
        guard !groupsByCount.isEmpty else { return .missing(route) }
        let parts = route.pathComponents
        guard let groups = groupsByCount[parts.count] else { return .missing(route) }

        // Probe only the first and last literal positions used by registered patterns.
        // Each bucket is ordered, but overlapping buckets can match in any order.
        var best: Pattern?
        for (positions, buckets) in groups {
            let key = LiteralValues(first: positions.first.map { parts[$0] },
                                    last: positions.last.map { parts[$0] })
            guard let candidates = buckets[key] else { continue }
            for candidate in candidates {
                if let best, candidate.order >= best.order { break }
                if candidate.literals.allSatisfy({ parts[$0.index] == $0.value }) {
                    best = candidate
                    break
                }
            }
        }

        guard let best else { return .missing(route) }
        var matched = route
        for (index, name) in best.parameters {
            let alias = ":\(name)"
            let value = route.params[name] ?? route.params[alias] ?? parts[index]
            matched.params[name] = value
            matched.params[alias] = value
        }
        return .matched(.path(pattern: best.path, route: matched))
    }

    private struct LiteralPositions: Hashable, Sendable {
        let first: Int?
        let last: Int?
    }

    private struct LiteralValues: Hashable, Sendable {
        let first: String?
        let last: String?
    }

    private struct Pattern: Sendable {
        let path: String
        let order: Int
        let literals: [(index: Int, value: String)]
        let parameters: [(index: Int, name: String)]
    }
}
