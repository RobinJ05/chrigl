import Foundation

/// Colour literals: hex (`#RRGGBB`, `#RGB`) and `rgb(r, g, b)`.
nonisolated struct ColorConversionRule: ConversionRule {
    func evaluate(_ input: String) -> ConversionRuleOutcome {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .notRecognized }

        if trimmed.hasPrefix("#") {
            guard let rgb = Self.hexComponents(String(trimmed.dropFirst())) else {
                return .failure(.invalidColor)
            }
            return .result(Self.rgbResult(rgb))
        }

        let lowercased = trimmed.lowercased()
        if lowercased.hasPrefix("rgb(") || lowercased.hasPrefix("rgb (") {
            guard let rgb = Self.rgbFunctionComponents(trimmed) else {
                return .failure(.invalidColor)
            }
            return .result(Self.hexResult(rgb))
        }

        return .notRecognized
    }

    /// 8-bit RGB components used to format and display a parsed colour.
    private struct RGB {
        let red: Int
        let green: Int
        let blue: Int
    }

    private static func hexComponents(_ text: String) -> RGB? {
        guard text.allSatisfy(\.isHexDigit) else { return nil }
        if text.count == 6 {
            guard let value = Int(text, radix: 16) else { return nil }
            return RGB(
                red: (value >> 16) & 0xFF,
                green: (value >> 8) & 0xFF,
                blue: value & 0xFF
            )
        }
        if text.count == 3 {
            let characters = Array(text)
            let expanded = String(characters.map { "\($0)\($0)" }.joined())
            return hexComponents(expanded)
        }
        return nil
    }

    private static func rgbFunctionComponents(_ text: String) -> RGB? {
        guard let open = text.firstIndex(of: "("),
              let close = text.lastIndex(of: ")"),
              close == text.index(before: text.endIndex)
        else {
            return nil
        }

        let inner = text[text.index(after: open)..<close]
        let parts = inner.split(whereSeparator: { $0 == "," || $0.isWhitespace })
        guard parts.count == 3 else { return nil }

        var values: [Int] = []
        for part in parts {
            guard part.allSatisfy({ $0.isNumber }),
                  let value = Int(part),
                  (0...255).contains(value)
            else {
                return nil
            }
            values.append(value)
        }
        return RGB(red: values[0], green: values[1], blue: values[2])
    }

    private static func rgbResult(_ components: RGB) -> ConversionValue {
        let text = "rgb(\(components.red), \(components.green), \(components.blue))"
        return ConversionValue(
            displayText: text,
            copyText: text,
            swatch: swatch(components)
        )
    }

    private static func hexResult(_ components: RGB) -> ConversionValue {
        let text = String(
            format: "#%02X%02X%02X",
            components.red,
            components.green,
            components.blue
        )
        return ConversionValue(
            displayText: text,
            copyText: text,
            swatch: swatch(components)
        )
    }

    private static func swatch(_ components: RGB) -> ColorSwatch {
        ColorSwatch(
            red: Double(components.red) / 255,
            green: Double(components.green) / 255,
            blue: Double(components.blue) / 255
        )
    }
}
