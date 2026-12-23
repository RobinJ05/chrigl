import Foundation

typealias MathResult = Result<Double, CalculationFailure>
typealias OperatorResult = Result<MathValue, CalculationFailure>

/// A value flowing through the evaluator.
///
/// `isPercent` lets `+` and `-` recognize a directly attached postfix percent
/// while multiplication, division, and functions treat the value as a fraction.
nonisolated struct MathValue: Equatable, Sendable {
    let number: Double
    let isPercent: Bool

    init(number: Double, isPercent: Bool = false) {
        self.number = number
        self.isPercent = isPercent
    }
}

nonisolated struct ConstantDefinition: Sendable {
    let names: [String]
    let value: Double

    init(names: [String], value: Double) {
        self.names = names
        self.value = value
    }

    init(name: String, value: Double) {
        self.init(names: [name], value: value)
    }
}

nonisolated struct FunctionDefinition: Sendable {
    let name: String
    let arity: ClosedRange<Int>
    let implementation: @Sendable ([Double]) -> MathResult

    init(
        name: String,
        arity: ClosedRange<Int>,
        implementation: @escaping @Sendable ([Double]) -> MathResult
    ) {
        self.name = name
        self.arity = arity
        self.implementation = implementation
    }
}

nonisolated extension FunctionDefinition {
    static func unary(
        _ name: String,
        _ implementation: @escaping @Sendable (Double) -> MathResult
    ) -> FunctionDefinition {
        FunctionDefinition(name: name, arity: 1...1) { arguments in
            guard let value = arguments.first else { return .failure(.invalidArgument) }
            return implementation(value)
        }
    }

    static func binary(
        _ name: String,
        _ implementation: @escaping @Sendable (Double, Double) -> MathResult
    ) -> FunctionDefinition {
        FunctionDefinition(name: name, arity: 2...2) { arguments in
            guard arguments.count == 2 else { return .failure(.invalidArgument) }
            return implementation(arguments[0], arguments[1])
        }
    }

    static func variadic(
        _ name: String,
        minimumArity: Int,
        _ implementation: @escaping @Sendable ([Double]) -> MathResult
    ) -> FunctionDefinition {
        FunctionDefinition(name: name, arity: minimumArity...Int.max) { arguments in
            guard arguments.count >= minimumArity else { return .failure(.invalidArgument) }
            return implementation(arguments)
        }
    }
}

nonisolated enum OperatorAssociativity: Sendable {
    case left
    case right
}

/// Named binding powers for the standard precedence levels.
///
/// Feature files can use these values or choose their own positive integers.
nonisolated enum OperatorBindingPower {
    static let additive = 10
    static let multiplicative = 20
    static let prefix = 25
    static let power = 30
    static let postfix = 40
}

nonisolated struct PrefixOperatorDefinition: Sendable {
    let symbol: String
    let bindingPower: Int
    let implementation: @Sendable (MathValue) -> OperatorResult
}

nonisolated struct PostfixOperatorDefinition: Sendable {
    let symbol: String
    let bindingPower: Int
    let implementation: @Sendable (MathValue) -> OperatorResult
}

nonisolated struct InfixOperatorDefinition: Sendable {
    let symbol: String
    let bindingPower: Int
    let associativity: OperatorAssociativity
    let implementation: @Sendable (MathValue, MathValue) -> OperatorResult
}

nonisolated enum MathSyntaxError: Error, Equatable, Sendable {
    case unexpectedCharacter(Character, position: Int)
    case invalidNumber(position: Int)
    case unexpectedToken(position: Int)
    case unexpectedEnd
    case unknownName(String, position: Int)
    case wrongArgumentCount(name: String, count: Int)
    case nestingTooDeep
}
