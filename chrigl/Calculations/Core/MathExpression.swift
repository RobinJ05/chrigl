import Foundation

nonisolated indirect enum MathExpression: Sendable {
    case number(Double)
    case constant(Double)
    case prefix(PrefixOperatorDefinition, MathExpression)
    case postfix(PostfixOperatorDefinition, MathExpression)
    case infix(InfixOperatorDefinition, MathExpression, MathExpression)
    case function(FunctionDefinition, [MathExpression])
    case implicitMultiplication(MathExpression, MathExpression)

    var isBareValue: Bool {
        switch self {
        case .number, .constant:
            return true
        default:
            return false
        }
    }
}
