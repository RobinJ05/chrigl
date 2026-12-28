import Foundation
import XCTest
@testable import chrigl

final class MathEngineTests: XCTestCase {
    // MARK: - Core arithmetic and precedence

    func testStandardArithmeticExamples() {
        MathTestSupport.assertResult("125 * 8", copy: "1000", display: "1,000")
        MathTestSupport.assertResult("150 / 3", copy: "50", display: "50")
        MathTestSupport.assertResult("sqrt(144)", copy: "12", display: "12")
        MathTestSupport.assertResult("(25 + 75) * 4", copy: "400", display: "400")
    }

    func testOperatorPrecedenceAndAssociativity() {
        MathTestSupport.assertResult("2 + 3 * 4", copy: "14")
        MathTestSupport.assertResult("10 - 3 - 2", copy: "5")
        MathTestSupport.assertResult("100 / 10 / 2", copy: "5")
        MathTestSupport.assertResult("-2^2", copy: "-4")
        MathTestSupport.assertResult("2^-2", copy: "0.25")
        MathTestSupport.assertResult("2^3^2", copy: "512")
        MathTestSupport.assertResult("2 ** 3", copy: "8")
        MathTestSupport.assertResult("2 * -3", copy: "-6")
        MathTestSupport.assertResult("2--3", copy: "5")
    }

    func testUnicodeOperatorAliases() {
        MathTestSupport.assertResult("2 × 3", copy: "6")
        MathTestSupport.assertResult("8 ÷ 4", copy: "2")
        MathTestSupport.assertResult("−2^2", copy: "-4")
    }

    func testFactorialBindsBeforePower() {
        MathTestSupport.assertResult("5!", copy: "120")
        MathTestSupport.assertResult("0!", copy: "1")
        MathTestSupport.assertResult("2^3!", copy: "64")
        MathTestSupport.assertResult("-3!", copy: "-6")
    }

    func testImplicitMultiplication() {
        MathTestSupport.assertResult("2(3+4)", copy: "14")
        MathTestSupport.assertResult("(2)(3)", copy: "6")
        MathTestSupport.assertResult("2sqrt(9)", copy: "6")
        MathTestSupport.assertResult("2pi", copy: "6.28318530718")
        MathTestSupport.assertResult("2pi^2", copy: "19.7392088022", display: "19.7392088022")
        MathTestSupport.assertResult("1/2pi", copy: "1.57079632679")

        let outcome = MathTestSupport.engine().evaluate("2 3")
        XCTAssertEqual(outcome, .notCalculation)
    }

    // MARK: - Percentages and modulo

    func testPercentageShortcuts() {
        MathTestSupport.assertResult("50%", copy: "0.5")
        MathTestSupport.assertResult("100 + 10%", copy: "110")
        MathTestSupport.assertResult("100 - 10%", copy: "90")
        MathTestSupport.assertResult("100 + 10% + 10%", copy: "121")
        MathTestSupport.assertResult("200 * 10%", copy: "20")
        MathTestSupport.assertResult("100 / 50%", copy: "200")
        MathTestSupport.assertResult("50% + 50%", copy: "1")
        MathTestSupport.assertResult("100 + -10%", copy: "90")
        MathTestSupport.assertResult("100 + (10%)", copy: "110")
        MathTestSupport.assertResult("100 + 10% * 2", copy: "100.2")
    }

    func testModulo() {
        MathTestSupport.assertResult("7 % 3", copy: "1")
        MathTestSupport.assertResult("7%3", copy: "1")
        MathTestSupport.assertResult("2 + 7 % 4", copy: "5")
        MathTestSupport.assertResult("7 % (-3)", copy: "1")
        MathTestSupport.assertFailure("10 % 0", .moduloByZero)
    }

    // MARK: - Functions and constants

