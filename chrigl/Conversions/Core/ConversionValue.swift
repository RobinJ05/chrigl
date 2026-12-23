import Foundation

nonisolated struct ConversionValue: Equatable, Sendable {
    let displayText: String
    let copyText: String
    let swatch: ColorSwatch?

    init(displayText: String, copyText: String, swatch: ColorSwatch? = nil) {
        self.displayText = displayText
        self.copyText = copyText
        self.swatch = swatch
    }
}
