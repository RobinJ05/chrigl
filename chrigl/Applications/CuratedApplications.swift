import AppKit
import Foundation

/// A user-facing system application that lives outside the scanned Applications folders.
///
/// Adding another curated app only requires adding an entry to `CuratedApplications.all`.
nonisolated struct CuratedApplication: Hashable, Sendable {
    let bundleIdentifier: String
    /// Used only when Launch Services cannot resolve the bundle identifier.
    let fallbackURL: URL
    /// Extra search terms that are not present in the bundle's own metadata.
    let aliases: [String]
}

nonisolated enum CuratedApplications {
    static let all: [CuratedApplication] = [
        CuratedApplication(
            bundleIdentifier: "com.apple.finder",
            fallbackURL: URL(
                fileURLWithPath: "/System/Library/CoreServices/Finder.app",
                isDirectory: true
            ),
            aliases: []
        ),
        CuratedApplication(
            bundleIdentifier: "com.apple.ActivityMonitor",
            fallbackURL: URL(
                fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app",
                isDirectory: true
            ),
            aliases: []
        ),
        CuratedApplication(
            bundleIdentifier: "com.apple.ScreenSharing",
            fallbackURL: URL(
                fileURLWithPath: "/System/Applications/Utilities/Screen Sharing.app",
                isDirectory: true
            ),
            aliases: []
        ),
        CuratedApplication(
            bundleIdentifier: "com.apple.systempreferences",
            fallbackURL: URL(
                fileURLWithPath: "/System/Applications/System Settings.app",
                isDirectory: true
            ),
            aliases: ["System Preferences"]
        ),
    ]
}

/// Resolves curated registry entries to bundle sources for the scanner.
@MainActor
enum CuratedApplicationLocator {
    static func sources(for applications: [CuratedApplication] = CuratedApplications.all) -> [ApplicationSource] {
        applications.compactMap { application in
            let resolvedURL = NSWorkspace.shared.urlForApplication(
                withBundleIdentifier: application.bundleIdentifier
            )
            let fallbackURL = FileManager.default.fileExists(atPath: application.fallbackURL.path)
                ? application.fallbackURL
                : nil
            guard let bundleURL = resolvedURL ?? fallbackURL else { return nil }

            return .bundle(
                bundleURL,
                expectedBundleIdentifier: application.bundleIdentifier,
                aliases: application.aliases
            )
        }
    }
}
