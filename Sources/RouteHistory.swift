import Foundation
import Observation

/// The current navigation stack and the destinations available through Forward.
/// Keep one history per stack, even when multiple stacks share the same Routes.
@MainActor
@Observable
public final class RouteHistory {
    let rootState = RouteState()
    private var current: RoutePath = []
    private var forward: RoutePath = []

    public init(path: RoutePath = []) {
        self.path = path
    }

    /// Bind this to NavigationStack to capture native back gestures and programmatic pops.
    /// Pushing or replacing destinations starts a new branch.
    public var path: RoutePath {
        get { current }
        set {
            var shared = 0
            while shared < min(current.count, newValue.count), current[shared] == newValue[shared] {
                shared += 1
            }
            if shared < newValue.count {
                forward.removeAll()
            } else if shared < current.count {
                // SwiftUI can pop several destinations in one update.
                forward.append(contentsOf: current.dropFirst(shared).reversed())
            }

            // Even two pushes of the same AnyRoutable are separate visits.
            var next = newValue
            for index in next.indices {
                next[index].state = index < shared ? current[index].state : RouteState()
            }
            current = next
        }
    }

    public var canGoBack: Bool {
        !current.isEmpty
    }

    public var canGoForward: Bool {
        !forward.isEmpty
    }

    public func goBack() {
        guard let destination = current.popLast() else { return }
        forward.append(destination)
    }

    public func goForward() {
        guard let destination = forward.popLast() else { return }
        current.append(destination)
    }
}

public extension RouteHistory {
    /// A value copy of the routes and their RouteStorage values. The app chooses
    /// when and where to persist it. Live models and views are never encoded.
    struct Snapshot: Codable, Equatable, Sendable {
        fileprivate struct Entry: Codable, Equatable, Sendable {
            let route: Route
            let state: [String: Data]
        }

        fileprivate let root: [String: Data]
        fileprivate let path: [Entry]
        fileprivate let forward: [Entry]
    }

    var snapshot: Snapshot {
        func entry(_ value: AnyRoutable) -> Snapshot.Entry {
            Snapshot.Entry(route: value.route, state: value.state?.values ?? [:])
        }
        return Snapshot(root: rootState.values, path: current.map(entry), forward: forward.reversed().map(entry))
    }

    /// Restore through path registrations by default. Supply a resolver to rebuild
    /// typed destinations or return nil to discard an unreachable branch.
    convenience init(snapshot: Snapshot, resolve: (Route) -> (any Routable)? = { $0 }) {
        self.init()
        rootState.values = snapshot.root

        func restore(_ entry: Snapshot.Entry) -> AnyRoutable? {
            guard let value = resolve(entry.route) else { return nil }
            var destination = AnyRoutable(value)
            destination.state = RouteState(entry.state)
            return destination
        }

        for entry in snapshot.path {
            guard let destination = restore(entry) else { return }
            current.append(destination)
        }
        for entry in snapshot.forward {
            guard let destination = restore(entry) else { break }
            forward.append(destination)
        }
        forward.reverse()
    }
}
