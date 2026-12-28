import AppKit

@MainActor
protocol ApplicationOpening {
    func open(_ application: InstalledApplication) async throws
}

/// Opens applications through Launch Services. This is the only type that launches apps.
@MainActor
struct ApplicationLauncher: ApplicationOpening {
    // Required for `ApplicationCatalog(launcher:)`'s default argument to be
    // evaluated in nonisolated contexts; SwiftLint cannot see that need.
    // swiftlint:disable:next unneeded_synthesized_initializer
    nonisolated init() {}

    func open(_ application: InstalledApplication) async throws {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        configuration.addsToRecentItems = false
        configuration.allowsRunningApplicationSubstitution = false

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            NSWorkspace.shared.openApplication(
                at: application.bundleURL,
                configuration: configuration
            ) { _, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }
}
