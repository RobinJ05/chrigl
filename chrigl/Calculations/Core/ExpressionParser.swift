import Foundation

/// Pratt parser driven by the operator, function, and constant definitions.
nonisolated struct ExpressionParser {
    private enum OperatorRole {
        case prefix
        case postfix(PostfixOperatorDefinition)
        case infix(InfixOperatorDefinition)
        case none
    }

    private static let maximumNestingDepth = 64

    private let tokens: [MathToken]
    private let features: MathFeatureSet
    private var index = 0
    private var depth = 0

    init(tokens: [MathToken], features: MathFeatureSet) {
        self.tokens = tokens
        self.features = features
    }

    mutating func parse() throws -> MathExpression {
        let expression = try parseExpression(minimumBindingPower: 0)
        guard current.kind == .end else {
            throw MathSyntaxError.unexpectedToken(position: current.position)
        }
        return expression
    }

    private mutating func parseExpression(minimumBindingPower: Int) throws -> MathExpression {
        depth += 1
        defer { depth -= 1 }
        guard depth <= Self.maximumNestingDepth else {
            throw MathSyntaxError.nestingTooDeep
        }

        var lhs = try parsePrefix()

        while true {
            switch current.kind {
            case let .operatorSymbol(symbol):
                let role = operatorRole(for: symbol)
                switch role {
                case let .postfix(definition):
                    guard definition.bindingPower > minimumBindingPower else { return lhs }
                    advance()
                    lhs = .postfix(definition, lhs)
                case let .infix(definition):
                    guard definition.bindingPower > minimumBindingPower else { return lhs }
                    advance()
                    let rightMinimum = definition.associativity == .right
                        ? definition.bindingPower - 1
                        : definition.bindingPower
                    let rhs = try parseExpression(minimumBindingPower: rightMinimum)
                    lhs = .infix(definition, lhs, rhs)
                case .prefix, .none:
                    return lhs
                }

            default:
                if canStartImplicitMultiplication(current.kind),
                   OperatorBindingPower.multiplicative > minimumBindingPower {
                    let rhs = try parseExpression(minimumBindingPower: OperatorBindingPower.multiplicative)
                    lhs = .implicitMultiplication(lhs, rhs)
                    continue
                }
                return lhs
            }
        }
    }

    private mutating func parsePrefix() throws -> MathExpression {
        let token = current

        switch token.kind {
        case let .number(value):
            advance()
            return .number(value)

        case let .identifier(name):
            if peekKind(offset: 1) == .leftParen, features.functionOverloads(named: name) != nil {
                return try parseFunctionCall(name: name, position: token.position)
            }
            if let value = features.constant(named: name) {
                advance()
                return .constant(value)
            }
            throw MathSyntaxError.unknownName(name, position: token.position)

        case .leftParen:
            advance()
            let expression = try parseExpression(minimumBindingPower: 0)
            guard current.kind == .rightParen else {
                throw MathSyntaxError.unexpectedToken(position: current.position)
            }
            advance()
            return expression

        case let .operatorSymbol(symbol):
            guard let definition = features.prefixOperator(symbol: symbol) else {
                throw MathSyntaxError.unexpectedToken(position: token.position)
            }
            advance()
            let operand = try parseExpression(minimumBindingPower: definition.bindingPower)
            return .prefix(definition, operand)

        case .rightParen, .argumentSeparator:
            throw MathSyntaxError.unexpectedToken(position: token.position)

        case .end:
            throw MathSyntaxError.unexpectedEnd
        }
    }

    private mutating func parseFunctionCall(name: String, position: Int) throws -> MathExpression {
        advance() // identifier
        advance() // left parenthesis

        var arguments: [MathExpression] = []
        if current.kind == .rightParen {
            advance()
        } else {
            while true {
                arguments.append(try parseExpression(minimumBindingPower: 0))

                switch current.kind {
                case .argumentSeparator:
                    advance()
                    continue
                case .rightParen:
                    advance()
                    guard let definition = features.function(named: name, argumentCount: arguments.count) else {
                        throw MathSyntaxError.wrongArgumentCount(name: name, count: arguments.count)
                    }
                    return .function(definition, arguments)
                default:
                    throw MathSyntaxError.unexpectedToken(position: current.position)
                }
            }
        }

        guard let definition = features.function(named: name, argumentCount: arguments.count) else {
            throw MathSyntaxError.wrongArgumentCount(name: name, count: arguments.count)
        }
        return .function(definition, arguments)
    }

    private func operatorRole(for symbol: String) -> OperatorRole {
        let infix = features.infixOperator(symbol: symbol)
        let postfix = features.postfixOperator(symbol: symbol)

        if let infix, let postfix {
            // A dual-role symbol is modulo when a primary operand follows it,
            // and postfix percent otherwise. A leading '-' is treated as the
            // following additive operator, so `10%-2` is `(10%) - 2`.
            return canStartPrimary(peekKind(offset: 1)) ? .infix(infix) : .postfix(postfix)
        }
        if let postfix {
            return .postfix(postfix)
        }
        if let infix {
            return .infix(infix)
        }
        return .none
    }

    private func canStartPrimary(_ kind: MathToken.Kind) -> Bool {
        switch kind {
        case .number, .identifier, .leftParen:
            return true
        default:
            return false
        }
    }

    private func canStartImplicitMultiplication(_ kind: MathToken.Kind) -> Bool {
        switch kind {
        case .identifier, .leftParen:
            return true
        default:
            return false
        }
    }

    private var current: MathToken {
        tokens[index]
    }

    private func peekKind(offset: Int) -> MathToken.Kind {
        let target = index + offset
        guard target < tokens.count else { return .end }
        return tokens[target].kind
    }

    @discardableResult
    private mutating func advance() -> MathToken {
        let token = current
        if index < tokens.count - 1 {
            index += 1
        }
        return token
    }
}
