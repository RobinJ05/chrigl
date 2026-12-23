import Foundation
import XCTest
@testable import chrigl

nonisolated enum ConversionTestSupport {
    static let english = CalculationLocale(locale: Locale(identifier: "en_US"))
    static let german = CalculationLocale(locale: Locale(identifier: "de_DE"))

    static func engine(
        locale: CalculationLocale = english,
        set: ConversionSet = .standard
    ) -> ConversionEngine {
        ConversionEngine(set: set, locale: locale)
    }

    static func assertResult(
        _ input: String,
        copy: String,
        display: String? = nil,
        swatch: ColorSwatch? = nil,
        locale: CalculationLocale = english,
        set: ConversionSet = .standard,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let outcome = engine(locale: locale, set: set).evaluate(input)
        guard case let .result(value) = outcome else {
            XCTFail("Expected \(input) to convert, got \(outcome)", file: file, line: line)
            return
        }
        XCTAssertEqual(value.copyText, copy, file: file, line: line)
        if let display {
            XCTAssertEqual(value.displayText, display, file: file, line: line)
        }
        XCTAssertEqual(value.swatch, swatch, file: file, line: line)
    }

    static func assertFailure(
        _ input: String,
        _ expected: ConversionFailure,
        locale: CalculationLocale = english,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let outcome = engine(locale: locale).evaluate(input)
        XCTAssertEqual(outcome, .failure(expected), "Input: \(input)", file: file, line: line)
    }

    static func assertNotConversion(
        _ input: String,
        locale: CalculationLocale = english,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let outcome = engine(locale: locale).evaluate(input)
        XCTAssertEqual(outcome, .notConversion, "Input: \(input)", file: file, line: line)
    }
}
