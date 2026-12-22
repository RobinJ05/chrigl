import XCTest
@testable import chrigl

@MainActor
final class CuratedApplicationsTests: XCTestCase {
    func testRegistryContainsSupportedSystemApplications() {
        let identifiers = Set(CuratedApplications.all.map(\.bundleIdentifier))

        XCTAssertEqual(identifiers, [
            "com.apple.finder",
            "com.apple.ActivityMonitor",
            "com.apple.ScreenSharing",
            "com.apple.systempreferences",
        ])
        XCTAssertEqual(CuratedApplications.all.count, identifiers.count)
    }

    func testLocatorResolvesEveryCuratedApplication() throws {
        let sources = CuratedApplicationLocator.sources()

        XCTAssertEqual(sources.count, CuratedApplications.all.count)

        for source in sources {
            guard case let .bundle(url, expectedBundleIdentifier, aliases) = source else {
                XCTFail("Curated applications must be scanned as bundle sources")
                continue
            }

            let registryEntry = try XCTUnwrap(
                CuratedApplications.all.first { $0.bundleIdentifier == expectedBundleIdentifier }
            )
            XCTAssertEqual(Bundle(url: url)?.bundleIdentifier, expectedBundleIdentifier)
            XCTAssertEqual(aliases, registryEntry.aliases)
        }
    }

    func testLocatorSkipsUnavailableApplications() {
        let unavailable = CuratedApplication(
            bundleIdentifier: "com.example.does-not-exist",
            fallbackURL: URL(fileURLWithPath: "/nonexistent/Does Not Exist.app", isDirectory: true),
            aliases: []
        )

        XCTAssertTrue(CuratedApplicationLocator.sources(for: [unavailable]).isEmpty)
    }
}
