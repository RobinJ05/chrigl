import Foundation

nonisolated enum StandardFunctions {
    static let all: [FunctionDefinition] = [
        .unary("sqrt") { value in
            guard value >= 0 else { return .failure(.domain) }
            return MathSupport.finite(sqrt(value))
        },
        .unary("abs") { value in
            MathSupport.finite(Swift.abs(value))
        },
        .unary("ln") { value in
            guard value > 0 else { return .failure(.domain) }
            return MathSupport.finite(log(value))
        },
        .unary("log") { value in
            guard value > 0 else { return .failure(.domain) }
            return MathSupport.finite(log10(value))
        },
        .binary("log") { value, base in
            guard value > 0 else { return .failure(.domain) }
            guard base > 0, base != 1 else { return .failure(.invalidArgument) }
            return MathSupport.finite(log(value) / log(base))
        },
        .unary("exp") { value in
            MathSupport.finite(exp(value))
        },
        .unary("round") { value in
            MathSupport.finite(value.rounded())
        },
        .binary("round") { value, digits in
            guard digits == digits.rounded(), digits >= 0, digits <= 12 else {
                return .failure(.invalidArgument)
            }
            let factor = pow(10, digits)
            return MathSupport.finite((value * factor).rounded() / factor)
        },
        .unary("floor") { value in
            MathSupport.finite(value.rounded(.down))
        },
        .unary("ceil") { value in
            MathSupport.finite(value.rounded(.up))
        },
        .variadic("min", minimumArity: 2) { values in
            guard let smallest = values.min() else { return .failure(.invalidArgument) }
            return MathSupport.finite(smallest)
        },
        .variadic("max", minimumArity: 2) { values in
            guard let largest = values.max() else { return .failure(.invalidArgument) }
            return MathSupport.finite(largest)
        },
    ]
}
