import Testing
@testable import IosSpmDemo

@Suite("Roman numerals")
struct RomanNumeralSpec {
    static let pairs: [(Int, String)] = [
        (1, "I"), (2, "II"), (3, "III"), (4, "IV"), (5, "V"), (6, "VI"), (9, "IX"), (10, "X"),
        (14, "XIV"), (19, "XIX"), (40, "XL"), (44, "XLIV"), (49, "XLIX"), (50, "L"), (90, "XC"),
        (99, "XCIX"), (100, "C"), (400, "CD"), (444, "CDXLIV"), (500, "D"), (900, "CM"),
        (1000, "M"), (1987, "MCMLXXXVII"), (1994, "MCMXCIV"), (2024, "MMXXIV"), (3999, "MMMCMXCIX"),
    ]

    @Test(arguments: pairs)
    func encodes(_ number: Int, _ numeral: String) {
        #expect(RomanNumeral.encode(number) == numeral)
    }

    @Test(arguments: pairs)
    func decodes(_ number: Int, _ numeral: String) {
        #expect(RomanNumeral.decode(numeral) == number)
    }

    @Test(arguments: [0, -1, 4000, 10_000])
    func refusesOutOfRange(_ number: Int) {
        #expect(RomanNumeral.encode(number) == nil)
    }

    @Test(arguments: ["", "IIII", "VV", "IC", "IL", "XM", "MMMM", "ABC", "iv", "IIV", "VX"])
    func refusesNonCanonical(_ text: String) {
        #expect(RomanNumeral.decode(text) == nil)
    }
}

@Suite("Luhn")
struct LuhnSpec {
    @Test(arguments: [
        "79927398713",
        "4539 1488 0343 6467",
        "4111 1111 1111 1111",
        "5555 5555 5555 4444",
        "378282246310005",
        "6011111111111117",
        "00",
        "18",
    ])
    func accepts(_ number: String) {
        #expect(Luhn.isValid(number))
    }

    @Test(arguments: [
        "79927398710",
        "4111 1111 1111 1112",
        "1234567812345678",
        "0",
        "",
        "12a4",
        "4111-1111-1111-1111",
        "19",
    ])
    func rejects(_ number: String) {
        #expect(!Luhn.isValid(number))
    }

    @Test(arguments: [("7992739871", 3), ("411111111111111", 1), ("1", 8), ("0", 0)])
    func checkDigit(_ payload: String, _ digit: Int) {
        #expect(Luhn.checkDigit(for: payload) == digit)
    }

    @Test(arguments: ["", "12x"])
    func checkDigitNeedsDigits(_ payload: String) {
        #expect(Luhn.checkDigit(for: payload) == nil)
    }
}

@Suite("Semantic versions")
struct SemanticVersionSpec {
    @Test(arguments: [
        "0.0.0", "1.2.3", "10.20.30", "1.0.0-alpha", "1.0.0-alpha.1", "1.0.0-0.3.7",
        "1.0.0-x.7.z.92", "1.0.0+20130313144700", "1.0.0-beta+exp.sha.5114f85", "1.0.0-rc.1+build.1",
    ])
    func parsesAndPrintsBack(_ text: String) throws {
        let version = try #require(SemanticVersion(text))
        #expect(version.description == text)
    }

    @Test(arguments: [
        "", "1", "1.2", "1.2.3.4", "01.2.3", "1.02.3", "1.2.03", "a.b.c", "1.2.3-", "1.2.3+",
        "1.2.3-01", "1.2.3-a..b", "-1.2.3", "1.2.3-β", " 1.2.3",
    ])
    func refuses(_ text: String) {
        #expect(SemanticVersion(text) == nil)
    }

    /// The precedence list straight from the semver spec, lowest first.
    static let ordered = [
        "1.0.0-alpha", "1.0.0-alpha.1", "1.0.0-alpha.beta", "1.0.0-beta", "1.0.0-beta.2",
        "1.0.0-beta.11", "1.0.0-rc.1", "1.0.0", "1.0.1", "1.1.0", "2.0.0", "10.0.0",
    ]

