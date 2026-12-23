import XCTest
@testable import IosSpmDemo

final class PriceFormatterTests: XCTestCase {
    func testZero() { XCTAssertEqual(PriceFormatter.format(cents: 0), "$0.00") }
    func testSingleCent() { XCTAssertEqual(PriceFormatter.format(cents: 5), "$0.05") }
    func testUnderADollar() { XCTAssertEqual(PriceFormatter.format(cents: 99), "$0.99") }
    func testOneDollar() { XCTAssertEqual(PriceFormatter.format(cents: 100), "$1.00") }
    func testJustUnderAThousand() { XCTAssertEqual(PriceFormatter.format(cents: 99_999), "$999.99") }
    func testOneThousand() { XCTAssertEqual(PriceFormatter.format(cents: 100_000), "$1,000.00") }
    func testGroupsThousands() { XCTAssertEqual(PriceFormatter.format(cents: 123_456), "$1,234.56") }
    func testMillions() { XCTAssertEqual(PriceFormatter.format(cents: 100_000_000), "$1,000,000.00") }
    func testNegative() { XCTAssertEqual(PriceFormatter.format(cents: -250), "-$2.50") }
    func testNegativeCents() { XCTAssertEqual(PriceFormatter.format(cents: -5), "-$0.05") }
    func testOtherSymbol() { XCTAssertEqual(PriceFormatter.format(cents: 1999, symbol: "€"), "€19.99") }

    func testSmallestInt() {
        XCTAssertEqual(PriceFormatter.format(cents: Int.min), "-$92,233,720,368,547,758.08")
    }

    func testLargestInt() {
        XCTAssertEqual(PriceFormatter.format(cents: Int.max), "$92,233,720,368,547,758.07")
    }

    func testGroupedValues() {
        XCTAssertEqual(PriceFormatter.grouped(0), "0")
        XCTAssertEqual(PriceFormatter.grouped(999), "999")
        XCTAssertEqual(PriceFormatter.grouped(1000), "1,000")
        XCTAssertEqual(PriceFormatter.grouped(1_234_567), "1,234,567")
    }

    func testParseFormatted() { XCTAssertEqual(PriceFormatter.parse("$1,234.56"), 123_456) }
    func testParseOneDecimal() { XCTAssertEqual(PriceFormatter.parse("1234.5"), 123_450) }
    func testParseWholeDollars() { XCTAssertEqual(PriceFormatter.parse("12"), 1200) }
    func testParseNegative() { XCTAssertEqual(PriceFormatter.parse("-$3"), -300) }
    func testParseCents() { XCTAssertEqual(PriceFormatter.parse("$0.07"), 7) }
    func testParseTrimsSpaces() { XCTAssertEqual(PriceFormatter.parse("  $4.20 "), 420) }
    func testParseLargestInt() { XCTAssertEqual(PriceFormatter.parse("$92,233,720,368,547,758.07"), Int.max) }
    func testParseOverflowIsNil() { XCTAssertNil(PriceFormatter.parse("92233720368547758.08")) }

    func testParseRejectsGarbage() {
        for text in ["", "$", "abc", "1.234", "1,23", "12,3456", "$1.2.3", "$.50", "1e5", "--1", "1.", ",100", "$1 000"] {
            XCTAssertNil(PriceFormatter.parse(text), "\(text) should not parse")
        }
    }

    func testRoundTripForSampleValues() {
        for cents in [0, 1, 10, 99, 100, 101, 999, 1000, 12_345, 999_999, 1_000_000, -1, -12_345] {
            XCTAssertEqual(PriceFormatter.parse(PriceFormatter.format(cents: cents)), cents)
        }
    }
}

final class DurationFormatterTests: XCTestCase {
    func testClockZero() { XCTAssertEqual(DurationFormatter.clock(0), "0:00") }
    func testClockSeconds() { XCTAssertEqual(DurationFormatter.clock(5), "0:05") }
    func testClockUnderAMinute() { XCTAssertEqual(DurationFormatter.clock(59), "0:59") }
    func testClockOneMinute() { XCTAssertEqual(DurationFormatter.clock(60), "1:00") }
    func testClockMinutesAndSeconds() { XCTAssertEqual(DurationFormatter.clock(123), "2:03") }
    func testClockJustUnderAnHour() { XCTAssertEqual(DurationFormatter.clock(3599), "59:59") }
    func testClockOneHour() { XCTAssertEqual(DurationFormatter.clock(3600), "1:00:00") }
    func testClockHoursMinutesSeconds() { XCTAssertEqual(DurationFormatter.clock(3723), "1:02:03") }
    func testClockADay() { XCTAssertEqual(DurationFormatter.clock(86_400), "24:00:00") }
    func testClockNegative() { XCTAssertEqual(DurationFormatter.clock(-65), "-1:05") }

    func testCompactZero() { XCTAssertEqual(DurationFormatter.compact(0), "0s") }
    func testCompactSeconds() { XCTAssertEqual(DurationFormatter.compact(45), "45s") }
    func testCompactOneMinute() { XCTAssertEqual(DurationFormatter.compact(60), "1m") }
    func testCompactMinutesAndSeconds() { XCTAssertEqual(DurationFormatter.compact(125), "2m 5s") }
    func testCompactOneHour() { XCTAssertEqual(DurationFormatter.compact(3600), "1h") }
    func testCompactHoursAndMinutes() { XCTAssertEqual(DurationFormatter.compact(3720), "1h 2m") }
    func testCompactDropsSecondsWhenMinutesAreZero() { XCTAssertEqual(DurationFormatter.compact(3601), "1h") }
    func testCompactShowsTwoLargestUnits() { XCTAssertEqual(DurationFormatter.compact(90_061), "1d 1h") }
    func testCompactDayAndZeroHours() { XCTAssertEqual(DurationFormatter.compact(86_460), "1d") }
    func testCompactNegative() { XCTAssertEqual(DurationFormatter.compact(-125), "-2m 5s") }
    func testCompactTwoHours() { XCTAssertEqual(DurationFormatter.compact(7322), "2h 2m") }
}
