import Foundation

nonisolated struct CalculationValue: Equatable, Sendable {
    let displayText: String
    let copyText: String
}

nonisolated enum CalculationOutcome: Equatable, Sendable {
    case notCalculation
    case result(CalculationValue)
    case failure(CalculationFailure)
}
