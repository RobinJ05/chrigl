import Foundation
import XCTest
@testable import chrigl

nonisolated enum MathTestSupport {
    static let english = CalculationLocale(locale: Locale(identifier: "en_US"))
    static let german = CalculationLocale(locale: Locale(identifier: "de_DE"))

    static func engine(
        locale: CalculationLocale = english,
        features: MathFeatureSet = .standard
    ) -> CalculationEngine {
        CalculationEngine(features: features, locale: locale)
    }

    static func assertResult(
        _ input: String,
        copy: String,
        display: String? = nil,
        locale: CalculationLocale = english,
        features: MathFeatureSet = .standard,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let outcome = engine(locale: locale, features: features).evaluate(input)
        guard case let .result(value) = outcome else {
            XCTFail("Expected \(input) to evaluate, got \(outcome)", file: file, line: line)
            return
        }
        XCTAssertEqual(value.copyText, copy, file: file, line: line)
        if let display {
            XCTAssertEqual(value.displayText, display, file: file, line: line)
        }
    }

    static func assertFailure(
        _ input: String,
        _ expected: CalculationFailure,
        locale: CalculationLocale = english,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let outcome = engine(locale: locale).evaluate(input)
        XCTAssertEqual(outcome, .failure(expected), "Input: \(input)", file: file, line: line)
    }

    static func assertNotCalculation(
        _ input: String,
        locale: CalculationLocale = english,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let outcome = engine(locale: locale).evaluate(input)
        XCTAssertEqual(outcome, .notCalculation, "Input: \(input)", file: file, line: line)
    }
}
