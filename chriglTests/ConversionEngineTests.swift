import Foundation
import XCTest
@testable import chrigl

final class ConversionEngineTests: XCTestCase {
    func testAngleDefaultsAndExplicitTargets() {
        ConversionTestSupport.assertResult("30°", copy: "0.523598775598 rad")
        ConversionTestSupport.assertResult("1 rad", copy: "57.2957795131°")
        ConversionTestSupport.assertResult("30° in deg", copy: "30°", display: "30°")
        ConversionTestSupport.assertResult("180 deg in rad", copy: "3.14159265359 rad")
        ConversionTestSupport.assertResult("0.52 rad in deg", copy: "29.7938053468°")
        ConversionTestSupport.assertResult("acos(0) in deg", copy: "90°")
        ConversionTestSupport.assertResult("asin(1) in deg", copy: "90°")
        ConversionTestSupport.assertResult("pi/2 in deg", copy: "90°")
        ConversionTestSupport.assertResult("45 degrees", copy: "0.785398163397 rad")
    }

    func testGermanLocaleAngleInput() {
        ConversionTestSupport.assertResult(
            "0,52 rad",
            copy: "29.7938053468°",
            display: "29,7938053468°",
            locale: ConversionTestSupport.german
        )
        ConversionTestSupport.assertResult(
            "0,52 rad in deg",
            copy: "29.7938053468°",
            locale: ConversionTestSupport.german
        )
    }

    func testTemperatureDefaultTargets() {
        ConversionTestSupport.assertResult("20°C", copy: "68°F")
        ConversionTestSupport.assertResult("68°F", copy: "20°C")
        ConversionTestSupport.assertResult("300K", copy: "26.85°C")
        ConversionTestSupport.assertResult("0°C in K", copy: "273.15 K")
        ConversionTestSupport.assertResult("0 K in C", copy: "-273.15°C")
        ConversionTestSupport.assertResult("100 C in K", copy: "373.15 K")
        ConversionTestSupport.assertResult("10 C in F", copy: "50°F")
        ConversionTestSupport.assertResult("-40 F in C", copy: "-40°C")
        ConversionTestSupport.assertResult("-273.15 C in K", copy: "0 K")
    }

    func testTemperatureBelowAbsoluteZero() {
        ConversionTestSupport.assertFailure("-273.16 C in K", .belowAbsoluteZero)
        ConversionTestSupport.assertFailure("-1 K", .belowAbsoluteZero)
        ConversionTestSupport.assertFailure("-500 F in C", .belowAbsoluteZero)
    }

    func testTimeHumanScaleDefaults() {
        ConversionTestSupport.assertResult("0.8 days", copy: "19.2 hours")
        ConversionTestSupport.assertResult("2 days", copy: "48 hours")
        ConversionTestSupport.assertResult("90 seconds", copy: "1.5 minutes")
        ConversionTestSupport.assertResult("23200020 milliseconds", copy: "6.44445 hours")
        ConversionTestSupport.assertResult("1 hour", copy: "60 minutes")
        ConversionTestSupport.assertResult("0 days", copy: "0 days")
    }

    func testTimeExplicitTargetsAndAliases() {
        ConversionTestSupport.assertResult("23 days in weeks", copy: "3.28571428571 weeks")
        ConversionTestSupport.assertResult(
            "3 days in minutes",
            copy: "4320 minutes",
            display: "4,320 minutes"
        )
        ConversionTestSupport.assertResult(
            "23200020 milliseconds in seconds",
            copy: "23200.02 seconds",
            display: "23,200.02 seconds"
        )
        ConversionTestSupport.assertResult("4 weeks in days", copy: "28 days")
        ConversionTestSupport.assertResult("1 year in months", copy: "12 months")
        ConversionTestSupport.assertResult("1 month in days", copy: "30.436875 days")
        ConversionTestSupport.assertResult("60 min in hours", copy: "1 hour")
        ConversionTestSupport.assertResult("1 d in h", copy: "24 hours")
        ConversionTestSupport.assertResult("2 hrs", copy: "120 minutes")
        ConversionTestSupport.assertResult("3 DAYS IN MINUTES", copy: "4320 minutes")
    }

    func testMagnitudeExpressions() {
        ConversionTestSupport.assertResult("2*3 days in hours", copy: "144 hours")
        ConversionTestSupport.assertResult("(1+2) hours in minutes", copy: "180 minutes")
        ConversionTestSupport.assertResult("-2 days in hours", copy: "-48 hours")
        ConversionTestSupport.assertResult("1/2 day in hours", copy: "12 hours")
        ConversionTestSupport.assertResult(
            "1,5 hours in minutes",
            copy: "90 minutes",
            locale: ConversionTestSupport.german
        )
    }

