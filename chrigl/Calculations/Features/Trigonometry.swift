import Foundation

/// Radian-based trigonometry. Inverse functions return radians.
nonisolated enum Trigonometry {
    static let all: [FunctionDefinition] = [
        .unary("sin") { angle in
            sine(angle)
        },
        .unary("cos") { angle in
            cosine(angle)
        },
        .unary("tan") { angle in
            tangent(angle)
        },
        .unary("asin") { value in
            guard value >= -1, value <= 1 else { return .failure(.domain) }
            return MathSupport.finite(asin(value))
        },
        .unary("acos") { value in
            guard value >= -1, value <= 1 else { return .failure(.domain) }
            return MathSupport.finite(acos(value))
        },
        .unary("atan") { value in
            MathSupport.finite(atan(value))
        },
    ]

    private static func sine(_ radians: Double) -> MathResult {
        switch quarterTurnIndex(radians) {
        case 0, 2:
            return .success(0)
        case 1:
            return .success(1)
        case 3:
            return .success(-1)
        default:
            return MathSupport.finite(sin(radians))
        }
    }

    private static func cosine(_ radians: Double) -> MathResult {
        switch quarterTurnIndex(radians) {
        case 0:
            return .success(1)
        case 1, 3:
            return .success(0)
        case 2:
            return .success(-1)
        default:
            return MathSupport.finite(cos(radians))
        }
    }

    private static func tangent(_ radians: Double) -> MathResult {
        switch quarterTurnIndex(radians) {
        case 0, 2:
            return .success(0)
        case 1, 3:
            return .failure(.domain)
        default:
            return MathSupport.finite(tan(radians))
        }
    }

    /// Returns 0, 1, 2, or 3 when the angle is a multiple of π/2.
    private static func quarterTurnIndex(_ radians: Double) -> Int? {
        let fullTurn = 2 * Double.pi
        var normalized = radians.truncatingRemainder(dividingBy: fullTurn)
        if normalized < 0 {
            normalized += fullTurn
        }

        let halfPi = Double.pi / 2
        let quarter = (normalized / halfPi).rounded()
        guard abs(normalized - quarter * halfPi) < 1e-12 else { return nil }
        return Int(quarter) % 4
    }
}
