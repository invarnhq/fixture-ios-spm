import Testing
@testable import IosSpmDemo

@Suite("Expression parser")
struct ExpressionParserSpec {
    struct Case: CustomTestStringConvertible, Sendable {
        let text: String
        let value: Double
        var testDescription: String { "\(text) = \(value)" }
    }

    static let evaluations: [Case] = [
        Case(text: "0", value: 0),
        Case(text: "42", value: 42),
        Case(text: "3.5", value: 3.5),
        Case(text: ".5", value: 0.5),
        Case(text: "7.", value: 7),
        Case(text: "1 + 2", value: 3),
        Case(text: "10 - 4", value: 6),
        Case(text: "6 * 7", value: 42),
        Case(text: "9 / 3", value: 3),
        Case(text: "7 / 2", value: 3.5),
        Case(text: "10 % 4", value: 2),
        Case(text: "2 ^ 10", value: 1024),
        Case(text: "1 + 2 * 3", value: 7),
        Case(text: "(1 + 2) * 3", value: 9),
        Case(text: "10 - 4 - 3", value: 3),
        Case(text: "100 / 10 / 5", value: 2),
        Case(text: "2 ^ 3 ^ 2", value: 512),
        Case(text: "(2 ^ 3) ^ 2", value: 64),
        Case(text: "-5", value: -5),
        Case(text: "--5", value: 5),
        Case(text: "+5", value: 5),
        Case(text: "-2 ^ 2", value: -4),
        Case(text: "(-2) ^ 2", value: 4),
        Case(text: "2 ^ -1", value: 0.5),
        Case(text: "3 - -3", value: 6),
        Case(text: "2 * -3", value: -6),
        Case(text: "((((1))))", value: 1),
        Case(text: "(1 + (2 * (3 + 4)))", value: 15),
        Case(text: "  8   /  ( 3 - 1 ) ", value: 4),
        Case(text: "1+2*3-4/2", value: 5),
        Case(text: "2 * 3 % 4", value: 2),
        Case(text: "-7 % 3", value: -1),
        Case(text: "7.5 % 2", value: 1.5),
        Case(text: "0.1 * 10", value: 1),
        Case(text: "007", value: 7),
        Case(text: "1000000 * 1000000", value: 1e12),
        Case(text: "4 ^ 0.5", value: 2),
        Case(text: "0 ^ 0", value: 1),
        Case(text: "(3 + 4) * (5 - 2) / 7", value: 3),
        Case(text: "1 - 1 - 1 - 1", value: -2),
    ]

    @Test("Evaluates", arguments: evaluations)
    func evaluates(_ example: Case) throws {
        let result = try ExpressionParser.evaluate(example.text)
        #expect(abs(result - example.value) < 1e-9)
    }

    static let failures: [(String, ExpressionError)] = [
        ("", .empty),
        ("   ", .empty),
        ("1 +", .unexpectedEnd),
        ("(", .unexpectedEnd),
        ("(1 + 2", .unexpectedEnd),
        ("1 + 2)", .unexpectedToken(")", at: 5)),
        ("1 2", .unexpectedToken("2", at: 2)),
        ("* 3", .unexpectedToken("*", at: 0)),
        ("()", .unexpectedToken(")", at: 1)),
        ("2 * / 3", .unexpectedToken("/", at: 4)),
        ("1 / 0", .divisionByZero),
        ("5 % 0", .divisionByZero),
        ("1 / (2 - 2)", .divisionByZero),
        ("1 + a", .unexpectedCharacter("a", at: 4)),
        ("1.2.3", .unexpectedCharacter(".", at: 3)),
        (".", .unexpectedCharacter(".", at: 0)),
        ("2 $ 3", .unexpectedCharacter("$", at: 2)),
        ("(1))", .unexpectedToken(")", at: 3)),
    ]

    @Test("Rejects", arguments: failures)
    func rejects(_ text: String, _ expected: ExpressionError) {
        #expect(throws: expected) {
            try ExpressionParser.evaluate(text)
        }
    }

    @Test func tokenizesNumbersOperatorsAndParentheses() throws {
        let tokens = try ExpressionParser.tokenize("(12 + 3.5)*2")
        #expect(tokens.map(\.text) == ["(", "12", "+", "3.5", ")", "*", "2"])
        #expect(tokens.map(\.position) == [0, 1, 4, 6, 9, 10, 11])
    }

    @Test func tokenizingEmptyTextGivesNoTokens() throws {
        #expect(try ExpressionParser.tokenize("").isEmpty)
    }

    @Test func whitespaceDoesNotChangeTheResult() throws {
        #expect(try ExpressionParser.evaluate("1+2*3") == ExpressionParser.evaluate(" 1 + 2 * 3 "))
    }

    @Test(arguments: 1...12)
    func powersOfTwo(_ exponent: Int) throws {
        #expect(try ExpressionParser.evaluate("2 ^ \(exponent)") == Double(1 << exponent))
    }

    @Test(arguments: [(3, 4), (10, 7), (0, 9), (25, 25), (-8, 3)])
    func additionCommutes(_ a: Int, _ b: Int) throws {
        #expect(try ExpressionParser.evaluate("\(a) + \(b)") == ExpressionParser.evaluate("\(b) + \(a)"))
    }

    @Test(arguments: [(3, 4), (10, 7), (0, 9), (25, 25), (-8, 3)])
    func multiplicationCommutes(_ a: Int, _ b: Int) throws {
        #expect(try ExpressionParser.evaluate("\(a) * (\(b))") == ExpressionParser.evaluate("\(b) * (\(a))"))
    }
}
