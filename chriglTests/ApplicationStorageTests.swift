import XCTest
@testable import chrigl

final class ApplicationStorageTests: XCTestCase {
    func testApplicationCacheRoundTrip() async throws {
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let cache = ApplicationCache(fileURL: directory.appendingPathComponent("cache.json"))
        let applications = [
            ApplicationTestSupport.makeRecord("Safari", bundleIdentifier: "com.example.safari"),
            ApplicationTestSupport.makeRecord("Notes", bundleIdentifier: "com.example.notes"),
        ]

        try await cache.save(applications)
        let loaded = await cache.load()

        XCTAssertEqual(loaded?.applications, applications)
    }

    func testCorruptApplicationCacheIsIgnored() async throws {
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let fileURL = directory.appendingPathComponent("cache.json")
        try Data("not json".utf8).write(to: fileURL)

        let loaded = await ApplicationCache(fileURL: fileURL).load()
        XCTAssertNil(loaded)
    }

    func testLaunchHistoryRoundTrip() async throws {
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let historyStore = LaunchHistoryStore(fileURL: directory.appendingPathComponent("history.json"))
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let history = [
            "com.example.safari": LaunchHistoryEntry(launchCount: 4, lastLaunched: date),
        ]

        try await historyStore.save(history)
        let loaded = await historyStore.load()

        XCTAssertEqual(loaded, history)
    }
}
