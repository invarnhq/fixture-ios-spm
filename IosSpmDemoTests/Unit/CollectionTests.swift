import XCTest
@testable import IosSpmDemo

final class LRUCacheTests: XCTestCase {
    func testStartsEmpty() {
        let cache = LRUCache<String, Int>(capacity: 2)
        XCTAssertTrue(cache.isEmpty)
        XCTAssertEqual(cache.count, 0)
    }

    func testStoresAndReads() {
        var cache = LRUCache<String, Int>(capacity: 2)
        cache.set(1, for: "a")
        XCTAssertEqual(cache.value(for: "a"), 1)
    }

    func testMissReturnsNil() {
        var cache = LRUCache<String, Int>(capacity: 2)
        XCTAssertNil(cache.value(for: "missing"))
    }

    func testEvictsLeastRecentlyUsed() {
        var cache = LRUCache<String, Int>(capacity: 2)
        cache.set(1, for: "a")
        cache.set(2, for: "b")
        cache.set(3, for: "c")
        XCTAssertNil(cache.peek("a"))
        XCTAssertEqual(cache.count, 2)
        XCTAssertEqual(cache.evictions, 1)
    }

    func testReadingRefreshesRecency() {
        var cache = LRUCache<String, Int>(capacity: 2)
        cache.set(1, for: "a")
        cache.set(2, for: "b")
        _ = cache.value(for: "a")
        cache.set(3, for: "c")
        XCTAssertEqual(cache.peek("a"), 1)
        XCTAssertNil(cache.peek("b"))
    }

    func testPeekDoesNotRefreshRecency() {
        var cache = LRUCache<String, Int>(capacity: 2)
        cache.set(1, for: "a")
        cache.set(2, for: "b")
        _ = cache.peek("a")
        cache.set(3, for: "c")
        XCTAssertNil(cache.peek("a"))
    }

    func testOverwriteKeepsCount() {
        var cache = LRUCache<String, Int>(capacity: 2)
        cache.set(1, for: "a")
        cache.set(9, for: "a")
        XCTAssertEqual(cache.count, 1)
        XCTAssertEqual(cache.peek("a"), 9)
    }

    func testOverwriteRefreshesRecency() {
        var cache = LRUCache<String, Int>(capacity: 2)
        cache.set(1, for: "a")
        cache.set(2, for: "b")
        cache.set(10, for: "a")
        cache.set(3, for: "c")
        XCTAssertNil(cache.peek("b"))
        XCTAssertEqual(cache.peek("a"), 10)
    }

    func testOrderIsMostRecentFirst() {
        var cache = LRUCache<Int, Int>(capacity: 3)
        cache.set(1, for: 1)
        cache.set(2, for: 2)
        cache.set(3, for: 3)
        _ = cache.value(for: 1)
        XCTAssertEqual(cache.order, [1, 3, 2])
    }

    func testRemoveValue() {
        var cache = LRUCache<String, Int>(capacity: 2)
        cache.set(1, for: "a")
        XCTAssertEqual(cache.removeValue(for: "a"), 1)
        XCTAssertNil(cache.peek("a"))
        XCTAssertTrue(cache.order.isEmpty)
    }

    func testRemoveMissingReturnsNil() {
        var cache = LRUCache<String, Int>(capacity: 2)
        XCTAssertNil(cache.removeValue(for: "x"))
    }

    func testRemoveFreesRoom() {
        var cache = LRUCache<String, Int>(capacity: 2)
        cache.set(1, for: "a")
        cache.set(2, for: "b")
        cache.removeValue(for: "a")
        cache.set(3, for: "c")
        XCTAssertEqual(cache.peek("b"), 2)
        XCTAssertEqual(cache.evictions, 0)
    }

    func testRemoveAll() {
        var cache = LRUCache<String, Int>(capacity: 2)
        cache.set(1, for: "a")
        cache.set(2, for: "b")
        cache.removeAll()
        XCTAssertTrue(cache.isEmpty)
        XCTAssertTrue(cache.order.isEmpty)
    }

    func testCapacityOne() {
        var cache = LRUCache<String, Int>(capacity: 1)
        cache.set(1, for: "a")
        cache.set(2, for: "b")
        XCTAssertNil(cache.peek("a"))
        XCTAssertEqual(cache.peek("b"), 2)
    }

