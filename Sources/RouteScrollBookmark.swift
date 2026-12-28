import Foundation

struct RouteScrollBookmark: Codable, Equatable {
    struct Item: Codable, Equatable {
        let id: String
        let clippedFraction: CGFloat
        let gap: CGFloat
    }

    let offset: CGFloat
    let item: Item?

    init(offset: CGFloat = 0, rows: [String: CGRect] = [:], viewportHeight: CGFloat = 0) {
        self.offset = max(0, offset)
        let visible = rows.lazy.filter { _, frame in
            frame.height > 0 && frame.maxY > 0 && frame.minY < viewportHeight
        }
        guard offset > 0, let (id, row) = visible.min(by: { $0.value.minY < $1.value.minY }) else {
            item = nil
            return
        }
        item = Item(
            id: id,
            clippedFraction: max(0, -row.minY / row.height),
            gap: max(0, row.minY)
        )
    }

    func destination(currentOffset: CGFloat, frame: CGRect?) -> CGFloat {
        guard let item, let frame, frame.height > 0 else { return offset }
        // Frames are measured from the visible top edge. Only the clipped
        // portion scales with row height. Spacing above a row stays in points.
        let rowTop = currentOffset + frame.minY
        return max(0, rowTop + item.clippedFraction * frame.height - item.gap)
    }

    init(from decoder: Decoder) throws {
        // Point-only snapshots stored a single number under the same key.
        if let value = try? decoder.singleValueContainer().decode(CGFloat.self) {
            offset = max(0, value)
            item = nil
        } else {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            offset = try max(0, values.decode(CGFloat.self, forKey: .offset))
            item = try values.decodeIfPresent(Item.self, forKey: .item)
        }
    }
}
