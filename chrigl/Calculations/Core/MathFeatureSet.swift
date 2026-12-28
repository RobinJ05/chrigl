import Foundation

nonisolated enum MathFeatureSetError: Error, Equatable, Sendable {
    case emptyName
    case duplicateConstant(String)
    case duplicateFunction(String)
    case ambiguousFunctionOverload(String)
    case constantFunctionCollision(String)
    case duplicatePrefixOperator(String)
    case duplicatePostfixOperator(String)
    case duplicateInfixOperator(String)
    case invalidBindingPower(String)
    case invalidArity(String)
}

/// The complete set of constants, functions, and operators understood by the engine.
///
/// Core parsing and evaluation never switch on feature names. Adding a feature
/// means adding a definition to a feature module and composing it here.
nonisolated struct MathFeatureSet: Sendable {
    let constants: [ConstantDefinition]
    let functions: [FunctionDefinition]
    let prefixOperators: [PrefixOperatorDefinition]
    let postfixOperators: [PostfixOperatorDefinition]
    let infixOperators: [InfixOperatorDefinition]

    private let constantIndex: [String: Double]
    private let functionIndex: [String: [FunctionDefinition]]
    private let prefixIndex: [String: PrefixOperatorDefinition]
    private let postfixIndex: [String: PostfixOperatorDefinition]
    private let infixIndex: [String: InfixOperatorDefinition]

    /// Operator symbols used by the lexer, longest first for greedy matching.
    let operatorSymbols: [String]

    init(
        constants: [ConstantDefinition] = [],
        functions: [FunctionDefinition] = [],
        prefixOperators: [PrefixOperatorDefinition] = [],
        postfixOperators: [PostfixOperatorDefinition] = [],
        infixOperators: [InfixOperatorDefinition] = []
    ) throws {
        let constantsByName = try Self.indexConstants(constants)
        let functionOverloads = try Self.indexFunctions(functions, constantsByName: constantsByName)

        self.constants = constants
        self.functions = functions
        self.prefixOperators = prefixOperators
        self.postfixOperators = postfixOperators
        self.infixOperators = infixOperators
        self.constantIndex = constantsByName
        self.functionIndex = functionOverloads
        self.prefixIndex = try Self.indexPrefixOperators(prefixOperators)
        self.postfixIndex = try Self.indexPostfixOperators(postfixOperators)
        self.infixIndex = try Self.indexInfixOperators(infixOperators)

        self.operatorSymbols = Set(
            prefixIndex.keys.map { $0 }
                + postfixIndex.keys.map { $0 }
                + infixIndex.keys.map { $0 }
        )
        .sorted { lhs, rhs in
            if lhs.count != rhs.count { return lhs.count > rhs.count }
            return lhs < rhs
        }
    }

    private static func indexConstants(
        _ constants: [ConstantDefinition]
    ) throws -> [String: Double] {
        var constantsByName: [String: Double] = [:]

        for definition in constants {
            guard !definition.names.isEmpty else { throw MathFeatureSetError.emptyName }
            for rawName in definition.names {
                let name = normalizedIdentifier(rawName)
                guard !name.isEmpty else { throw MathFeatureSetError.emptyName }
                guard constantsByName[name] == nil else {
                    throw MathFeatureSetError.duplicateConstant(name)
                }
                constantsByName[name] = definition.value
            }
        }
        return constantsByName
    }

    private static func indexFunctions(
        _ functions: [FunctionDefinition],
        constantsByName: [String: Double]
    ) throws -> [String: [FunctionDefinition]] {
        var functionOverloads: [String: [FunctionDefinition]] = [:]

        for definition in functions {
            let name = normalizedIdentifier(definition.name)
            guard !name.isEmpty else { throw MathFeatureSetError.emptyName }
            guard definition.arity.lowerBound >= 0 else {
                throw MathFeatureSetError.invalidArity(name)
            }
            guard constantsByName[name] == nil else {
                throw MathFeatureSetError.constantFunctionCollision(name)
            }

            let existing = functionOverloads[name] ?? []
            guard !existing.contains(where: { $0.arity.overlaps(definition.arity) }) else {
                throw MathFeatureSetError.ambiguousFunctionOverload(name)
            }
            functionOverloads[name] = existing + [definition]
        }

        for name in functionOverloads.keys where constantsByName[name] != nil {
            throw MathFeatureSetError.constantFunctionCollision(name)
        }
        return functionOverloads
    }

    private static func indexPrefixOperators(
        _ operators: [PrefixOperatorDefinition]
    ) throws -> [String: PrefixOperatorDefinition] {
        var bySymbol: [String: PrefixOperatorDefinition] = [:]
        for definition in operators {
            guard !definition.symbol.isEmpty else { throw MathFeatureSetError.emptyName }
            guard definition.bindingPower > 0 else {
                throw MathFeatureSetError.invalidBindingPower(definition.symbol)
            }
            guard bySymbol[definition.symbol] == nil else {
                throw MathFeatureSetError.duplicatePrefixOperator(definition.symbol)
            }
            bySymbol[definition.symbol] = definition
        }
        return bySymbol
    }

    private static func indexPostfixOperators(
        _ operators: [PostfixOperatorDefinition]
    ) throws -> [String: PostfixOperatorDefinition] {
        var bySymbol: [String: PostfixOperatorDefinition] = [:]
        for definition in operators {
            guard !definition.symbol.isEmpty else { throw MathFeatureSetError.emptyName }
            guard definition.bindingPower > 0 else {
                throw MathFeatureSetError.invalidBindingPower(definition.symbol)
            }
            guard bySymbol[definition.symbol] == nil else {
                throw MathFeatureSetError.duplicatePostfixOperator(definition.symbol)
            }
            bySymbol[definition.symbol] = definition
        }
        return bySymbol
    }

    private static func indexInfixOperators(
        _ operators: [InfixOperatorDefinition]
    ) throws -> [String: InfixOperatorDefinition] {
        var bySymbol: [String: InfixOperatorDefinition] = [:]
        for definition in operators {
            guard !definition.symbol.isEmpty else { throw MathFeatureSetError.emptyName }
            guard definition.bindingPower > 0 else {
                throw MathFeatureSetError.invalidBindingPower(definition.symbol)
            }
            guard bySymbol[definition.symbol] == nil else {
                throw MathFeatureSetError.duplicateInfixOperator(definition.symbol)
            }
            bySymbol[definition.symbol] = definition
        }
        return bySymbol
    }

    func constant(named rawName: String) -> Double? {
        constantIndex[Self.normalizedIdentifier(rawName)]
    }

    func functionOverloads(named rawName: String) -> [FunctionDefinition]? {
        functionIndex[Self.normalizedIdentifier(rawName)]
    }

    func function(named rawName: String, argumentCount: Int) -> FunctionDefinition? {
        functionIndex[Self.normalizedIdentifier(rawName)]?
            .first { $0.arity.contains(argumentCount) }
    }

    func prefixOperator(symbol: String) -> PrefixOperatorDefinition? {
        prefixIndex[symbol]
    }

    func postfixOperator(symbol: String) -> PostfixOperatorDefinition? {
        postfixIndex[symbol]
    }

    func infixOperator(symbol: String) -> InfixOperatorDefinition? {
        infixIndex[symbol]
    }

    static func normalizedIdentifier(_ name: String) -> String {
        name.lowercased()
    }
}
