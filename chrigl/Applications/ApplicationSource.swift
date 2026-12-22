import Foundation

/// A place the scanner looks for launchable applications.
nonisolated enum ApplicationSource: Hashable, Sendable {
    /// A folder that is searched recursively for `.app` bundles.
    case directory(URL)

    /// One curated bundle, validated against its expected bundle identifier.
    case bundle(URL, expectedBundleIdentifier: String, aliases: [String])

    var location: URL {
        switch self {
        case let .directory(url):
            return url
        case let .bundle(url, _, _):
            return url
        }
    }
}

/// The outcome of scanning one application source.
///
/// `applications == nil` means the source could not be read completely, so
/// callers should keep their previous entries for that source.
nonisolated struct ApplicationSourceScan: Sendable {
    let source: ApplicationSource
    let applications: [InstalledApplication]?
    let failureDescription: String?
}
