import Foundation

enum ExpressionError: Error, Equatable {
    case empty
    case unexpectedCharacter(Character, at: Int)
    case unexpectedEnd
    case unexpectedToken(String, at: Int)
    case divisionByZero
}

/// A tiny calculator: numbers, + - * / % ^, unary minus and parentheses.
/// `^` binds tightest and is right-associative; `-2^2` is `-(2^2)`.
enum ExpressionParser {
    static func evaluate(_ text: String) throws -> Double {
        var parser = Parser(tokens: try tokenize(text))
        guard !parser.tokens.isEmpty else { throw ExpressionError.empty }
        let value = try parser.expression()
        if let extra = parser.peek {
            throw ExpressionError.unexpectedToken(extra.text, at: extra.position)
        }
        return value
    }

    struct Token: Equatable {
        enum Kind: Equatable {
            case number(Double)
            case op(Character)
            case open
            case close
        }

        let kind: Kind
        let text: String
        let position: Int
    }

    static func tokenize(_ text: String) throws -> [Token] {
        var tokens: [Token] = []
        let characters = Array(text)
        var index = 0
        while index < characters.count {
            let character = characters[index]
            if character.isWhitespace {
                index += 1
            } else if character.isASCIIDigit || character == "." {
                let start = index
                var seenDot = false
                while index < characters.count, characters[index].isASCIIDigit || characters[index] == "." {
                    if characters[index] == "." {
                        if seenDot { throw ExpressionError.unexpectedCharacter(".", at: index) }
                        seenDot = true
                    }
                    index += 1
                }
                let literal = String(characters[start..<index])
                guard literal != ".", let value = Double(literal) else {
                    throw ExpressionError.unexpectedCharacter(".", at: start)
                }
                tokens.append(Token(kind: .number(value), text: literal, position: start))
            } else if "+-*/%^".contains(character) {
                tokens.append(Token(kind: .op(character), text: String(character), position: index))
                index += 1
            } else if character == "(" {
                tokens.append(Token(kind: .open, text: "(", position: index))
                index += 1
            } else if character == ")" {
                tokens.append(Token(kind: .close, text: ")", position: index))
                index += 1
            } else {
                throw ExpressionError.unexpectedCharacter(character, at: index)
            }
        }
        return tokens
    }

    private struct Parser {
        let tokens: [Token]
        var index = 0

        var peek: Token? { index < tokens.count ? tokens[index] : nil }

        mutating func next() throws -> Token {
            guard let token = peek else { throw ExpressionError.unexpectedEnd }
            index += 1
            return token
        }

        mutating func expression() throws -> Double {
            var value = try term()
            while let token = peek, case .op(let op) = token.kind, op == "+" || op == "-" {
                index += 1
                let rhs = try term()
                value = op == "+" ? value + rhs : value - rhs
            }
            return value
        }

        mutating func term() throws -> Double {
            var value = try unary()
            while let token = peek, case .op(let op) = token.kind, op == "*" || op == "/" || op == "%" {
                index += 1
                let rhs = try unary()
                switch op {
                case "*":
                    value *= rhs
                case "/":
                    guard rhs != 0 else { throw ExpressionError.divisionByZero }
                    value /= rhs
                default:
                    guard rhs != 0 else { throw ExpressionError.divisionByZero }
                    value = value.truncatingRemainder(dividingBy: rhs)
                }
            }
            return value
        }

        mutating func unary() throws -> Double {
            if let token = peek, case .op(let op) = token.kind, op == "-" || op == "+" {
                index += 1
                let value = try unary()
                return op == "-" ? -value : value
            }
            return try power()
        }

        mutating func power() throws -> Double {
            let base = try primary()
            if let token = peek, case .op("^") = token.kind {
                index += 1
                let exponent = try unary()
                return pow(base, exponent)
            }
            return base
        }

        mutating func primary() throws -> Double {
            let token = try next()
            switch token.kind {
            case .number(let value):
                return value
            case .open:
                let value = try expression()
                let close = try next()
                guard close.kind == .close else {
                    throw ExpressionError.unexpectedToken(close.text, at: close.position)
                }
                return value
            default:
                throw ExpressionError.unexpectedToken(token.text, at: token.position)
            }
        }
    }
}
