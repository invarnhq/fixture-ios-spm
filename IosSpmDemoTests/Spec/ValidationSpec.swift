import Testing
@testable import IosSpmDemo

@Suite("Email")
struct EmailSpec {
    @Test(arguments: [
        "ada@example.com",
        "a@b.co",
        "first.last@example.org",
        "first+tag@example.com",
        "under_score@example.com",
        "percent%sign@example.com",
        "dash-name@example.com",
        "digits123@example.com",
        "UPPER@EXAMPLE.COM",
        "x@sub.domain.example.com",
        "x@my-host.example.net",
        "x@123.example.io",
    ])
    func accepts(_ email: String) {
        #expect(EmailValidator.isValid(email))
    }

    @Test(arguments: [
        "",
        "plain",
        "@example.com",
        "ada@",
        "ada@example",
        "ada@@example.com",
        "ada@ex@ample.com",
        ".ada@example.com",
        "ada.@example.com",
        "a..da@example.com",
        "ada@-example.com",
        "ada@example-.com",
        "ada@example..com",
        "ada@example.c",
        "ada@example.c0m",
        "ada lovelace@example.com",
        "adä@example.com",
        "ada@exämple.com",
        "ada@.example.com",
        "ada@example.com.",
    ])
    func rejects(_ email: String) {
        #expect(!EmailValidator.isValid(email))
    }

    @Test func rejectsVeryLongAddress() {
        let local = String(repeating: "a", count: 64)
        let domain = String(repeating: "b", count: 63)
        let email = "\(local)@\(domain).\(domain).\(domain).com"
        #expect(email.count > 254)
        #expect(!EmailValidator.isValid(email))
    }

    @Test func rejectsTooLongLocalPart() {
        #expect(!EmailValidator.isValid(String(repeating: "a", count: 65) + "@example.com"))
    }
}

@Suite("Password rules")
struct PasswordSpec {
    @Test(arguments: [
        ("", PasswordStrength.weak),
        ("abc", .weak),
        ("abcdefgh", .weak),
        ("abcdefg1", .fair),
        ("Abcdefg1", .fair),
        ("abcdef1!", .fair),
        ("ABCDEF1!", .fair),
        ("Abcdefg!", .fair),
        ("Abcdef1!", .strong),
        ("Correct-Horse-9", .strong),
        ("Ab1!", .weak),
        ("ALLUPPERCASE", .weak),
        ("12345678", .weak),
        ("!!!!!!!!", .weak),
        ("Analytic4l!", .strong),
    ])
    func strength(_ password: String, _ expected: PasswordStrength) {
        #expect(PasswordRules.evaluate(password).strength == expected)
    }

    @Test func emptyPasswordMissesEveryRule() {
        #expect(PasswordRules.evaluate("").missing == PasswordRule.allCases)
    }

    @Test func strongPasswordMissesNothing() {
        #expect(PasswordRules.evaluate("Abcdef1!").missing.isEmpty)
    }

    @Test func reportsMissingDigitAndSymbol() {
        #expect(PasswordRules.evaluate("Abcdefgh").missing == [.digit, .symbol])
    }

    @Test(arguments: PasswordRule.allCases)
    func everyRuleHasText(_ rule: PasswordRule) {
        #expect(!rule.rawValue.isEmpty)
    }

    @Test func strengthsAreOrdered() {
        #expect(PasswordStrength.weak < .fair)
        #expect(PasswordStrength.fair < .strong)
    }

    @Test(arguments: [PasswordStrength.weak, .fair, .strong])
    func strengthHasTitle(_ strength: PasswordStrength) {
        #expect(["Weak", "Fair", "Strong"].contains(strength.title))
    }
}

@Suite("Sign-up form")
struct SignUpFormSpec {
    static let valid = SignUpForm(name: "Ada Lovelace", email: "ada@example.com", password: "Analytic4l!", age: "36")

    @Test func validFormHasNoErrors() {
        #expect(Self.valid.validate().isEmpty)
        #expect(Self.valid.isValid)
    }

    @Test func emptyFormFlagsEveryField() {
        #expect(Set(SignUpForm().validate().keys) == Set(SignUpField.allCases))
    }

    @Test(arguments: ["", "   ", "\n"])
    func blankNameIsAnError(_ name: String) {
        var form = Self.valid
        form.name = name
        #expect(form.validate()[.name] == "Enter your name.")
    }

    @Test func longNameIsAnError() {
        var form = Self.valid
        form.name = String(repeating: "x", count: 41)
        #expect(form.validate()[.name] == "Use 40 characters or fewer.")
    }

    @Test func fortyCharacterNameIsFine() {
        var form = Self.valid
        form.name = String(repeating: "x", count: 40)
        #expect(form.validate()[.name] == nil)
    }

    @Test func emptyEmail() {
        var form = Self.valid
        form.email = ""
        #expect(form.validate()[.email] == "Enter your email.")
    }

    @Test func badEmail() {
        var form = Self.valid
        form.email = "ada@"
        #expect(form.validate()[.email] == "That email does not look right.")
    }

    @Test func emailIsTrimmed() {
        var form = Self.valid
        form.email = "  ada@example.com "
        #expect(form.validate()[.email] == nil)
    }

    @Test func weakPassword() {
        var form = Self.valid
        form.password = "short"
        #expect(form.validate()[.password] == "Choose a stronger password.")
    }

    @Test(arguments: ["13", "36", "120", " 40 "])
    func acceptedAges(_ age: String) {
        var form = Self.valid
        form.age = age
        #expect(form.validate()[.age] == nil)
    }

    @Test(arguments: ["12", "121", "0", "999"])
    func agesOutOfRange(_ age: String) {
        var form = Self.valid
        form.age = age
        #expect(form.validate()[.age] == "Age must be between 13 and 120.")
    }

    @Test(arguments: ["", "abc", "-5", "+20", "3.5", "1e2"])
    func agesThatAreNotWholeYears(_ age: String) {
        var form = Self.valid
        form.age = age
        #expect(form.validate()[.age] == "Enter your age in whole years.")
    }

    @Test(arguments: [("Ada Lovelace", "Welcome, Ada!"), ("  Grace  Hopper ", "Welcome, Grace!"), ("Linus", "Welcome, Linus!")])
    func greetingUsesFirstName(_ name: String, _ expected: String) {
        var form = Self.valid
        form.name = name
        #expect(form.greeting == expected)
    }
}
