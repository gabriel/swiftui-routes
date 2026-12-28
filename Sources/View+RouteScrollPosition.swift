import SwiftUI

@available(iOS 18, macOS 15, tvOS 18, watchOS 11, visionOS 2, *)
public extension View {
    /// Restores a vertical ScrollView on Back, Forward and restoration from a
    /// saved history snapshot. Give each scroll view in a visit its own key.
    func routeScrollPosition(_ key: String = "scrollPosition") -> some View {
        modifier(RouteScrollPosition(key: key))
    }

    /// Follow this row as its position or height changes. Use a stable ID unique
    /// in the enclosing scroll view. In a lazy stack, apply this last on the row
    /// so SwiftUI can find its ID before the row has been laid out.
    func routeScrollTarget(id: String) -> some View {
        anchorPreference(key: ScrollTargets.self, value: .bounds) { [id: $0] }
            .id(ScrollTargetID(value: id))
    }
}

private struct ScrollTargetID: Hashable {
    let value: String
}

private struct ScrollTargets: PreferenceKey {
    static var defaultValue: [String: Anchor<CGRect>] {
        [:]
    }

    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue(), uniquingKeysWith: { first, _ in first })
    }
}

@available(iOS 18, macOS 15, tvOS 18, watchOS 11, visionOS 2, *)
private struct RouteScrollPosition: ViewModifier {
    @RouteStorage private var bookmark: RouteScrollBookmark
    @State private var position = ScrollPosition()
    @State private var geometry: ScrollGeometry?
    @State private var activity = Activity.idle

    private enum Activity {
        case idle, scrolling, saving
    }

    private var offset: CGFloat {
        guard let geometry else { return 0 }
        return geometry.contentOffset.y + geometry.contentInsets.top
    }

    init(key: String) {
        _bookmark = RouteStorage(wrappedValue: RouteScrollBookmark(), key)
    }

    func body(content: Content) -> some View {
        ScrollViewReader { reader in
            content
                .scrollPosition($position)
                .onScrollGeometryChange(for: ScrollGeometry.self) { $0 } action: { _, value in
                    if activity != .scrolling {
                        geometry = value
                    }
                }
                .onScrollPhaseChange { old, phase, context in
                    if phase != .idle {
                        activity = .scrolling
                    } else if old != .idle {
                        // Initial layout also reports idle, before restoration.
                        geometry = context.geometry
                        activity = .saving
                    }
                }
                .backgroundPreferenceValue(ScrollTargets.self) { targets in
                    GeometryReader { proxy in
                        track(targets: targets, in: proxy, reader: reader)
                    }
                }
                // A nested scroll view owns its targets.
                .transformPreference(ScrollTargets.self) { $0.removeAll() }
        }
    }

    @ViewBuilder
    private func track(targets: ScrollTargets.Value, in proxy: GeometryProxy, reader: ScrollViewProxy) -> some View {
        switch activity {
        case .scrolling:
            EmptyView()
        case .saving:
            // Resolve all rows just once, after the final scroll layout.
            let rows = targets.mapValues { proxy[$0] }
            let height = proxy.size.height
            Color.clear.onAppear {
                let saved = RouteScrollBookmark(offset: offset, rows: rows, viewportHeight: height)
                if bookmark != saved {
                    bookmark = saved
                }
                activity = .idle
            }
        case .idle:
            // Follow just the saved item as data arrives or the layout changes.
            let saved = bookmark
            let frame = saved.item.flatMap { targets[$0.id] }.map { proxy[$0] }
            // Retry an unresolved ID when a lazy stack loads more content.
            let target = RestoreTarget(bookmark: saved, frame: frame, contentHeight: geometry?.contentSize.height)
            Color.clear.task(id: target) {
                guard activity == .idle, !Task.isCancelled else { return }
                restore(target, reader: reader)
            }
        }
    }

    private func restore(_ target: RestoreTarget, reader: ScrollViewProxy) {
        let y = target.bookmark.destination(currentOffset: offset, frame: target.frame)
        var transaction = Transaction()
        transaction.disablesAnimations = true
        if let id = target.bookmark.item?.id, target.frame == nil {
            // A lazy stack may not have laid out this row yet. Issue the ID
            // lookup after the point fallback so the two scrolls don't compete.
            // A missing ID leaves the fallback in place.
            transaction.addAnimationCompletion {
                guard activity == .idle, bookmark == target.bookmark else { return }
                reader.scrollTo(ScrollTargetID(value: id), anchor: .top)
            }
        }
        withTransaction(transaction) {
            if abs(y - offset) > 0.5 {
                position.scrollTo(y: y)
            }
        }
    }

    private struct RestoreTarget: Equatable {
        let bookmark: RouteScrollBookmark
        let frame: CGRect?
        let contentHeight: CGFloat?
    }
}
