import XCTest
@testable import IosSpmDemo

/// Heavier checks that each take roughly half a second to two seconds on a
/// simulator in a Debug build. They push many fixed-seed inputs through the
/// app's logic, so they are slow but never flaky.
final class SlowTests: XCTestCase {
    func testRomanNumeralsRoundTripManyTimes() {
        for _ in 0..<66 {
            for n in 1...3999 {
                XCTAssertEqual(RomanNumeral.decode(RomanNumeral.encode(n)!), n)
            }
        }
    }

    func testGeneratedExpressionsMatchDirectArithmetic() throws {
        var random = SeededRandom(seed: 1)
        for _ in 0..<170_000 {
            let a = random.int(in: -50...50)
            let b = random.int(in: 1...50)
            let c = random.int(in: -50...50)
            let text = "(\(a) + \(c)) * \(b) - \(a) / \(b)"
            let expected = Double(a + c) * Double(b) - Double(a) / Double(b)
            XCTAssertEqual(try ExpressionParser.evaluate(text), expected, accuracy: 1e-9)
        }
    }

    func testLRUCacheAgainstASimpleModel() {
        var random = SeededRandom(seed: 2)
        var cache = LRUCache<Int, Int>(capacity: 16)
        var model: [(key: Int, value: Int)] = []
        for step in 0..<700_000 {
            let key = random.int(in: 0...40)
            if random.int(in: 0...2) == 0 {
                let got = cache.value(for: key)
                let index = model.firstIndex { $0.key == key }
                XCTAssertEqual(got, index.map { model[$0].value }, "step \(step)")
                if let index { model.insert(model.remove(at: index), at: 0) }
            } else {
                cache.set(step, for: key)
                if let index = model.firstIndex(where: { $0.key == key }) { model.remove(at: index) }
                model.insert((key, step), at: 0)
                if model.count > 16 { model.removeLast() }
            }
        }
        XCTAssertEqual(cache.order, model.map(\.key))
    }

    func testSortingAThousandfoldCatalogIsStable() {
        let big = (0..<1200).flatMap { round in
            Catalog.items.map {
                CatalogItem(id: round * 100 + $0.id, name: $0.name, category: $0.category,
                            priceCents: $0.priceCents, rating: $0.rating, symbol: $0.symbol)
            }
        }
        for option in CatalogSort.allCases {
            let sorted = Catalog.sort(big, by: option)
            XCTAssertEqual(sorted.count, big.count)
            XCTAssertEqual(Catalog.sort(sorted.reversed(), by: option), sorted)
        }
    }

    func testSieveCountsPrimesBelowTenMillion() {
        XCTAssertEqual(ParallelWork.primes(upTo: 10_000_000).count, 664_579)
    }

    func testCSVRoundTripsGeneratedTables() throws {
        var random = SeededRandom(seed: 3)
        let alphabet = "abcXYZ 019,\"\n-"
        for _ in 0..<12_000 {
            let rows = (0..<random.int(in: 1...8)).map { _ in
                (0..<5).map { _ in random.string(from: alphabet, length: 1...10) }
            }
            XCTAssertEqual(try CSVParser.parse(CSVParser.encode(rows)), rows)
        }
    }

    func testLuhnCheckDigitAlwaysValidates() {
        var random = SeededRandom(seed: 4)
        for _ in 0..<60_000 {
            let payload = random.string(from: "0123456789", length: 6...18)
            let digit = Luhn.checkDigit(for: payload)!
            XCTAssertTrue(Luhn.isValid(payload + String(digit)))
        }
    }

    func testSemanticVersionOrderingIsConsistent() {
        var random = SeededRandom(seed: 5)
        let tags = ["alpha", "beta", "rc", "1", "2", "11"]
        let versions: [SemanticVersion] = (0..<4000).map { _ in
            let pre = random.int(in: 0...2) == 0
                ? [] : (0..<random.int(in: 1...2)).map { _ in random.element(of: tags) }
            return SemanticVersion(major: random.int(in: 0...3), minor: random.int(in: 0...3),
                                   patch: random.int(in: 0...3), prerelease: pre)
        }
        let sorted = versions.sorted()
        for (a, b) in zip(sorted, sorted.dropFirst()) {
            XCTAssertFalse(b < a)
        }
        for (index, version) in versions.prefix(1500).enumerated() {
            for other in versions[(index + 1)...].prefix(800) {
                let lt = version < other, gt = other < version, eq = version == other
                XCTAssertEqual([lt, gt, eq].filter { $0 }.count, 1)
            }
        }
    }

    func testStatisticsOnLargeSeries() {
        let values = (1...4_000_000).map(Double.init)
        XCTAssertEqual(Statistics.mean(values), 2_000_000.5)
        XCTAssertEqual(Statistics.median(values), 2_000_000.5)
        XCTAssertEqual(Statistics.percentile(values, 100), 4_000_000)
        XCTAssertEqual(Statistics.range(values), 3_999_999)
    }