    func testColorConversions() {
        ConversionTestSupport.assertResult(
            "#ff0000",
            copy: "rgb(255, 0, 0)",
            swatch: ColorSwatch(red: 1, green: 0, blue: 0)
        )
        ConversionTestSupport.assertResult(
            "rgb(0, 128, 255)",
            copy: "#0080FF",
            swatch: ColorSwatch(red: 0, green: 128.0 / 255, blue: 1)
        )
        ConversionTestSupport.assertResult(
            "#0f8",
            copy: "rgb(0, 255, 136)",
            swatch: ColorSwatch(red: 0, green: 1, blue: 136.0 / 255)
        )
        ConversionTestSupport.assertResult(
            "#FF8000",
            copy: "rgb(255, 128, 0)",
            swatch: ColorSwatch(red: 1, green: 128.0 / 255, blue: 0)
        )
        ConversionTestSupport.assertNotConversion("FF8000")
        ConversionTestSupport.assertNotConversion("decade")
        ConversionTestSupport.assertResult(
            "rgb(255 0 0)",
            copy: "#FF0000",
            swatch: ColorSwatch(red: 1, green: 0, blue: 0)
        )
    }

    func testInvalidColors() {
        ConversionTestSupport.assertFailure("#GGGGGG", .invalidColor)
        ConversionTestSupport.assertFailure("#ff00", .invalidColor)
        ConversionTestSupport.assertFailure("rgb(256, 0, 0)", .invalidColor)
        ConversionTestSupport.assertFailure("rgb(0, 0, 0, 1)", .invalidColor)
        ConversionTestSupport.assertFailure("rgb(0, 0)", .invalidColor)
    }

    func testConversionFailures() {
        ConversionTestSupport.assertFailure("3 days in °C", .incompatibleUnits)
        ConversionTestSupport.assertFailure("20°C in days", .incompatibleUnits)
        ConversionTestSupport.assertFailure("30° in days", .incompatibleUnits)
        ConversionTestSupport.assertFailure("3 days in foo", .unknownTargetUnit)
        ConversionTestSupport.assertFailure("1/0 days in hours", .calculation(.divisionByZero))
    }

    func testNonConversionInputFallsBack() {
        ConversionTestSupport.assertNotConversion("hello")
        ConversionTestSupport.assertNotConversion("5")
        ConversionTestSupport.assertNotConversion("sin(0)")
        ConversionTestSupport.assertNotConversion("1 day in")
        ConversionTestSupport.assertNotConversion("30°C in")
        ConversionTestSupport.assertNotConversion("rgb")
        ConversionTestSupport.assertNotConversion("ff000")
    }
}

nonisolated enum CustomLengthConversions {
    static let domain = ConversionDomain(
        id: "custom-length",
        units: [
            ConversionUnit(
                id: "meter",
                aliases: ["meter", "meters"],
                label: .counted(singular: "meter", plural: "meters"),
                toBase: { $0 },
                fromBase: { $0 }
            ),
            ConversionUnit(
                id: "foot",
                aliases: ["foot", "feet"],
                label: .counted(singular: "foot", plural: "feet"),
                toBase: { $0 * 0.3048 },
                fromBase: { $0 / 0.3048 }
            )
        ],
        preferredTarget: { source, _, units in units.first { $0.id != source.id } }
    )
}

nonisolated struct BespokeRule: ConversionRule {
    func evaluate(_ input: String) -> ConversionRuleOutcome {
        guard input == "bespoke" else { return .notRecognized }
        return .result(ConversionValue(displayText: "bespoke result", copyText: "bespoke result"))
    }
}

final class ConversionSetModularityTests: XCTestCase {
    func testNewDomainAndRuleRequireNoEngineChange() throws {
        let set = try ConversionSet(
            domains: ConversionSet.standard.domains + [CustomLengthConversions.domain],
            rules: ConversionSet.standard.rules + [BespokeRule()]
        )
        ConversionTestSupport.assertResult("10 meters in feet", copy: "32.8083989501 feet", set: set)
        ConversionTestSupport.assertResult("1 foot", copy: "0.3048 meters", set: set)
        ConversionTestSupport.assertResult("bespoke", copy: "bespoke result", set: set)
        ConversionTestSupport.assertResult("30°", copy: "0.523598775598 rad", set: set)
    }

    func testConversionSetRejectsDuplicateAliases() {
        func domain(id: String, alias: String) -> ConversionDomain {
            ConversionDomain(
                id: id,
                units: [
                    ConversionUnit(
                        id: "unit",
                        aliases: [alias],
                        label: .fixed(symbol: alias, attached: false),
                        toBase: { $0 },
                        fromBase: { $0 }
                    )
                ],
                preferredTarget: { _, _, _ in nil }
            )
        }

        XCTAssertThrowsError(
            try ConversionSet(
                domains: [domain(id: "a", alias: "x"), domain(id: "b", alias: "X")]
            )
        )
        XCTAssertThrowsError(
            try ConversionSet(
                domains: [domain(id: "duplicate", alias: "y"), domain(id: "c", alias: "y")]
            )
        )
        XCTAssertThrowsError(
            try ConversionSet(
                domains: [
                    ConversionDomain(
                        id: "empty",
                        units: [],
                        preferredTarget: { _, _, _ in nil }
                    )
                ]
            )
        )
    }
}
