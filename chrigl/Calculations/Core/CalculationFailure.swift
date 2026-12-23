import Foundation

/// A syntactically complete calculation that cannot produce a number.
nonisolated enum CalculationFailure: Error, Equatable, Sendable {
    case divisionByZero
    case moduloByZero
    case domain
    case overflow
    case invalidFactorial
    case invalidArgument
}
