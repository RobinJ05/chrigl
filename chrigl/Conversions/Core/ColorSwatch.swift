import Foundation

nonisolated struct ColorSwatch: Equatable, Sendable {
    /// Components in the closed range 0...1.
    let red: Double
    let green: Double
    let blue: Double
}