    func testCounterReducerStaysInBoundsUnderRandomActions() {
        var random = SeededRandom(seed: 6)
        let actions: [CounterAction] = [.increment, .decrement, .reset, .undo, .setStep(1), .setStep(5), .setStep(10), .set(77), .set(-200)]
        var state = CounterState()
        for _ in 0..<1_400_000 {
            state = CounterReducer.reduce(state, random.element(of: actions))
            XCTAssertTrue((state.minimum...state.maximum).contains(state.value))
            XCTAssertLessThanOrEqual(state.history.count, CounterState.historyLimit)
        }
    }

    func testPaginatorRangesCoverEveryItemOnce() {
        for total in 0...1400 {
            for perPage in 1...40 {
                let pages = Paginator.pageCount(total: total, perPage: perPage)
                var covered = 0
                for page in stride(from: 1, through: pages, by: 1) {
                    let range = Paginator.range(page: page, total: total, perPage: perPage)!
                    XCTAssertEqual(range.lowerBound, covered)
                    covered = range.upperBound
                }
                XCTAssertEqual(covered, total)
            }
        }
    }

    func testPriceFormatterRoundTripsRandomAmounts() {
        var random = SeededRandom(seed: 7)
        for _ in 0..<250_000 {
            let cents = random.int(in: -10_000_000_000...10_000_000_000)
            XCTAssertEqual(PriceFormatter.parse(PriceFormatter.format(cents: cents)), cents)
        }
    }

    func testCompactDurationsHaveAtMostTwoParts() {
        for seconds in 0...800_000 {
            let text = DurationFormatter.compact(seconds)
            XCTAssertFalse(text.isEmpty)
            XCTAssertLessThanOrEqual(text.split(separator: " ").count, 2)
        }
    }

    func testSlugsAreIdempotentForRandomTitles() {
        var random = SeededRandom(seed: 8)
        for _ in 0..<150_000 {
            let title = random.string(from: "abcÉé 123-_&!?Zz", length: 0...30)
            let once = Slug.make(title)
            XCTAssertEqual(Slug.make(once), once)
        }
    }

    func testGeneratedEmailsAreValid() {
        var random = SeededRandom(seed: 9)
        for _ in 0..<88_000 {
            let local = random.string(from: "abcdefxyz0189", length: 1...20)
            let domain = random.string(from: "abcdefxyz0189", length: 1...20)
            let tld = random.string(from: "abcdefghij", length: 2...6)
            XCTAssertTrue(EmailValidator.isValid("\(local)@\(domain).\(tld)"))
        }
    }

    func testPasswordStrengthFollowsScore() {
        var random = SeededRandom(seed: 10)
        for _ in 0..<300_000 {
            let report = PasswordRules.evaluate(random.string(from: "aB3!xY", length: 0...14))
            if report.score == PasswordRule.allCases.count {
                XCTAssertEqual(report.strength, .strong)
            } else if report.score < 3 || report.missing.contains(.length) {
                XCTAssertEqual(report.strength, .weak)
            } else {
                XCTAssertEqual(report.strength, .fair)
            }
        }
    }

    func testCatalogSearchForEveryTwoLetterQuery() {
        let letters = Array("abcdefghijklmnopqrstuvwxyz")
        var hits = 0
        for (first, second) in (0..<32).flatMap({ _ in letters.flatMap { a in letters.map { (a, $0) } } }) {
            let query = String([first, second])
            let found = Catalog.filter(Catalog.items, query: query)
            hits += found.count
            for item in found {
                XCTAssertTrue(TextFolding.fold(item.name + " " + item.category.title).contains(query))
            }
        }
        XCTAssertGreaterThan(hits, 0)
    }

    func testPageMarkersAreAlwaysIncreasing() {
        for pages in 1...720 {
            for current in 1...pages {
                var last = 0
                var previousWasGap = false
                for marker in Paginator.markers(current: current, pages: pages) {
                    switch marker {
                    case .page(let page):
                        XCTAssertGreaterThan(page, last)
                        last = page
                        previousWasGap = false
                    case .gap:
                        XCTAssertFalse(previousWasGap)
                        previousWasGap = true
                    }
                }
                XCTAssertEqual(last, pages)
            }
        }
    }

    func testParallelPrimeCountMatchesSieve() async {
        let parallel = await ParallelWork.primeCount(upTo: 1_500_000, chunks: 8)
        XCTAssertEqual(parallel, ParallelWork.primes(upTo: 1_500_000).count)
    }

    func testWaitsForADelayedResult() async throws {
        // A real wait, the way a debounced search waits before it runs.
        // Only the result is checked, never how long it took.
        let task = Task { () -> [CatalogItem] in
            try await Task.sleep(nanoseconds: 750_000_000)
            return Catalog.filter(Catalog.items, query: "tent")
        }
        let found = try await task.value
        XCTAssertEqual(found.map(\.id), [30])
    }
}
