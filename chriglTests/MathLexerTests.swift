import Foundation
import XCTest
@testable import chrigl

final class MathLexerTests: XCTestCase {
    func testTokenizesEnglishDecimalsAndOperators() throws {
        let lexer = MathLexer(featureSet: .standard, locale: MathTestSupport.english)
        let tokens = try lexer.tokenize("2.5 + 1.5")

        XCTAssertEqual(tokens.map(\.kind), [
            .number(2.5),
            .operatorSymbol("+"),
            .number(1.5),
            .end,
        ])
    }

    func testTokenizesGermanDecimalsAndArgumentSeparator() throws {
        let lexer = MathLexer(featureSet: .standard, locale: MathTestSupport.german)
        let tokens = try lexer.tokenize("log(8; 2,5)")

        XCTAssertEqual(tokens.map(\.kind), [
            .identifier("log"),
            .leftParen,
            .number(8),
            .argumentSeparator,
            .number(2.5),
            .rightParen,
            .end,
        ])
    }

    func testScientificNotationDoesNotConsumeBareConstantE() throws {
        let lexer = MathLexer(featureSet: .standard, locale: MathTestSupport.english)

        XCTAssertEqual(try lexer.tokenize("1e6").map(\.kind), [.number(1_000_000), .end])
        XCTAssertEqual(try lexer.tokenize("2.5E-3").map(\.kind), [.number(0.0025), .end])
        XCTAssertEqual(try lexer.tokenize("2e").map(\.kind), [
            .number(2),
            .identifier("e"),
            .end,
        ])
    }

    func testRejectsUnknownCharacters() {
        let lexer = MathLexer(featureSet: .standard, locale: MathTestSupport.english)

        XCTAssertThrowsError(try lexer.tokenize("2 $ 3"))
    }
}
