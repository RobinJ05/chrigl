import Foundation

nonisolated enum ConversionRuleOutcome: Equatable, Sendable {
    case notRecognized
    case result(ConversionValue)
    case failure(ConversionFailure)
}

/// A conversion with its own input syntax, such as colour literals.
nonisolated protocol ConversionRule: Sendable {
    func evaluate(_ input: String) -> ConversionRuleOutcome
}