    func testStandardFunctions() {
        MathTestSupport.assertResult("sqrt(144)", copy: "12")
        MathTestSupport.assertResult("abs(-3)", copy: "3")
        MathTestSupport.assertResult("ln(e)", copy: "1")
        MathTestSupport.assertResult("log(100)", copy: "2")
        MathTestSupport.assertResult("log(8, 2)", copy: "3")
        MathTestSupport.assertResult("exp(0)", copy: "1")
        MathTestSupport.assertResult("floor(1.9)", copy: "1")
        MathTestSupport.assertResult("floor(-1.1)", copy: "-2")
        MathTestSupport.assertResult("ceil(1.1)", copy: "2")
        MathTestSupport.assertResult("ceil(-1.9)", copy: "-1")
        MathTestSupport.assertResult("min(3, 1, 2)", copy: "1")
        MathTestSupport.assertResult("max(3, 1, 2)", copy: "3")
    }

    func testRounding() {
        MathTestSupport.assertResult("round(2.5)", copy: "3")
        MathTestSupport.assertResult("round(-2.5)", copy: "-3")
        MathTestSupport.assertResult("round(1.2345, 2)", copy: "1.23")
        MathTestSupport.assertResult("round(1234.567, 2)", copy: "1234.57", display: "1,234.57")
        MathTestSupport.assertFailure("round(1234, -2)", .invalidArgument)
        MathTestSupport.assertFailure("round(1.5, 2.5)", .invalidArgument)
    }

    func testConstants() {
        MathTestSupport.assertResult("2*pi", copy: "6.28318530718")
        MathTestSupport.assertResult("2*π", copy: "6.28318530718")
        MathTestSupport.assertResult("2e", copy: "5.43656365692")
    }

    func testTrigonometryUsesRadians() {
        MathTestSupport.assertResult("sin(pi/6)", copy: "0.5")
        MathTestSupport.assertResult("cos(pi/3)", copy: "0.5")
        MathTestSupport.assertResult("cos(pi/2)", copy: "0")
        MathTestSupport.assertResult("sin(pi)", copy: "0")
        MathTestSupport.assertResult("sin(3*pi/2)", copy: "-1")
        MathTestSupport.assertResult("sin(2*pi)", copy: "0")
        MathTestSupport.assertResult("sin(-pi/6)", copy: "-0.5")
        MathTestSupport.assertResult("tan(pi/4)", copy: "1")
        MathTestSupport.assertResult("tan(0)", copy: "0")
        MathTestSupport.assertResult("sin(pi/4)", copy: "0.707106781187")
        MathTestSupport.assertResult("asin(0.5)", copy: "0.523598775598")
        MathTestSupport.assertResult("acos(0.5)", copy: "1.0471975512")
        MathTestSupport.assertResult("atan(1)", copy: "0.785398163397")
        MathTestSupport.assertFailure("tan(pi/2)", .domain)
        MathTestSupport.assertFailure("tan(3*pi/2)", .domain)
        MathTestSupport.assertFailure("asin(2)", .domain)
        MathTestSupport.assertFailure("acos(-2)", .domain)
    }

    // MARK: - Scientific notation and locale

    func testScientificInput() {
        MathTestSupport.assertResult("1e6 + 0", copy: "1000000", display: "1,000,000")
        MathTestSupport.assertResult("1.5e-3 * 2", copy: "0.003")
        MathTestSupport.assertResult("2e3 + 0", copy: "2000", display: "2,000")
        MathTestSupport.assertResult("1e-5 + 0", copy: "1e-5", display: "1e-5")
        MathTestSupport.assertResult("2.5E-3 + 0", copy: "0.0025")
    }