    func testNeverExceedsCapacity() {
        var cache = LRUCache<Int, Int>(capacity: 5)
        for i in 0..<100 { cache.set(i, for: i) }
        XCTAssertEqual(cache.count, 5)
        XCTAssertEqual(cache.order, [99, 98, 97, 96, 95])
        XCTAssertEqual(cache.evictions, 95)
    }
}

final class PaginatorTests: XCTestCase {
    func testNoItemsMeansNoPages() { XCTAssertEqual(Paginator.pageCount(total: 0, perPage: 10), 0) }
    func testZeroPerPageMeansNoPages() { XCTAssertEqual(Paginator.pageCount(total: 10, perPage: 0), 0) }
    func testExactPages() { XCTAssertEqual(Paginator.pageCount(total: 9, perPage: 3), 3) }
    func testPartialLastPage() { XCTAssertEqual(Paginator.pageCount(total: 10, perPage: 3), 4) }
    func testFirstPageRange() { XCTAssertEqual(Paginator.range(page: 1, total: 10, perPage: 3), 0..<3) }
    func testLastPageRange() { XCTAssertEqual(Paginator.range(page: 4, total: 10, perPage: 3), 9..<10) }
    func testPagePastTheEnd() { XCTAssertNil(Paginator.range(page: 5, total: 10, perPage: 3)) }
    func testPageZero() { XCTAssertNil(Paginator.range(page: 0, total: 10, perPage: 3)) }
    func testRangeWithNoItems() { XCTAssertNil(Paginator.range(page: 1, total: 0, perPage: 3)) }

    func testMarkersOnePage() {
        XCTAssertEqual(Paginator.markers(current: 1, pages: 1), [.page(1)])
    }

    func testMarkersNoPages() {
        XCTAssertEqual(Paginator.markers(current: 1, pages: 0), [])
    }

    func testMarkersMiddle() {
        XCTAssertEqual(Paginator.markers(current: 5, pages: 10),
                       [.page(1), .gap, .page(4), .page(5), .page(6), .gap, .page(10)])
    }

    func testMarkersNearStart() {
        XCTAssertEqual(Paginator.markers(current: 3, pages: 10),
                       [.page(1), .page(2), .page(3), .page(4), .gap, .page(10)])
    }

    func testMarkersAtStart() {
        XCTAssertEqual(Paginator.markers(current: 1, pages: 5), [.page(1), .page(2), .gap, .page(5)])
    }

    func testMarkersFillSinglePageGaps() {
        XCTAssertEqual(Paginator.markers(current: 4, pages: 7), (1...7).map { .page($0) })
    }

    func testMarkersClampCurrent() {
        XCTAssertEqual(Paginator.markers(current: 99, pages: 5), [.page(1), .gap, .page(4), .page(5)])
    }

    func testMarkersWiderRadius() {
        XCTAssertEqual(Paginator.markers(current: 10, pages: 20, radius: 2),
                       [.page(1), .gap, .page(8), .page(9), .page(10), .page(11), .page(12), .gap, .page(20)])
    }
}

final class CSVParserTests: XCTestCase {
    func testSingleRow() throws { XCTAssertEqual(try CSVParser.parse("a,b,c"), [["a", "b", "c"]]) }
    func testTwoRows() throws { XCTAssertEqual(try CSVParser.parse("a,b\nc,d"), [["a", "b"], ["c", "d"]]) }
    func testTrailingNewline() throws { XCTAssertEqual(try CSVParser.parse("a,b\n"), [["a", "b"]]) }
    func testCRLF() throws { XCTAssertEqual(try CSVParser.parse("a,b\r\nc,d\r\n"), [["a", "b"], ["c", "d"]]) }
    func testBareCR() throws { XCTAssertEqual(try CSVParser.parse("a\rb"), [["a"], ["b"]]) }
    func testEmptyText() throws { XCTAssertEqual(try CSVParser.parse(""), []) }
    func testLoneComma() throws { XCTAssertEqual(try CSVParser.parse(","), [["", ""]]) }
    func testEmptyMiddleField() throws { XCTAssertEqual(try CSVParser.parse("a,,b"), [["a", "", "b"]]) }
    func testQuotedComma() throws { XCTAssertEqual(try CSVParser.parse("a,\"b,c\",d"), [["a", "b,c", "d"]]) }
    func testDoubledQuotes() throws { XCTAssertEqual(try CSVParser.parse("\"he said \"\"hi\"\"\""), [["he said \"hi\""]]) }
    func testQuotedNewline() throws { XCTAssertEqual(try CSVParser.parse("\"line1\nline2\",x"), [["line1\nline2", "x"]]) }
    func testQuotedEmpty() throws { XCTAssertEqual(try CSVParser.parse("\"\""), [[""]]) }
    func testSpacesKept() throws { XCTAssertEqual(try CSVParser.parse(" a , b "), [[" a ", " b "]]) }

