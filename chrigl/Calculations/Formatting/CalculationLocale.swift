import Foundation

/// Characters used for typing and displaying numbers.
nonisolated struct CalculationLocale: Sendable, Equatable {
    let locale: Locale
    let decimalSeparator: Character
    let argumentSeparator: Character

    init(locale: Locale = .current) {
        let decimal = locale.decimalSeparator?.first ?? "."
        self.locale = locale
        self.decimalSeparator = decimal
        self.argumentSeparator = decimal == "," ? ";" : ","
    }

    init(locale: Locale, decimalSeparator: Character, argumentSeparator: Character) {
        self.locale = locale
        self.decimalSeparator = decimalSeparator
        self.argumentSeparator = argumentSeparator
    }

    static var current: CalculationLocale {
        CalculationLocale(locale: .current)
    }
}
