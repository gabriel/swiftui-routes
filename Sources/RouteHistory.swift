import Observation

/// The current navigation stack and the destinations available through Forward.
/// Keep one history per stack, even when multiple stacks share the same Routes.
@MainActor
@Observable
public final class RouteHistory {
    private var current: RoutePath
    private var forward: RoutePath = []

    public init(path: RoutePath = []) {
        current = path
    }

    /// Bind this to NavigationStack to capture native back gestures and programmatic pops.
    /// Pushing or replacing destinations starts a new branch.
    public var path: RoutePath {
        get { current }
        set {
            if newValue.count < current.count, current.starts(with: newValue) {
                // SwiftUI can pop several destinations in one update.
                forward.append(contentsOf: current.dropFirst(newValue.count).reversed())
            } else if newValue != current {
                forward.removeAll()
            }
            current = newValue
        }
    }

    public var canGoBack: Bool { !current.isEmpty }
    public var canGoForward: Bool { !forward.isEmpty }

    public func goBack() {
        guard let destination = current.popLast() else { return }
        forward.append(destination)
    }

    public func goForward() {
        guard let destination = forward.popLast() else { return }
        current.append(destination)
    }
}
