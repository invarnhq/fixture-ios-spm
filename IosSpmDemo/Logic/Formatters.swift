import Foundation

/// Formats money held as whole cents. Written by hand so it never depends on
/// the device locale.
enum PriceFormatter {
    static func format(cents: Int, symbol: String = "$") -> String {
        let negative = cents < 0
        let magnitude = cents.magnitude
        let whole = magnitude / 100
        let fraction = magnitude % 100
        let fractionText = fraction < 10 ? "0\(fraction)" : "\(fraction)"
        return (negative ? "-" : "") + symbol + grouped(whole) + "." + fractionText
    }

    /// Parses "$1,234.56", "1234.5", "-$3" and similar back into cents.
    /// Commas must sit in proper groups of three.
    static func parse(_ text: String, symbol: String = "$") -> Int? {
        var body = Substring(text.trimmingCharacters(in: .whitespaces))
        var negative = false
        if body.hasPrefix("-") {
            negative = true
            body = body.dropFirst()
        }
        if body.hasPrefix(symbol) {
            body = body.dropFirst(symbol.count)
        }
        let parts = body.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 1 || parts.count == 2 else { return nil }
        let wholeText = String(parts[0])
        guard !wholeText.isEmpty, let whole = parseGrouped(wholeText) else { return nil }
        var fraction = 0
        if parts.count == 2 {
            let fractionText = parts[1]
            guard (1...2).contains(fractionText.count),
                  fractionText.allSatisfy(\.isASCIIDigit),
                  let value = Int(fractionText) else { return nil }
            fraction = fractionText.count == 1 ? value * 10 : value
        }
        let (scaled, overflow1) = whole.multipliedReportingOverflow(by: 100)
        let (total, overflow2) = scaled.addingReportingOverflow(fraction)
        guard !overflow1, !overflow2 else { return nil }
        return negative ? -total : total
    }

    static func grouped(_ value: UInt) -> String {
        let digits = String(value)
        var out = ""
        for (index, character) in digits.enumerated() {
            if index > 0, (digits.count - index) % 3 == 0 { out.append(",") }
            out.append(character)
        }
        return out
    }

    private static func parseGrouped(_ text: String) -> Int? {
        if !text.contains(",") {
            guard text.allSatisfy(\.isASCIIDigit) else { return nil }
            return Int(text)
        }
        let groups = text.split(separator: ",", omittingEmptySubsequences: false)
        guard let first = groups.first, (1...3).contains(first.count) else { return nil }
        for group in groups.dropFirst() where group.count != 3 { return nil }
        let joined = groups.joined()
        guard joined.allSatisfy(\.isASCIIDigit) else { return nil }
        return Int(joined)
    }
}

/// Formats a number of seconds for display.
enum DurationFormatter {
    /// "0:05", "2:03", "1:02:03".
    static func clock(_ seconds: Int) -> String {
        let sign = seconds < 0 ? "-" : ""
        let total = Int(seconds.magnitude)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return "\(sign)\(hours):\(pad(minutes)):\(pad(secs))"
        }
        return "\(sign)\(minutes):\(pad(secs))"
    }

    /// The two largest non-zero units: "0s", "45s", "2m 5s", "1h 2m", "3d 4h".
    static func compact(_ seconds: Int) -> String {
        let sign = seconds < 0 ? "-" : ""
        var remaining = Int(seconds.magnitude)
        if remaining == 0 { return "0s" }
        let units: [(String, Int)] = [("d", 86_400), ("h", 3600), ("m", 60), ("s", 1)]
        var parts: [String] = []
        for (suffix, size) in units {
            let amount = remaining / size
            remaining %= size
            if amount > 0 {
                parts.append("\(amount)\(suffix)")
            } else if !parts.isEmpty {
                // A zero unit between two shown units ends the run.
                break
            }
            if parts.count == 2 { break }
        }
        return sign + parts.joined(separator: " ")
    }

    private static func pad(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}

/// Turns titles into URL-friendly slugs.
enum Slug {
    static func make(_ text: String, maxLength: Int = 60) -> String {
        let folded = TextFolding.fold(text)
        var out = ""
        var pendingHyphen = false
        for scalar in folded.unicodeScalars {
            if scalar.isASCII, CharacterSet.alphanumerics.contains(scalar) {
                if pendingHyphen, !out.isEmpty { out.append("-") }
                pendingHyphen = false
                out.unicodeScalars.append(scalar)
            } else {
                pendingHyphen = true
            }
        }
        if out.count > maxLength {
            out = String(out.prefix(maxLength))
            while out.hasSuffix("-") { out.removeLast() }
        }
        return out
    }
}

extension Character {
    var isASCIIDigit: Bool {
        guard let ascii = asciiValue else { return false }
        return ascii >= 48 && ascii <= 57
    }
}
