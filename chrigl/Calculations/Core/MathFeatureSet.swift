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
        var constantsByName: [String: Double] = [:]
        var functionOverloads: [String: [FunctionDefinition]] = [:]
        var functionNames = Set<String>()

        for definition in constants {
            guard !definition.names.isEmpty else { throw MathFeatureSetError.emptyName }
            for rawName in definition.names {
                let name = Self.normalizedIdentifier(rawName)
                guard !name.isEmpty else { throw MathFeatureSetError.emptyName }
                guard constantsByName[name] == nil else {
                    throw MathFeatureSetError.duplicateConstant(name)
                }
                constantsByName[name] = definition.value
            }
        }

        for definition in functions {
            let name = Self.normalizedIdentifier(definition.name)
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
            functionNames.insert(name)
        }

        for name in constantsByName.keys where functionNames.contains(name) {
            throw MathFeatureSetError.constantFunctionCollision(name)
        }

        var prefixBySymbol: [String: PrefixOperatorDefinition] = [:]
        for definition in prefixOperators {
            guard !definition.symbol.isEmpty else { throw MathFeatureSetError.emptyName }
            guard definition.bindingPower > 0 else {
                throw MathFeatureSetError.invalidBindingPower(definition.symbol)
            }
            guard prefixBySymbol[definition.symbol] == nil else {
                throw MathFeatureSetError.duplicatePrefixOperator(definition.symbol)
            }
            prefixBySymbol[definition.symbol] = definition
        }

        var postfixBySymbol: [String: PostfixOperatorDefinition] = [:]
        for definition in postfixOperators {
            guard !definition.symbol.isEmpty else { throw MathFeatureSetError.emptyName }
            guard definition.bindingPower > 0 else {
                throw MathFeatureSetError.invalidBindingPower(definition.symbol)
            }
            guard postfixBySymbol[definition.symbol] == nil else {
                throw MathFeatureSetError.duplicatePostfixOperator(definition.symbol)
            }
            postfixBySymbol[definition.symbol] = definition
        }

        var infixBySymbol: [String: InfixOperatorDefinition] = [:]
        for definition in infixOperators {
            guard !definition.symbol.isEmpty else { throw MathFeatureSetError.emptyName }
            guard definition.bindingPower > 0 else {
                throw MathFeatureSetError.invalidBindingPower(definition.symbol)
            }
            guard infixBySymbol[definition.symbol] == nil else {
                throw MathFeatureSetError.duplicateInfixOperator(definition.symbol)
            }
            infixBySymbol[definition.symbol] = definition
        }

        self.constants = constants
        self.functions = functions
        self.prefixOperators = prefixOperators
        self.postfixOperators = postfixOperators
        self.infixOperators = infixOperators
        self.constantIndex = constantsByName
        self.functionIndex = functionOverloads
        self.prefixIndex = prefixBySymbol
        self.postfixIndex = postfixBySymbol
        self.infixIndex = infixBySymbol

        self.operatorSymbols = Set(
            prefixBySymbol.keys
                .map { $0 }
                + postfixBySymbol.keys.map { $0 }
                + infixBySymbol.keys.map { $0 }
        )
        .sorted { lhs, rhs in
            if lhs.count != rhs.count { return lhs.count > rhs.count }
            return lhs < rhs
        }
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
