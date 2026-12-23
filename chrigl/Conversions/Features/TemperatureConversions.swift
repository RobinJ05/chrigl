import Foundation

/// Temperature conversions. The canonical base is kelvin.
nonisolated enum TemperatureConversions {
    static let domain = ConversionDomain(
        id: "temperature",
        units: [
            ConversionUnit(
                id: "celsius",
                aliases: ["°C", "c", "celsius"],
                label: .fixed(symbol: "°C", attached: true),
                toBase: { $0 + 273.15 },
                fromBase: { $0 - 273.15 }
            ),
            ConversionUnit(
                id: "fahrenheit",
                aliases: ["°F", "f", "fahrenheit"],
                label: .fixed(symbol: "°F", attached: true),
                toBase: { ($0 - 32) * 5 / 9 + 273.15 },
                fromBase: { ($0 - 273.15) * 9 / 5 + 32 }
            ),
            ConversionUnit(
                id: "kelvin",
                aliases: ["k", "kelvin"],
                label: .fixed(symbol: "K", attached: false),
                toBase: { $0 },
                fromBase: { $0 }
            ),
        ],
        preferredTarget: { source, _, units in
            switch source.id {
            case "celsius":
                units.first { $0.id == "fahrenheit" }
            case "fahrenheit":
                units.first { $0.id == "celsius" }
            default:
                units.first { $0.id == "celsius" }
            }
        },
        validateBase: { kelvin in
            kelvin < -1e-9 ? .belowAbsoluteZero : nil
        }
    )
}