    func testUnterminatedQuote() {
        XCTAssertThrowsError(try CSVParser.parse("\"abc")) { error in
            XCTAssertEqual(error as? CSVError, .unterminatedQuote(line: 1))
        }
    }

    func testUnterminatedQuoteReportsLine() {
        XCTAssertThrowsError(try CSVParser.parse("a\nb\n\"x")) { error in
            XCTAssertEqual(error as? CSVError, .unterminatedQuote(line: 3))
        }
    }

    func testQuoteInsideBareField() {
        XCTAssertThrowsError(try CSVParser.parse("ab\"c")) { error in
            XCTAssertEqual(error as? CSVError, .unexpectedQuote(line: 1))
        }
    }

    func testTextAfterClosingQuote() {
        XCTAssertThrowsError(try CSVParser.parse("\"ab\"c")) { error in
            XCTAssertEqual(error as? CSVError, .unexpectedQuote(line: 1))
        }
    }

    func testEncodePlain() { XCTAssertEqual(CSVParser.encode([["a", "b"], ["c"]]), "a,b\nc") }
    func testEncodeQuotesWhenNeeded() { XCTAssertEqual(CSVParser.encode([["a,b", "say \"x\""]]), "\"a,b\",\"say \"\"x\"\"\"") }

    func testRoundTrip() throws {
        let rows = [["name", "note"], ["Ada", "likes, commas"], ["Grace", "line\nbreak"], ["Linus", "\"quoted\""]]
        XCTAssertEqual(try CSVParser.parse(CSVParser.encode(rows)), rows)
    }
}

final class StatisticsTests: XCTestCase {
    func testMeanOfEmpty() { XCTAssertNil(Statistics.mean([])) }
    func testMean() { XCTAssertEqual(Statistics.mean([1, 2, 3, 4]), 2.5) }
    func testMeanOfOne() { XCTAssertEqual(Statistics.mean([7]), 7) }
    func testMedianOdd() { XCTAssertEqual(Statistics.median([3, 1, 2]), 2) }
    func testMedianEven() { XCTAssertEqual(Statistics.median([4, 1, 3, 2]), 2.5) }
    func testMedianOfEmpty() { XCTAssertNil(Statistics.median([])) }
    func testModesSingle() { XCTAssertEqual(Statistics.modes([1, 2, 2, 3]), [2]) }
    func testModesTie() { XCTAssertEqual(Statistics.modes([1, 2, 2, 3, 3]), [2, 3]) }
    func testModesOfEmpty() { XCTAssertEqual(Statistics.modes([]), []) }
    func testVariance() { XCTAssertEqual(Statistics.variance([2, 4, 4, 4, 5, 5, 7, 9]), 4) }
    func testStandardDeviation() { XCTAssertEqual(Statistics.standardDeviation([2, 4, 4, 4, 5, 5, 7, 9]), 2) }
    func testVarianceOfConstant() { XCTAssertEqual(Statistics.variance([3, 3, 3]), 0) }
    func testPercentileMiddle() { XCTAssertEqual(Statistics.percentile([1, 2, 3, 4, 5], 50), 3) }
    func testPercentileQuarter() { XCTAssertEqual(Statistics.percentile([1, 2, 3, 4, 5], 25), 2) }
    func testPercentileEnds() {
        XCTAssertEqual(Statistics.percentile([5, 1, 3], 0), 1)
        XCTAssertEqual(Statistics.percentile([5, 1, 3], 100), 5)
    }
    func testPercentileInterpolates() {
        XCTAssertEqual(Statistics.percentile([1, 2, 3, 4, 5], 90)!, 4.6, accuracy: 1e-9)
    }
    func testPercentileOutOfRange() { XCTAssertNil(Statistics.percentile([1, 2], 101)) }
    func testRange() { XCTAssertEqual(Statistics.range([4, -2, 9]), 11) }
    func testRangeOfEmpty() { XCTAssertNil(Statistics.range([])) }
}
