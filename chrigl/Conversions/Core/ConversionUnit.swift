import Foundation

/// How a unit is written after a converted number.
nonisolated enum UnitLabel: Equatable, Sendable {
    /// A fixed symbol such as `°`, `°F`, `rad`, or `K`.
    case fixed(symbol: String, attached: Bool)
    /// A counted noun such as `hour`/`hours`.
    case counted(singular: String, plural: String)
}

/// One member of a conversion domain. Values cross the domain boundary through
/// a canonical base unit (radians, kelvin, seconds, ...).
nonisolated struct ConversionUnit: Sendable {
    let id: String
    let aliases: [String]
    let label: UnitLabel
    let toBase: @Sendable (Double) -> Double
    let fromBase: @Sendable (Double) -> Double

    init(
        id: String,
        aliases: [String],
        label: UnitLabel,
        toBase: @escaping @Sendable (Double) -> Double,
        fromBase: @escaping @Sendable (Double) -> Double
    ) {
        self.id = id
        self.aliases = aliases
        self.label = label
        self.toBase = toBase
        self.fromBase = fromBase
    }
}

/// A set of compatible units plus its default-target and validation rules.
nonisolated struct ConversionDomain: Sendable {
    let id: String
    let units: [ConversionUnit]
    let preferredTarget: @Sendable (ConversionUnit, Double, [ConversionUnit]) -> ConversionUnit?
    let validateBase: @Sendable (Double) -> ConversionFailure?
    /// When set, an unadorned expression followed by `in <unit>` in this domain
    /// is interpreted in this canonical unit (angles are radians by default).
    let implicitSourceUnitID: String?

    init(
        id: String,
        units: [ConversionUnit],
        preferredTarget: @escaping @Sendable (ConversionUnit, Double, [ConversionUnit]) -> ConversionUnit?,
        validateBase: @escaping @Sendable (Double) -> ConversionFailure? = { _ in nil },
        implicitSourceUnitID: String? = nil
    ) {
        self.id = id
        self.units = units
        self.preferredTarget = preferredTarget
        self.validateBase = validateBase
        self.implicitSourceUnitID = implicitSourceUnitID
    }
}
