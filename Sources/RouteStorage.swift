import SwiftUI

/// Small, restorable values scoped to one visit in a RouteHistory.
/// Use a distinct key for each value on the screen. Outside a history these
/// values have the same lifetime as local SwiftUI state.
@MainActor
@propertyWrapper
public struct RouteStorage<Value: Codable>: DynamicProperty {
    @Environment(RouteState.self) private var state: RouteState?
    @State private var local: Value
    private let key: String

    public init(wrappedValue: Value, _ key: String) {
        self.key = key
        _local = State(initialValue: wrappedValue)
    }

    public var wrappedValue: Value {
        get {
            guard let data = state?.values[key] else { return local }
            do {
                return try JSONDecoder().decode(Value.self, from: data)
            } catch {
                // An older version of the screen may have used another type.
                return local
            }
        }
        nonmutating set {
            guard let state else {
                local = newValue
                return
            }
            if let data = try? JSONEncoder().encode(newValue) {
                state.values[key] = data
            }
        }
    }

    public var projectedValue: Binding<Value> {
        Binding(get: { wrappedValue }, set: { wrappedValue = $0 })
    }
}

/// The view and its history entry share this object even during a pop animation.
@MainActor
@Observable
final class RouteState {
    var values: [String: Data]

    init(_ values: [String: Data] = [:]) {
        self.values = values
    }
}
