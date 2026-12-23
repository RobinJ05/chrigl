import Foundation

/// Walks the AST and invokes definitions from the feature set.
nonisolated enum MathEvaluator {
    static func evaluate(_ expression: MathExpression) -> MathResult {
        switch evaluateValue(expression) {
        case let .success(value):
            return MathSupport.finite(value.number)
        case let .failure(failure):
            return .failure(failure)
        }
    }

    private static func evaluateValue(_ expression: MathExpression) -> OperatorResult {
        switch expression {
        case let .number(value):
            return .success(MathValue(number: value))

        case let .constant(value):
            return .success(MathValue(number: value))

        case let .prefix(definition, operand):
            return evaluateValue(operand).flatMap(definition.implementation)

        case let .postfix(definition, operand):
            return evaluateValue(operand).flatMap(definition.implementation)

        case let .infix(definition, lhs, rhs):
            return evaluateValue(lhs).flatMap { left in
                evaluateValue(rhs).flatMap { right in
                    definition.implementation(left, right)
                }
            }

        case let .function(definition, arguments):
            var values: [Double] = []
            values.reserveCapacity(arguments.count)

            for argument in arguments {
                switch evaluateValue(argument) {
                case let .success(value):
                    values.append(value.number)
                case let .failure(failure):
                    return .failure(failure)
                }
            }

            return definition.implementation(values).map { MathValue(number: $0) }

        case let .implicitMultiplication(lhs, rhs):
            return evaluateValue(lhs).flatMap { left in
                evaluateValue(rhs).flatMap { right in
                    MathSupport.plain(left.number * right.number)
                }
            }
        }
    }
}
