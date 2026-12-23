import Foundation

enum RomanNumeral {
    private static let table: [(Int, String)] = [
        (1000, "M"), (900, "CM"), (500, "D"), (400, "CD"),
        (100, "C"), (90, "XC"), (50, "L"), (40, "XL"),
        (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I"),
    ]

    static func encode(_ number: Int) -> String? {
        guard (1...3999).contains(number) else { return nil }
        var remaining = number
        var out = ""
        for (value, symbol) in table {
            while remaining >= value {
                out += symbol
                remaining -= value
            }
        }
        return out
    }

    /// Only canonical numerals are accepted ("IIII" and "IC" are not).
    static func decode(_ text: String) -> Int? {
        let values: [Character: Int] = ["I": 1, "V": 5, "X": 10, "L": 50, "C": 100, "D": 500, "M": 1000]
        let characters = Array(text)
        guard !characters.isEmpty else { return nil }
        var total = 0
        for (index, character) in characters.enumerated() {
            guard let value = values[character] else { return nil }
            if index + 1 < characters.count, let nextValue = values[characters[index + 1]], nextValue > value {
                total -= value
            } else {
                total += value
            }
        }
        return encode(total) == text ? total : nil
    }
}

enum Luhn {
    /// Digits with optional spaces, at least two digits.
    static func isValid(_ text: String) -> Bool {
        let stripped = text.filter { $0 != " " }
        guard stripped.count >= 2, stripped.allSatisfy(\.isASCIIDigit) else { return false }
        var sum = 0
        for (offset, character) in stripped.reversed().enumerated() {
            var digit = Int(character.asciiValue! - 48)
            if offset % 2 == 1 {
                digit *= 2
                if digit > 9 { digit -= 9 }
            }
            sum += digit
        }
        return sum % 10 == 0
    }

    /// The digit that makes `payload` valid when appended.
    static func checkDigit(for payload: String) -> Int? {
        guard !payload.isEmpty, payload.allSatisfy(\.isASCIIDigit) else { return nil }
        for candidate in 0...9 where isValid(payload + String(candidate)) {
            return candidate
        }
        return nil
    }
}

/// Semantic version: MAJOR.MINOR.PATCH[-prerelease][+build].
/// Build metadata is kept but ignored for ordering and equality.
struct SemanticVersion: Comparable, Hashable, CustomStringConvertible {
    let major: Int
    let minor: Int
    let patch: Int
    let prerelease: [String]
    let build: [String]

    init(major: Int, minor: Int, patch: Int, prerelease: [String] = [], build: [String] = []) {
        self.major = major
        self.minor = minor
        self.patch = patch
        self.prerelease = prerelease
        self.build = build
    }

    init?(_ text: String) {
        var rest = Substring(text)
        var build: [String] = []
        if let plus = rest.firstIndex(of: "+") {
            let buildText = rest[rest.index(after: plus)...]
            build = buildText.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
            guard build.allSatisfy(Self.isIdentifier) else { return nil }
            rest = rest[..<plus]
        }
        var prerelease: [String] = []
        if let dash = rest.firstIndex(of: "-") {
            let preText = rest[rest.index(after: dash)...]
            prerelease = preText.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
            guard prerelease.allSatisfy(Self.isIdentifier) else { return nil }
            for id in prerelease where id.allSatisfy(\.isASCIIDigit) && id.count > 1 && id.hasPrefix("0") {
                return nil
            }
            rest = rest[..<dash]
        }
        let core = rest.split(separator: ".", omittingEmptySubsequences: false)
        guard core.count == 3 else { return nil }
        var numbers: [Int] = []
        for part in core {
            guard !part.isEmpty, part.allSatisfy(\.isASCIIDigit),
                  part == "0" || !part.hasPrefix("0"),
                  let value = Int(part) else { return nil }
            numbers.append(value)
        }
        self.init(major: numbers[0], minor: numbers[1], patch: numbers[2], prerelease: prerelease, build: build)
    }

    private static func isIdentifier(_ text: String) -> Bool {
        !text.isEmpty && text.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }
    }

    var description: String {
        var out = "\(major).\(minor).\(patch)"
        if !prerelease.isEmpty { out += "-" + prerelease.joined(separator: ".") }
        if !build.isEmpty { out += "+" + build.joined(separator: ".") }
        return out
    }

    var isPrerelease: Bool { !prerelease.isEmpty }

    func bumpingMajor() -> SemanticVersion { SemanticVersion(major: major + 1, minor: 0, patch: 0) }
    func bumpingMinor() -> SemanticVersion { SemanticVersion(major: major, minor: minor + 1, patch: 0) }
    func bumpingPatch() -> SemanticVersion { SemanticVersion(major: major, minor: minor, patch: patch + 1) }

    static func == (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        lhs.major == rhs.major && lhs.minor == rhs.minor && lhs.patch == rhs.patch && lhs.prerelease == rhs.prerelease
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(major)
        hasher.combine(minor)
        hasher.combine(patch)
        hasher.combine(prerelease)
    }

    static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
        if lhs.patch != rhs.patch { return lhs.patch < rhs.patch }
        switch (lhs.prerelease.isEmpty, rhs.prerelease.isEmpty) {
        case (true, true): return false
        case (true, false): return false
        case (false, true): return true
        case (false, false): break
        }
        for (l, r) in zip(lhs.prerelease, rhs.prerelease) where l != r {
            let lNumber = l.allSatisfy(\.isASCIIDigit) ? Int(l) : nil
            let rNumber = r.allSatisfy(\.isASCIIDigit) ? Int(r) : nil
            switch (lNumber, rNumber) {
            case let (.some(a), .some(b)): return a < b
            case (.some, .none): return true
            case (.none, .some): return false
            case (.none, .none): return l < r
            }
        }
        return lhs.prerelease.count < rhs.prerelease.count
    }
}

enum Statistics {
    static func mean(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }

    /// Every value that appears the most often, ascending.
    static func modes(_ values: [Double]) -> [Double] {
        let counts = Dictionary(values.map { ($0, 1) }, uniquingKeysWith: +)
        guard let top = counts.values.max() else { return [] }
        return counts.filter { $0.value == top }.map(\.key).sorted()
    }

    /// Population variance.
    static func variance(_ values: [Double]) -> Double? {
        guard let mean = mean(values) else { return nil }
        return values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count)
    }

    static func standardDeviation(_ values: [Double]) -> Double? {
        variance(values).map { $0.squareRoot() }
    }

    /// Linear interpolation between closest ranks; `p` in 0...100.
    static func percentile(_ values: [Double], _ p: Double) -> Double? {
        guard !values.isEmpty, (0...100).contains(p) else { return nil }
        let sorted = values.sorted()
        let rank = p / 100 * Double(sorted.count - 1)
        let lower = Int(rank.rounded(.down))
        let upper = Int(rank.rounded(.up))
        let weight = rank - Double(lower)
        return sorted[lower] + (sorted[upper] - sorted[lower]) * weight
    }

    static func range(_ values: [Double]) -> Double? {
        guard let low = values.min(), let high = values.max() else { return nil }
        return high - low
    }
}
