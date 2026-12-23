import Foundation

nonisolated struct MathToken: Equatable, Sendable {
    nonisolated enum Kind: Equatable, Sendable {
        case number(Double)
        case identifier(String)
        case operatorSymbol(String)
        case leftParen
        case rightParen
        case argumentSeparator
        case end
    }

    let kind: Kind
    let position: Int
}
