import Foundation

nonisolated enum StandardConstants {
    static let all: [ConstantDefinition] = [
        ConstantDefinition(names: ["pi", "π"], value: Double.pi),
        ConstantDefinition(name: "e", value: exp(1.0)),
    ]
}
