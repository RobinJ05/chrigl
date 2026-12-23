import Foundation

/// Formats a result for display in the current locale and for the clipboard in
/// plain dot-decimal form.
nonisolated struct CalculationNumberFormatter: Sendable {
    private static let copyLocale = Locale(identifier: "en_US_POSIX")

    let locale: CalculationLocale

    init(locale: CalculationLocale) {
        self.locale = locale
    }

    func format(_ value: Double) -> CalculationValue {
        guard value.isFinite else {
            return CalculationValue(displayText: "—", copyText: "")
        }
        if value == 0 {
            return CalculationValue(displayText: "0", copyText: "0")
        }

        let raw = String(format: "%.12g", locale: Self.copyLocale, value)

        if let scientific = scientificParts(of: raw) {
            let exponent = String(scientific.exponent)
            let mantissa = scientific.mantissa.replacingOccurrences(
                of: ".",
                with: String(locale.decimalSeparator)
            )
            return CalculationValue(
                displayText: "\(mantissa)e\(exponent)",
                copyText: "\(scientific.mantissa)e\(exponent)"
            )
        }

        let display = value.formatted(
            .number
                .locale(locale.locale)
                .grouping(.automatic)
                .precision(.significantDigits(1...12))
        )
        return CalculationValue(displayText: display, copyText: raw)
    }

    private func scientificParts(of raw: String) -> (mantissa: String, exponent: Int)? {
        guard let separator = raw.firstIndex(where: { $0 == "e" || $0 == "E" }) else {
            return nil
        }

        let mantissa = String(raw[..<separator])
        let exponentText = String(raw[raw.index(after: separator)...])
        guard let exponent = Int(exponentText) else { return nil }
        return (mantissa, exponent)
    }
}
