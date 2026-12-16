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
        let parts = path.split(separator: "/")
        var parameters: [(index: Int, name: String)] = []
        var literals: [(index: Int, value: String)] = []
        for (index, part) in parts.enumerated() {
            if part.hasPrefix(":"), part.count > 1 {
                parameters.append((index, String(part.dropFirst())))
            } else {
                literals.append((index, String(part)))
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
        if types.contains(ObjectIdentifier(type(of: value))) {
            return .value(value)
        }
        if let boxed = value as? AnyRoutable, types.contains(ObjectIdentifier(type(of: boxed.base))) {
            return .value(boxed.base)
        }

        let route = value.route
        if route.componentsWithEscapedSlash == nil, exactPaths.contains(route.path) {
            return .path(pattern: route.path, route: route)
        }
        guard !groupsByCount.isEmpty else { return nil }
        let parts = route.componentsWithEscapedSlash ?? route.path.split(separator: "/").map(String.init)
        guard let groups = groupsByCount[parts.count] else { return nil }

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

        guard let best else { return nil }
        var matched = route
        for (index, name) in best.parameters {
            let alias = ":\(name)"
            let value = route.params[name] ?? route.params[alias] ?? parts[index]
            matched.params[name] = value
            matched.params[alias] = value
        }
        return .path(pattern: best.path, route: matched)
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
