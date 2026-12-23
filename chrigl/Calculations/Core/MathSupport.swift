import Foundation

/// Shared checks used by operator and function implementations.
nonisolated enum MathSupport {
    static func finite(_ value: Double) -> MathResult {
        guard value.isFinite else {
            return .failure(value.isNaN ? .domain : .overflow)
        }
        return .success(value)
    }

    static func operatorResult(_ value: Double, isPercent: Bool) -> OperatorResult {
        guard value.isFinite else {
            return .failure(value.isNaN ? .domain : .overflow)
        }
        return .success(MathValue(number: value, isPercent: isPercent))
    }

    static func plain(_ value: Double) -> OperatorResult {
        operatorResult(value, isPercent: false)
    }

    static func percent(_ value: Double) -> OperatorResult {
        operatorResult(value, isPercent: true)
    }
}
