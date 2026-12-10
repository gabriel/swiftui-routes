import Foundation

public struct Route: Sendable, Hashable, ExpressibleByStringLiteral, Routable, Codable {
    public let path: String
    public internal(set) var params: [String: String]
    let componentsWithEscapedSlash: [String]?

    public init(_ path: String, _ params: [String: String] = [:]) {
        self.path = path
        self.params = params
        self.componentsWithEscapedSlash = nil
    }

    public init(stringLiteral value: StringLiteralType) {
        self.init(string: value)
    }

    public var route: Route { self }

    public init(url: URL) {
        self.path = url.normalizedPath
        self.params = url.params
        self.componentsWithEscapedSlash = url.componentsWithEscapedSlash
    }

    public init(string: String) {
        if let url = URL(string: string) {
            self.init(url: url)
        } else {
            self.init(string)
        }
    }

    public func param(_ key: String) -> String? {
        let normalizedKey = key.hasPrefix(":") ? String(key.dropFirst()) : key
        if normalizedKey.isEmpty {
            return params[key]
        }

        if let value = params[normalizedKey] ?? params[":\(normalizedKey)"] {
            return value
        }

        for segment in path.split(separator: "/", omittingEmptySubsequences: true) {
            guard let colonIndex = segment.firstIndex(of: ":") else { continue }
            var remainder = segment[colonIndex...].dropFirst()
            if remainder.hasSuffix("?") {
                remainder = remainder.dropLast()
            }

            let parts = remainder.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard let candidate = parts.first, candidate == normalizedKey else { continue }

            if parts.count == 2 {
                return String(parts[1])
            } else {
                return String(candidate)
            }
        }

        return nil
    }
}

extension Route: CustomStringConvertible {
    public var description: String {
        guard !params.isEmpty else {
            return path
        }

        var additionalCapacity = 0
        for (key, value) in params {
            guard let first = key.first, first != ":" else { continue }
            additionalCapacity += key.utf8.count + value.utf8.count + 2
        }

        guard additionalCapacity > 0 else {
            return path
        }

        var result = path
        result.reserveCapacity(result.utf8.count + additionalCapacity)

        var separator: Character = "?"
        for (key, value) in params {
            guard let first = key.first, first != ":" else { continue }
            result.append(separator)
            result.append(key)
            result.append("=")
            result.append(value)
            separator = "&"
        }

        return result
    }
}
