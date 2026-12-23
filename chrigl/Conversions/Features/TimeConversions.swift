import Foundation

/// Time duration conversions. The canonical base is seconds.
nonisolated enum TimeConversions {
    private static let milliseconds = factor(
        singular: "millisecond",
        plural: "milliseconds",
        short: "ms",
        secondsPerUnit: 0.001,
        extras: ["msec", "msecs"]
    )
    private static let seconds = factor(
        singular: "second",
        plural: "seconds",
        short: "s",
        secondsPerUnit: 1,
        extras: ["sec", "secs"]
    )
    private static let minutes = factor(
        singular: "minute",
        plural: "minutes",
        short: "min",
        secondsPerUnit: 60,
        extras: ["mins"]
    )
    private static let hours = factor(
        singular: "hour",
        plural: "hours",
        short: "h",
        secondsPerUnit: 3600,
        extras: ["hr", "hrs"]
    )
    private static let days = factor(
        singular: "day",
        plural: "days",
        short: "d",
        secondsPerUnit: 86_400,
        extras: []
    )
    private static let weeks = factor(
        singular: "week",
        plural: "weeks",
        short: "wk",
        secondsPerUnit: 604_800,
        extras: ["wks"]
    )
    private static let months = factor(
        singular: "month",
        plural: "months",
        short: "mo",
        secondsPerUnit: 2_629_746,
        extras: ["mth", "mths"]
    )
    private static let years = factor(
        singular: "year",
        plural: "years",
        short: "y",
        secondsPerUnit: 31_556_952,
        extras: ["yr", "yrs"]
    )

    static let domain = ConversionDomain(
        id: "time",
        units: [
            milliseconds,
            seconds,
            minutes,
            hours,
            days,
            weeks,
            months,
            years,
        ],
        preferredTarget: humanScaleTarget
    )

    /// Largest unit with an absolute converted value of at least one, excluding
    /// the source unit. Zero keeps the source unit.
    private static func humanScaleTarget(
        source: ConversionUnit,
        baseValue: Double,
        units: [ConversionUnit]
    ) -> ConversionUnit? {
        for unit in units.reversed() where unit.id != source.id {
            if abs(unit.fromBase(baseValue)) >= 1 {
                return unit
            }
        }
        return source
    }

    private static func factor(
        singular: String,
        plural: String,
        short: String,
        secondsPerUnit: Double,
        extras: [String]
    ) -> ConversionUnit {
        ConversionUnit(
            id: short,
            aliases: [short, singular, plural] + extras,
            label: .counted(singular: singular, plural: plural),
            toBase: { $0 * secondsPerUnit },
            fromBase: { $0 / secondsPerUnit }
        )
    }
}
