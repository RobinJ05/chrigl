import Foundation

nonisolated extension MathFeatureSet {
    /// The production feature set. Add a new feature module to this list.
    static let standard: MathFeatureSet = {
        do {
            return try MathFeatureSet(
                constants: StandardConstants.all,
                functions: StandardFunctions.all + Trigonometry.all,
                prefixOperators: StandardOperators.prefix,
                postfixOperators: StandardOperators.postfix,
                infixOperators: StandardOperators.infix
            )
        } catch {
            preconditionFailure("Invalid standard math feature set: \(error)")
        }
    }()
}
