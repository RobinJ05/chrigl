import Foundation

/// Standard arithmetic, power, factorial, and percentage operators.
nonisolated enum StandardOperators {
    static let prefix: [PrefixOperatorDefinition] = [
        PrefixOperatorDefinition(
            symbol: "+",
            bindingPower: OperatorBindingPower.prefix,
            implementation: { value in
                MathSupport.operatorResult(value.number, isPercent: value.isPercent)
            }
        ),
        PrefixOperatorDefinition(
            symbol: "-",
            bindingPower: OperatorBindingPower.prefix,
            implementation: { value in
                MathSupport.operatorResult(-value.number, isPercent: value.isPercent)
            }
        ),
    ]

    static let infix: [InfixOperatorDefinition] = {
        let powerImplementation: @Sendable (MathValue, MathValue) -> OperatorResult = { lhs, rhs in
            power(lhs.number, rhs.number)
        }

        return [
            InfixOperatorDefinition(
                symbol: "+",
                bindingPower: OperatorBindingPower.additive,
                associativity: .left,
                implementation: add
            ),
            InfixOperatorDefinition(
                symbol: "-",
                bindingPower: OperatorBindingPower.additive,
                associativity: .left,
                implementation: subtract
            ),
            InfixOperatorDefinition(
                symbol: "*",
                bindingPower: OperatorBindingPower.multiplicative,
                associativity: .left,
                implementation: multiply
            ),
            InfixOperatorDefinition(
                symbol: "/",
                bindingPower: OperatorBindingPower.multiplicative,
                associativity: .left,
                implementation: divide
            ),
            InfixOperatorDefinition(
                symbol: "%",
                bindingPower: OperatorBindingPower.multiplicative,
                associativity: .left,
                implementation: modulo
            ),
            InfixOperatorDefinition(
                symbol: "^",
                bindingPower: OperatorBindingPower.power,
                associativity: .right,
                implementation: powerImplementation
            ),
            InfixOperatorDefinition(
                symbol: "**",
                bindingPower: OperatorBindingPower.power,
                associativity: .right,
                implementation: powerImplementation
            ),
        ]
    }()

    static let postfix: [PostfixOperatorDefinition] = [
        PostfixOperatorDefinition(
            symbol: "!",
            bindingPower: OperatorBindingPower.postfix,
            implementation: factorial
        ),
        PostfixOperatorDefinition(
            symbol: "%",
            bindingPower: OperatorBindingPower.postfix,
            implementation: { value in
                MathSupport.percent(value.number / 100)
            }
        ),
    ]

    private static func add(_ lhs: MathValue, _ rhs: MathValue) -> OperatorResult {
        if rhs.isPercent, !lhs.isPercent {
            return MathSupport.plain(lhs.number + lhs.number * rhs.number)
        }
        return MathSupport.plain(lhs.number + rhs.number)
    }

    private static func subtract(_ lhs: MathValue, _ rhs: MathValue) -> OperatorResult {
        if rhs.isPercent, !lhs.isPercent {
            return MathSupport.plain(lhs.number - lhs.number * rhs.number)
        }
        return MathSupport.plain(lhs.number - rhs.number)
    }

    private static func multiply(_ lhs: MathValue, _ rhs: MathValue) -> OperatorResult {
        MathSupport.plain(lhs.number * rhs.number)
    }

    private static func divide(_ lhs: MathValue, _ rhs: MathValue) -> OperatorResult {
        guard rhs.number != 0 else { return .failure(.divisionByZero) }
        return MathSupport.plain(lhs.number / rhs.number)
    }

    private static func modulo(_ lhs: MathValue, _ rhs: MathValue) -> OperatorResult {
        guard rhs.number != 0 else { return .failure(.moduloByZero) }
        return MathSupport.plain(lhs.number.truncatingRemainder(dividingBy: rhs.number))
    }

    private static func power(_ base: Double, _ exponent: Double) -> OperatorResult {
        if base == 0, exponent < 0 {
            return .failure(.divisionByZero)
        }
        if base < 0, exponent != exponent.rounded() {
            return .failure(.domain)
        }
        return MathSupport.plain(pow(base, exponent))
    }

    private static func factorial(_ value: MathValue) -> OperatorResult {
        let number = value.number
        let rounded = number.rounded()
        let tolerance = 1e-12 * max(1, abs(number))

        guard abs(number - rounded) <= tolerance else {
            return .failure(.invalidFactorial)
        }
        guard rounded >= 0 else {
            return .failure(.invalidFactorial)
        }
        guard rounded <= 170 else {
            return .failure(.overflow)
        }

        var result = 1.0
        var factor = 2
        let limit = Int(rounded)
        while factor <= limit {
            result *= Double(factor)
            factor += 1
        }
        return MathSupport.plain(result)
    }
}
