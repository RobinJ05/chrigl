import XCTest
@testable import chrigl

final class SettingsStoreTests: XCTestCase {
    func testSettingsRoundTrip() async throws {
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = SettingsStore(fileURL: directory.appendingPathComponent("settings.json"))
        try await store.save(StoredSettings(loginChoice: .enabled, hasEnteredSettings: true))
        let loaded = await store.load()
        XCTAssertEqual(loaded, StoredSettings(loginChoice: .enabled, hasEnteredSettings: true))
    }

    func testMissingFileIsDefaults() async throws {
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = SettingsStore(fileURL: directory.appendingPathComponent("missing.json"))
        let loaded = await store.load()
        XCTAssertEqual(loaded, StoredSettings(loginChoice: .undecided, hasEnteredSettings: false))
    }

    func testCorruptFileIsDefaults() async throws {
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let fileURL = directory.appendingPathComponent("settings.json")
        try Data("not json".utf8).write(to: fileURL)

        let loaded = await SettingsStore(fileURL: fileURL).load()
        XCTAssertEqual(loaded, StoredSettings(loginChoice: .undecided, hasEnteredSettings: false))
    }

    func testPreviousVersionIsIgnored() async throws {
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let fileURL = directory.appendingPathComponent("settings.json")
        try Data(#"{"version":1,"loginChoice":"enabled"}"#.utf8).write(to: fileURL)

        let loaded = await SettingsStore(fileURL: fileURL).load()
        XCTAssertEqual(loaded, StoredSettings(loginChoice: .undecided, hasEnteredSettings: false))
    }

    func testSettingsSurviveReloadInNewStore() async throws {
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let fileURL = directory.appendingPathComponent("settings.json")
        try await SettingsStore(fileURL: fileURL)
            .save(StoredSettings(loginChoice: .disabled, hasEnteredSettings: true))
        let loaded = await SettingsStore(fileURL: fileURL).load()
        XCTAssertEqual(loaded, StoredSettings(loginChoice: .disabled, hasEnteredSettings: true))
    }
}
