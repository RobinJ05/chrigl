import XCTest
@testable import chrigl

final class MathFeatureSetTests: XCTestCase {
    func testStandardFeatureSetExposesExpectedDefinitions() {
        let features = MathFeatureSet.standard

        XCTAssertEqual(features.constant(named: "PI"), Double.pi)
        XCTAssertEqual(features.constant(named: "π"), Double.pi)
        XCTAssertNotNil(features.function(named: "log", argumentCount: 1))
        XCTAssertNotNil(features.function(named: "log", argumentCount: 2))
        XCTAssertNotNil(features.function(named: "min", argumentCount: 7))
        XCTAssertNotNil(features.infixOperator(symbol: "**"))
        XCTAssertNotNil(features.postfixOperator(symbol: "%"))
    }

    func testCustomFunctionWorksWithoutCoreChanges() throws {
        let base = MathFeatureSet.standard
        let triple = FunctionDefinition.unary("triple") { value in
            MathSupport.finite(value * 3)
        }
        let features = try MathFeatureSet(
            constants: base.constants,
            functions: base.functions + [triple],
            prefixOperators: base.prefixOperators,
            postfixOperators: base.postfixOperators,
            infixOperators: base.infixOperators
        )

        MathTestSupport.assertResult("triple(4)", copy: "12", features: features)
    }

    func testCustomConstantWorksWithoutCoreChanges() throws {
        let base = MathFeatureSet.standard
        let features = try MathFeatureSet(
            constants: base.constants + [ConstantDefinition(name: "answer", value: 42)],
            functions: base.functions,
            prefixOperators: base.prefixOperators,
            postfixOperators: base.postfixOperators,
            infixOperators: base.infixOperators
        )

        MathTestSupport.assertResult("answer + 1", copy: "43", features: features)
    }

    func testCustomOperatorWorksWithoutCoreChanges() throws {
        let base = MathFeatureSet.standard
        let join = InfixOperatorDefinition(
            symbol: "@",
            bindingPower: OperatorBindingPower.multiplicative,
            associativity: .left,
            implementation: { lhs, rhs in
                MathSupport.plain(lhs.number * 10 + rhs.number)
            }
        )
        let features = try MathFeatureSet(
            constants: base.constants,
            functions: base.functions,
            prefixOperators: base.prefixOperators,
            postfixOperators: base.postfixOperators,
            infixOperators: base.infixOperators + [join]
        )

        MathTestSupport.assertResult("2 @ 3", copy: "23", features: features)
    }

    func testDuplicateConstantsAreRejected() {
        XCTAssertThrowsError(
            try MathFeatureSet(constants: [
                ConstantDefinition(name: "x", value: 1),
                ConstantDefinition(name: "X", value: 2),
            ])
        ) { error in
            XCTAssertEqual(error as? MathFeatureSetError, .duplicateConstant("x"))
        }
    }

    func testOverlappingFunctionOverloadsAreRejected() {
        XCTAssertThrowsError(
            try MathFeatureSet(functions: [
                .unary("double") { MathSupport.finite($0 * 2) },
                .unary("DOUBLE") { MathSupport.finite($0 * 3) },
            ])
        ) { error in
            XCTAssertEqual(error as? MathFeatureSetError, .ambiguousFunctionOverload("double"))
        }
    }

    func testConstantFunctionCollisionIsRejected() {
        XCTAssertThrowsError(
            try MathFeatureSet(
                constants: [ConstantDefinition(name: "x", value: 1)],
                functions: [.unary("X") { MathSupport.finite($0) }]
            )
        ) { error in
            XCTAssertEqual(error as? MathFeatureSetError, .constantFunctionCollision("x"))
        }
    }

    func testDuplicateOperatorsAreRejected() {
        let duplicateInfix = InfixOperatorDefinition(
            symbol: "+",
            bindingPower: 10,
            associativity: .left,
            implementation: { lhs, rhs in MathSupport.plain(lhs.number + rhs.number) }
        )

        XCTAssertThrowsError(
            try MathFeatureSet(infixOperators: [duplicateInfix, duplicateInfix])
        ) { error in
            XCTAssertEqual(error as? MathFeatureSetError, .duplicateInfixOperator("+"))
        }
    }
}
