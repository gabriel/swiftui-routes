import Foundation
@testable import SwiftUIRoutes
import Testing

struct RouteScrollBookmarkTests {
    @Test
    func keepsTheGapAboveTheFirstVisibleRow() {
        let rows = [
            "above": CGRect(x: 0, y: -40, width: 100, height: 40),
            "first": CGRect(x: 0, y: 8, width: 100, height: 40),
            "second": CGRect(x: 0, y: 56, width: 100, height: 40)
        ]
        let bookmark = RouteScrollBookmark(offset: 150, rows: rows, viewportHeight: 100)
        #expect(bookmark.item?.id == "first")
        let taller = CGRect(x: 0, y: 108, width: 100, height: 80)
        #expect(bookmark.destination(currentOffset: 150, frame: taller) == 250)
    }

    @Test
    func staysAtTheTopAndIgnoresOffscreenRows() {
        let rows = ["album": CGRect(x: 0, y: 80, width: 100, height: 40)]
        let top = RouteScrollBookmark(offset: 0, rows: rows, viewportHeight: 200)
        #expect(top.item == nil)
        #expect(top.offset == 0)
        let above = RouteScrollBookmark(offset: 15, rows: rows, viewportHeight: 80)
        #expect(above.item == nil)
        #expect(above.offset == 15)
    }
}
