import Foundation

/// The mutually exclusive content shown below the launcher's input field.
nonisolated enum LauncherContent: Equatable {
    case applications([InstalledApplication])
    case calculation(CalculationValue)
    case calculationFailure(CalculationFailure)
    case conversion(ConversionValue)
    case conversionFailure(ConversionFailure)
}
