import XCTest
@testable import IosSpmDemo

final class CatalogTests: XCTestCase {
    private let all = Catalog.items

    // MARK: Data

    func testCatalogHasThirtyItems() {
        XCTAssertEqual(all.count, 30)
    }

    func testIdsAreOneThroughThirty() {
        XCTAssertEqual(all.map(\.id), Array(1...30))
    }

    func testNamesAreUnique() {
        XCTAssertEqual(Set(all.map(\.name)).count, all.count)
    }

    func testRatingsAreOneThroughFive() {
        XCTAssertTrue(all.allSatisfy { (1...5).contains($0.rating) })
    }

    func testPricesArePositive() {
        XCTAssertTrue(all.allSatisfy { $0.priceCents > 0 })
    }

    func testSymbolsAreNotEmpty() {
        XCTAssertTrue(all.allSatisfy { !$0.symbol.isEmpty })
    }

    func testEveryCategoryHasSixItems() {
        let counts = Catalog.countsByCategory(all)
        for category in CatalogItem.Category.allCases {
            XCTAssertEqual(counts[category], 6, "\(category)")
        }
    }

    func testTotalOfAllPrices() {
        XCTAssertEqual(Catalog.totalCents(all), 73_859)
    }

    func testTotalOfNothingIsZero() {
        XCTAssertEqual(Catalog.totalCents([]), 0)
    }

    func testItemLookupFindsItem() {
        XCTAssertEqual(Catalog.item(id: 7)?.name, "Garden Hose")
    }

    func testItemLookupMissesUnknownId() {
        XCTAssertNil(Catalog.item(id: 31))
        XCTAssertNil(Catalog.item(id: 0))
    }

    func testCategoryTitlesAreCapitalized() {
        XCTAssertEqual(CatalogItem.Category.kitchen.title, "Kitchen")
        XCTAssertEqual(CatalogItem.Category.outdoor.title, "Outdoor")
    }

    // MARK: Search

    func testEmptyQueryKeepsEverything() {
        XCTAssertEqual(Catalog.filter(all, query: ""), all)
    }

    func testWhitespaceQueryKeepsEverything() {
        XCTAssertEqual(Catalog.filter(all, query: "   \t "), all)
    }

    func testSearchByName() {
        XCTAssertEqual(Catalog.filter(all, query: "desk").map(\.id), [4])
    }

    func testSearchIgnoresCase() {
        XCTAssertEqual(Catalog.filter(all, query: "DESK").map(\.id), [4])
    }

    func testSearchMatchesInsideWords() {
        // "Desk Lamp" and "Quick Clamp" both contain "lamp".
        XCTAssertEqual(Catalog.filter(all, query: "lamp").map(\.id), [4, 17])
    }

    func testSearchIgnoresAccentsInItemName() {
        XCTAssertEqual(Catalog.filter(all, query: "creme").map(\.id), [27])
    }

    func testSearchIgnoresAccentsInQuery() {
        XCTAssertEqual(Catalog.filter(all, query: "café").map(\.id), [28])
        XCTAssertEqual(Catalog.filter(all, query: "cafe").map(\.id), [28])
    }

    func testSearchNeedsEveryWord() {
        XCTAssertEqual(Catalog.filter(all, query: "brulee torch").map(\.id), [27])
        XCTAssertEqual(Catalog.filter(all, query: "bottle outdoor").map(\.id), [23])
    }

    func testSearchMatchesSeveralItems() {
        XCTAssertEqual(Catalog.filter(all, query: "bottle").map(\.id), [15, 23])
    }

    func testSearchMatchesCategoryTitle() {
        XCTAssertEqual(Catalog.filter(all, query: "kitchen").map(\.id), [3, 5, 10, 15, 20, 27])
    }

    func testSearchWithNoMatch() {
        XCTAssertTrue(Catalog.filter(all, query: "zzz").isEmpty)
    }

    func testCategoryFilterAlone() {
        XCTAssertEqual(Catalog.filter(all, query: "", category: .office).map(\.id), [4, 9, 14, 19, 24, 29])
    }

    func testCategoryFilterWithQuery() {
        XCTAssertEqual(Catalog.filter(all, query: "pan", category: .kitchen).map(\.id), [3])
        XCTAssertTrue(Catalog.filter(all, query: "pan", category: .garden).isEmpty)
    }

    func testFilterKeepsInputOrder() {
        let reversed = Array(all.reversed())
        XCTAssertEqual(Catalog.filter(reversed, query: "bottle").map(\.id), [23, 15])
    }

    // MARK: Sorting

    func testSortByNameStartsAlphabetically() {
        XCTAssertEqual(Catalog.sort(all, by: .name).prefix(5).map(\.id), [1, 2, 28, 3, 27])
    }

    func testSortByNameEndsWithZipTies() {
        XCTAssertEqual(Catalog.sort(all, by: .name).last?.id, 26)
    }

    func testSortByPriceStartsCheapest() {
        XCTAssertEqual(Catalog.sort(all, by: .price).prefix(4).map(\.id), [1, 19, 22, 14])
    }

    func testSortByPriceBreaksTiesById() {
        let sorted = Catalog.sort(all, by: .price).map(\.id)
        let thirteen = sorted.firstIndex(of: 13)!
        XCTAssertEqual(sorted[thirteen + 1], 30)
    }

    func testSortByPriceEndsMostExpensive() {
        XCTAssertEqual(Catalog.sort(all, by: .price).suffix(2).map(\.id), [25, 28])
    }

    func testSortByRatingPutsFiveStarsFirst() {
        XCTAssertEqual(Catalog.sort(all, by: .rating).prefix(5).map(\.id), [3, 9, 12, 20, 22])
    }

    func testSortByRatingPutsOneStarLast() {
        XCTAssertEqual(Catalog.sort(all, by: .rating).last?.id, 24)
    }

    func testSortIsIndependentOfInputOrder() {
        for option in CatalogSort.allCases {
            XCTAssertEqual(Catalog.sort(all, by: option), Catalog.sort(all.reversed(), by: option), "\(option)")
        }
    }

    func testSortKeepsEveryItem() {
        for option in CatalogSort.allCases {
            XCTAssertEqual(Set(Catalog.sort(all, by: option)), Set(all))
        }
    }

    // MARK: Labels

    func testCountLabelZero() {
        XCTAssertEqual(Catalog.countLabel(0), "0 items")
    }

    func testCountLabelOne() {
        XCTAssertEqual(Catalog.countLabel(1), "1 item")
    }

    func testCountLabelMany() {
        XCTAssertEqual(Catalog.countLabel(30), "30 items")
    }

    func testSortTitles() {
        XCTAssertEqual(CatalogSort.allCases.map(\.title), ["Name", "Price", "Rating"])
    }

    func testFoldingLowercasesAndStripsAccents() {
        XCTAssertEqual(TextFolding.fold("Crème Brûlée"), "creme brulee")
        XCTAssertEqual(TextFolding.fold("ÅNGSTRÖM"), "angstrom")
    }
}
