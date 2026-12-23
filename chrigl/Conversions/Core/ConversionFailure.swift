import Foundation

/// A recognised conversion that cannot produce a result.
nonisolated enum ConversionFailure: Error, Equatable, Sendable {
    case belowAbsoluteZero
    case incompatibleUnits
    case unknownTargetUnit
    case invalidColor
    case calculation(CalculationFailure)
}
