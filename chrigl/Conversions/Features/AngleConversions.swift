import Foundation

/// Angle conversions. The canonical base is radians.
nonisolated enum AngleConversions {
    static let domain = ConversionDomain(
        id: "angle",
        units: [
            ConversionUnit(
                id: "deg",
                aliases: ["°", "deg", "degree", "degrees"],
                label: .fixed(symbol: "°", attached: true),
                toBase: { $0 * .pi / 180 },
                fromBase: { $0 * 180 / .pi }
            ),
            ConversionUnit(
                id: "rad",
                aliases: ["rad", "radian", "radians"],
                label: .fixed(symbol: "rad", attached: false),
                toBase: { $0 },
                fromBase: { $0 }
            ),
        ],
        preferredTarget: { source, _, units in
            units.first { $0.id != source.id }
        },
        implicitSourceUnitID: "rad"
    )
}
