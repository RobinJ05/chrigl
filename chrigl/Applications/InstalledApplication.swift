import Foundation

/// A launchable macOS application discovered in a supported applications folder.
nonisolated struct InstalledApplication: Identifiable, Hashable, Sendable, Codable {
    /// The canonical location of the `.app` bundle.
    let bundleURL: URL
    let displayName: String
    let bundleIdentifier: String?
    /// Names that should match the application, including the display name and file name.
    let searchableNames: [String]

    var id: URL { bundleURL }

    /// Stable key for launch history. Bundle identifiers survive moving an app.
    var historyKey: String {
        bundleIdentifier ?? bundleURL.path
    }
}
