import Foundation

nonisolated enum ConversionOutcome: Equatable, Sendable {
    case notConversion
    case result(ConversionValue)
    case failure(ConversionFailure)
}
