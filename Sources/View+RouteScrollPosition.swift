import SwiftUI

@available(iOS 18, macOS 15, tvOS 18, watchOS 11, visionOS 2, *)
public extension View {
    /// Restores a vertical ScrollView's distance from the top on Back, Forward
    /// and restoration from a saved history snapshot. Give each scroll view
    /// within a destination a distinct RouteStorage key.
    func routeScrollPosition(_ key: String = "scrollPosition") -> some View {
        modifier(RouteScrollPosition(key: key))
    }
}

@available(iOS 18, macOS 15, tvOS 18, watchOS 11, visionOS 2, *)
private struct RouteScrollPosition: ViewModifier {
    @Environment(RouteState.self) private var state: RouteState?
    @RouteStorage private var offset: CGFloat
    @State private var position = ScrollPosition()

    init(key: String) {
        _offset = RouteStorage(wrappedValue: 0, key)
    }

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onChange(of: state.map(ObjectIdentifier.init), initial: true) { previous, current in
                // A window can install its restored history after the root appears.
                let savedOffset = offset
                guard savedOffset > 0 || previous != current else { return }
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) { position.scrollTo(y: savedOffset) }
            }
            .onScrollPhaseChange { old, phase, context in
                // Initial layout also reports idle, before the saved position is applied.
                guard old != .idle, phase == .idle else { return }
                let geometry = context.geometry
                let distance = max(0, geometry.contentOffset.y + geometry.contentInsets.top)
                if distance != offset {
                    offset = distance
                }
            }
    }
}