    @Test(arguments: zip(ordered.dropLast(), ordered.dropFirst()))
    func ordersAdjacentPairs(_ lower: String, _ higher: String) throws {
        let a = try #require(SemanticVersion(lower))
        let b = try #require(SemanticVersion(higher))
        #expect(a < b)
        #expect(!(b < a))
    }

    @Test func sortingShuffledListGivesSpecOrder() {
        let shuffled = [5, 0, 11, 3, 8, 1, 10, 6, 2, 9, 4, 7].map { Self.ordered[$0] }
        let sorted = shuffled.compactMap(SemanticVersion.init).sorted().map(\.description)
        #expect(sorted == Self.ordered)
    }

    @Test func buildMetadataIsIgnoredForEquality() {
        #expect(SemanticVersion("1.0.0+a") == SemanticVersion("1.0.0+b"))
        #expect(Set([SemanticVersion("1.0.0+a")!, SemanticVersion("1.0.0+b")!]).count == 1)
    }

    @Test func prereleaseFlag() {
        #expect(SemanticVersion("1.0.0-rc.1")!.isPrerelease)
        #expect(!SemanticVersion("1.0.0")!.isPrerelease)
    }

    @Test(arguments: [
        ("1.2.3", "2.0.0", "1.3.0", "1.2.4"),
        ("0.9.9-beta", "1.0.0", "0.10.0", "0.9.10"),
        ("3.0.0+build", "4.0.0", "3.1.0", "3.0.1"),
    ])
    func bumps(_ start: String, _ major: String, _ minor: String, _ patch: String) throws {
        let version = try #require(SemanticVersion(start))
        #expect(version.bumpingMajor().description == major)
        #expect(version.bumpingMinor().description == minor)
        #expect(version.bumpingPatch().description == patch)
    }
}

@Suite("Slugs")
struct SlugSpec {
    @Test(arguments: [
        ("Hello World", "hello-world"),
        ("  Leading and trailing  ", "leading-and-trailing"),
        ("Crème Brûlée Torch", "creme-brulee-torch"),
        ("Café Table", "cafe-table"),
        ("Tools & Garden", "tools-garden"),
        ("multiple   spaces", "multiple-spaces"),
        ("dash--dash", "dash-dash"),
        ("Already-a-slug", "already-a-slug"),
        ("UPPER lower 123", "upper-lower-123"),
        ("!!!", ""),
        ("", ""),
        ("a/b\\c", "a-b-c"),
        ("Version 2.0", "version-2-0"),
        ("emoji 🚀 rocket", "emoji-rocket"),
    ])
    func makesSlug(_ title: String, _ slug: String) {
        #expect(Slug.make(title) == slug)
    }

    @Test(arguments: Catalog.items.map(\.name))
    func catalogNamesMakeCleanSlugs(_ name: String) {
        let slug = Slug.make(name)
        #expect(!slug.isEmpty)
        #expect(!slug.hasPrefix("-") && !slug.hasSuffix("-"))
        #expect(!slug.contains("--"))
        #expect(slug.allSatisfy { $0 == "-" || ($0.isASCII && ($0.isLowercase || $0.isNumber)) })
    }

    @Test func truncatesWithoutTrailingDash() {
        #expect(Slug.make("abcd efgh", maxLength: 5) == "abcd")
    }

    @Test func slugOfSlugIsUnchanged() {
        let once = Slug.make("Some Title: Part 2")
        #expect(Slug.make(once) == once)
    }
}

@Suite("Price formatting")
struct PriceSpec {
    @Test(arguments: Catalog.items)
    func everyCatalogPriceRoundTrips(_ item: CatalogItem) {
        #expect(PriceFormatter.parse(PriceFormatter.format(cents: item.priceCents)) == item.priceCents)
    }

    @Test(arguments: [(1, "$0.01"), (10, "$0.10"), (1_000_000_00, "$1,000,000.00"), (12_34, "$12.34")])
    func formats(_ cents: Int, _ text: String) {
        #expect(PriceFormatter.format(cents: cents) == text)
    }
}
