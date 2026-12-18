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
        (self.path, self.componentsWithEscapedSlash) = url.routePath
        self.params = url.params
    }

    public init(string: String) {
        if let url = URL(string: string) {
            self.init(url: url)
        } else {
            self.init(string)
        }
    }

    // A combining mark can join a slash into one Swift Character. URL delimiters
    // are ASCII bytes, independent of the graphemes on either side.
    static func splitPath(_ path: String) -> [String] {
        path.utf8.split(separator: 0x2F).map { String(decoding: $0, as: UTF8.self) }
    }

    var pathComponents: [String] {
        componentsWithEscapedSlash ?? Self.splitPath(path)
    }

    public func param(_ key: String) -> String? {
        let normalizedKey = key.hasPrefix(":") ? String(key.dropFirst()) : key
        if normalizedKey.isEmpty {
            return params[key]
        }

        if let value = params[normalizedKey] ?? params[":\(normalizedKey)"] {
            return value
        }

        for segment in pathComponents where segment.hasPrefix(":") {
            var remainder = segment.dropFirst()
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