    func testGermanLocaleInputAndDisplay() {
        XCTAssertEqual(MathTestSupport.german.decimalSeparator, ",")
        XCTAssertEqual(MathTestSupport.german.argumentSeparator, ";")

        MathTestSupport.assertResult("2,5 + 1,5", copy: "4", display: "4", locale: MathTestSupport.german)
        MathTestSupport.assertResult("1000 + 0", copy: "1000", display: "1.000", locale: MathTestSupport.german)
        MathTestSupport.assertResult("1 / 4", copy: "0.25", display: "0,25", locale: MathTestSupport.german)
        MathTestSupport.assertResult("log(8; 2)", copy: "3", display: "3", locale: MathTestSupport.german)
        MathTestSupport.assertResult(
            "1 / 3",
            copy: "0.333333333333",
            display: "0,333333333333",
            locale: MathTestSupport.german
        )
        MathTestSupport.assertResult("1,5e-5 + 0", copy: "1.5e-5", display: "1,5e-5", locale: MathTestSupport.german)

        MathTestSupport.assertNotCalculation("log(8, 2)", locale: MathTestSupport.german)
        MathTestSupport.assertNotCalculation("log(8; 2)", locale: MathTestSupport.english)
    }

    func testTwelveSignificantDigits() {
        MathTestSupport.assertResult("0.1 + 0.2", copy: "0.3", display: "0.3")
        MathTestSupport.assertResult("1 / 3", copy: "0.333333333333", display: "0.333333333333")
        MathTestSupport.assertResult("1234.56789012345 + 0", copy: "1234.56789012", display: "1,234.56789012")
        MathTestSupport.assertResult("1234567890123 + 0", copy: "1.23456789012e12", display: "1.23456789012e12")
        MathTestSupport.assertResult("1e20 + 0", copy: "1e20", display: "1e20")
        MathTestSupport.assertResult("0 * -1", copy: "0", display: "0")
    }

    // MARK: - Errors

    func testEvaluationFailures() {
        MathTestSupport.assertFailure("1 / 0", .divisionByZero)
        MathTestSupport.assertFailure("0 / 0", .divisionByZero)
        MathTestSupport.assertFailure("0^-1", .divisionByZero)
        MathTestSupport.assertFailure("sqrt(-1)", .domain)
        MathTestSupport.assertFailure("ln(0)", .domain)
        MathTestSupport.assertFailure("log(-1)", .domain)
        MathTestSupport.assertFailure("log(8, 1)", .invalidArgument)
        MathTestSupport.assertFailure("log(8, -2)", .invalidArgument)
        MathTestSupport.assertFailure("(-1)^0.5", .domain)
        MathTestSupport.assertFailure("2^1024", .overflow)
        MathTestSupport.assertFailure("exp(1000)", .overflow)
        MathTestSupport.assertFailure("2.5!", .invalidFactorial)
        MathTestSupport.assertFailure("(-1)!", .invalidFactorial)
        MathTestSupport.assertFailure("171!", .overflow)
        MathTestSupport.assertResult("0^0", copy: "1")
    }

    // MARK: - Mode selection

    func testBareValuesDoNotTriggerCalculation() {
        for input in ["42", "3.14", "1e3", "pi", "π", "e", "", "   "] {
            MathTestSupport.assertNotCalculation(input)
        }
    }

    func testOnlyCompleteMathWithASignalTriggersCalculation() {
        MathTestSupport.assertNotCalculation("C++")
        MathTestSupport.assertNotCalculation("2+")
        MathTestSupport.assertNotCalculation("sqrt(")
        MathTestSupport.assertNotCalculation("foo(2)")
        MathTestSupport.assertNotCalculation("min(1)")
        MathTestSupport.assertNotCalculation("2 3")
        MathTestSupport.assertNotCalculation("42==")
        MathTestSupport.assertNotCalculation("14:35 + 2h45m")
        MathTestSupport.assertNotCalculation("System Settings")

        MathTestSupport.assertResult("-5", copy: "-5")
        MathTestSupport.assertResult("+5", copy: "5")
        MathTestSupport.assertResult("(42)", copy: "42")
        MathTestSupport.assertResult("42=", copy: "42")
        MathTestSupport.assertResult("-pi", copy: "-3.14159265359")
        MathTestSupport.assertResult("50%", copy: "0.5")
        MathTestSupport.assertResult("sqrt(9)", copy: "3")
    }
}
