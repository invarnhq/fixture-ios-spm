import Foundation

enum EmailValidator {
    static func isValid(_ email: String) -> Bool {
        guard email.count <= 254 else { return false }
        let parts = email.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return false }
        return isValidLocal(parts[0]) && isValidDomain(parts[1])
    }

    private static let localExtras: Set<Character> = [".", "_", "%", "+", "-"]

    private static func isValidLocal(_ local: Substring) -> Bool {
        guard (1...64).contains(local.count),
              !local.hasPrefix("."), !local.hasSuffix("."),
              !local.contains("..") else { return false }
        return local.allSatisfy { ($0.isASCII && ($0.isLetter || $0.isNumber)) || localExtras.contains($0) }
    }

    private static func isValidDomain(_ domain: Substring) -> Bool {
        let labels = domain.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count >= 2 else { return false }
        for label in labels {
            guard (1...63).contains(label.count),
                  !label.hasPrefix("-"), !label.hasSuffix("-"),
                  label.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") })
            else { return false }
        }
        guard let tld = labels.last, tld.count >= 2, tld.allSatisfy({ $0.isASCII && $0.isLetter }) else {
            return false
        }
        return true
    }
}

enum PasswordRule: String, CaseIterable {
    case length = "At least 8 characters"
    case uppercase = "An uppercase letter"
    case lowercase = "A lowercase letter"
    case digit = "A digit"
    case symbol = "A symbol"
}

enum PasswordStrength: Int, Comparable {
    case weak
    case fair
    case strong

    static func < (lhs: PasswordStrength, rhs: PasswordStrength) -> Bool { lhs.rawValue < rhs.rawValue }

    var title: String {
        switch self {
        case .weak: return "Weak"
        case .fair: return "Fair"
        case .strong: return "Strong"
        }
    }
}

struct PasswordReport: Equatable {
    let missing: [PasswordRule]
    var score: Int { PasswordRule.allCases.count - missing.count }
    var strength: PasswordStrength {
        if missing.contains(.length) || score < 3 { return .weak }
        return score == PasswordRule.allCases.count ? .strong : .fair
    }
}

enum PasswordRules {
    static func evaluate(_ password: String) -> PasswordReport {
        var missing: [PasswordRule] = []
        if password.count < 8 { missing.append(.length) }
        if !password.contains(where: { $0.isUppercase }) { missing.append(.uppercase) }
        if !password.contains(where: { $0.isLowercase }) { missing.append(.lowercase) }
        if !password.contains(where: \.isASCIIDigit) { missing.append(.digit) }
        if !password.contains(where: { !$0.isLetter && !$0.isNumber && !$0.isWhitespace }) { missing.append(.symbol) }
        return PasswordReport(missing: missing)
    }
}

enum SignUpField: String, CaseIterable, Hashable {
    case name
    case email
    case password
    case age
}

struct SignUpForm: Equatable {
    var name = ""
    var email = ""
    var password = ""
    var age = ""

    static let ageRange = 13...120

    /// Every problem with the form, keyed by field. Empty means the form can be sent.
    func validate() -> [SignUpField: String] {
        var errors: [SignUpField: String] = [:]
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedName.isEmpty {
            errors[.name] = "Enter your name."
        } else if trimmedName.count > 40 {
            errors[.name] = "Use 40 characters or fewer."
        }
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedEmail.isEmpty {
            errors[.email] = "Enter your email."
        } else if !EmailValidator.isValid(trimmedEmail) {
            errors[.email] = "That email does not look right."
        }
        if PasswordRules.evaluate(password).strength == .weak {
            errors[.password] = "Choose a stronger password."
        }
        let trimmedAge = age.trimmingCharacters(in: .whitespaces)
        if let value = Int(trimmedAge), trimmedAge.allSatisfy(\.isASCIIDigit) {
            if !Self.ageRange.contains(value) {
                errors[.age] = "Age must be between \(Self.ageRange.lowerBound) and \(Self.ageRange.upperBound)."
            }
        } else {
            errors[.age] = "Enter your age in whole years."
        }
        return errors
    }

    var isValid: Bool { validate().isEmpty }

    var greeting: String {
        let first = name.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: " ").first.map(String.init) ?? ""
        return "Welcome, \(first)!"
    }
}
