import XCTest
@testable import chrigl

@MainActor
final class ApplicationCatalogTests: XCTestCase {
    @MainActor
    private final class FakeLauncher: ApplicationOpening {
        private(set) var opened: [InstalledApplication] = []
        var failure: Error?

        func open(_ application: InstalledApplication) async throws {
            if let failure {
                throw failure
            }
            opened.append(application)
        }
    }

    func testScanSearchLaunchAndHistory() async throws {
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let applications = directory.appendingPathComponent("Applications", isDirectory: true)
        try FileManager.default.createDirectory(at: applications, withIntermediateDirectories: true)
        try ApplicationTestSupport.makeApplication(
            in: applications,
            name: "Safari",
            bundleIdentifier: "com.example.safari"
        )
        try ApplicationTestSupport.makeApplication(
            in: applications,
            name: "Notes",
            bundleIdentifier: "com.example.notes"
        )

        let launcher = FakeLauncher()
        let catalog = ApplicationCatalog(
            scanner: ApplicationScanner(sources: [.directory(applications)]),
            cache: ApplicationCache(fileURL: directory.appendingPathComponent("cache.json")),
            historyStore: LaunchHistoryStore(fileURL: directory.appendingPathComponent("history.json")),
            launcher: launcher
        )

        await catalog.prepareForPresentation()

        XCTAssertEqual(catalog.search("saf").map(\.displayName), ["Safari"])
        let safari = try XCTUnwrap(catalog.search("saf").first)

        try await catalog.launch(safari)
        XCTAssertEqual(launcher.opened, [safari])
        XCTAssertEqual(catalog.search("").first?.displayName, "Safari")
    }

    func testCuratedApplicationIsIndexedLaunchedAndRemembered() async throws {
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let finderURL = try ApplicationTestSupport.makeApplication(
            in: directory,
            name: "Finder",
            bundleIdentifier: "com.apple.finder"
        )
        let launcher = FakeLauncher()
        let catalog = ApplicationCatalog(
            scanner: ApplicationScanner(sources: [
                .bundle(finderURL, expectedBundleIdentifier: "com.apple.finder", aliases: []),
            ]),
            cache: ApplicationCache(fileURL: directory.appendingPathComponent("cache.json")),
            historyStore: LaunchHistoryStore(fileURL: directory.appendingPathComponent("history.json")),
            launcher: launcher
        )

        await catalog.prepareForPresentation()

        XCTAssertEqual(catalog.search("finder").map(\.bundleIdentifier), ["com.apple.finder"])
        let finder = try XCTUnwrap(catalog.search("finder").first)

        try await catalog.launch(finder)
        XCTAssertEqual(launcher.opened, [finder])
        XCTAssertEqual(catalog.search("").first?.bundleIdentifier, "com.apple.finder")
    }
}
