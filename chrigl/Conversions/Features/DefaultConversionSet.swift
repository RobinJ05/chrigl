import Foundation

nonisolated extension ConversionSet {
    /// The production conversion set. Add a new domain or rule module here.
    static let standard: ConversionSet = {
        do {
            return try ConversionSet(
                domains: [
                    AngleConversions.domain,
                    TemperatureConversions.domain,
                    TimeConversions.domain,
                ],
                rules: [
                    ColorConversionRule(),
                ]
            )
        } catch {
            preconditionFailure("Invalid standard conversion set: \(error)")
        }
    }()
}
