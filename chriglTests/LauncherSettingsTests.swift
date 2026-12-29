import XCTest
@testable import chrigl

/// A scripted `LoginItemControlling` double. It lives in a reference type so
/// the test can observe calls and drive the status the system would report.
private final class FakeLoginItem: LoginItemControlling, @unchecked Sendable {
    enum Failure: Error { case registrationFailed }

    var status: LoginItemStatus = .notRegistered
    var registerError: Error?
    var unregisterError: Error?
    private(set) var registerCalls = 0
    private(set) var unregisterCalls = 0
    private(set) var openSettingsCalls = 0

    func register() throws {
        registerCalls += 1
        if let registerError { throw registerError }
        status = .enabled
    }

    func unregister() throws {
        unregisterCalls += 1
        if let unregisterError { throw unregisterError }
        status = .notRegistered
    }

    func openSystemSettingsLoginItems() {
        openSettingsCalls += 1
    }
}

@MainActor
final class LauncherSettingsTests: XCTestCase {
    private func makeSettings(
        service: FakeLoginItem,
        stored: StoredSettings = StoredSettings(loginChoice: .undecided, hasEnteredSettings: false)
    ) async throws -> (LauncherSettings, SettingsStore, URL) {
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        let store = SettingsStore(fileURL: directory.appendingPathComponent("settings.json"))
        if stored != StoredSettings(loginChoice: .undecided, hasEnteredSettings: false) {
            try await store.save(stored)
        }
        let settings = LauncherSettings(store: store, service: service)
        return (settings, store, directory)
    }

    func testFreshSettingsAreUndecidedAndNotEntered() async throws {
        let service = FakeLoginItem()
        let (settings, _, directory) = try await makeSettings(service: service)
        defer { try? FileManager.default.removeItem(at: directory) }

        await settings.load()
        XCTAssertEqual(settings.choice, .undecided)
        XCTAssertFalse(settings.hasEnteredSettings)
        XCTAssertFalse(settings.isEnabled)
        XCTAssertEqual(settings.loginCaption, "Enable launch at login")
        XCTAssertTrue(settings.cardPending)
    }

    func testEnablingRegistersAndPersists() async throws {
        let service = FakeLoginItem()
        let (settings, store, directory) = try await makeSettings(service: service)
        defer { try? FileManager.default.removeItem(at: directory) }

        await settings.load()
        await settings.setEnabled(true)

        XCTAssertEqual(service.registerCalls, 1)
        XCTAssertEqual(settings.choice, .enabled)
        XCTAssertTrue(settings.isEnabled)
        XCTAssertEqual(settings.loginCaption, "Disable launch at login")
        let saved = await store.load()
        XCTAssertEqual(saved.loginChoice, .enabled)
    }

    func testDisablingUnregistersAndPersists() async throws {
        let service = FakeLoginItem()
        service.status = .enabled
        let (settings, store, directory) = try await makeSettings(
            service: service,
            stored: StoredSettings(loginChoice: .enabled, hasEnteredSettings: false)
        )
        defer { try? FileManager.default.removeItem(at: directory) }

        await settings.load()
        await settings.setEnabled(false)

        XCTAssertEqual(service.unregisterCalls, 1)
        XCTAssertEqual(settings.choice, .disabled)
        XCTAssertFalse(settings.isEnabled)
        XCTAssertEqual(settings.loginCaption, "Enable launch at login")
        let saved = await store.load()
        XCTAssertEqual(saved.loginChoice, .disabled)
    }

    func testRequiresApprovalTakesPrecedenceOverTheActionCaption() async throws {
        let service = FakeLoginItem()
        service.registerError = FakeLoginItem.Failure.registrationFailed
        service.status = .requiresApproval
        let (settings, _, directory) = try await makeSettings(service: service)
        defer { try? FileManager.default.removeItem(at: directory) }

        await settings.load()
        await settings.setEnabled(true)

        XCTAssertTrue(settings.requiresApproval)
        XCTAssertFalse(settings.isEnabled)
        XCTAssertEqual(settings.choice, .enabled)
        XCTAssertEqual(settings.loginCaption, "Enable launch at login in System Settings")
    }

    func testLiveStatusBeatsStoredChoice() async throws {
        let service = FakeLoginItem()
        service.status = .notRegistered
        let (settings, _, directory) = try await makeSettings(
            service: service,
            stored: StoredSettings(loginChoice: .enabled, hasEnteredSettings: false)
        )
        defer { try? FileManager.default.removeItem(at: directory) }

        await settings.load()

        XCTAssertEqual(settings.choice, .enabled)
        XCTAssertFalse(settings.isEnabled)
        XCTAssertEqual(settings.loginCaption, "Enable launch at login")
    }

    func testEnabledLoginItemReconcilesUndecidedChoice() async throws {
        let service = FakeLoginItem()
        service.status = .enabled
        let (settings, store, directory) = try await makeSettings(service: service)
        defer { try? FileManager.default.removeItem(at: directory) }

        await settings.load()

        XCTAssertTrue(settings.isEnabled)
        let saved = await store.load()
        XCTAssertEqual(saved.loginChoice, .enabled)
    }

    func testConsumeInfoCardRetiresItOnceAndPersists() async throws {
        let service = FakeLoginItem()
        let (settings, store, directory) = try await makeSettings(service: service)
        defer { try? FileManager.default.removeItem(at: directory) }

        await settings.load()
        XCTAssertTrue(settings.cardPending)

        await settings.consumeInfoCard()

        XCTAssertFalse(settings.cardPending)
        XCTAssertTrue(settings.hasEnteredSettings)
        let saved = await store.load()
        XCTAssertTrue(saved.hasEnteredSettings)
    }

    func testConsumedCardIsNotPendingAfterReload() async throws {
        let service = FakeLoginItem()
        let directory = try ApplicationTestSupport.makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = SettingsStore(fileURL: directory.appendingPathComponent("settings.json"))

        let first = LauncherSettings(store: store, service: service)
        await first.load()
        await first.consumeInfoCard()

        let second = LauncherSettings(store: store, service: service)
        await second.load()
        XCTAssertFalse(second.cardPending)
        XCTAssertTrue(second.hasEnteredSettings)
    }

    func testEnteredSettingsIsLoadedFromStore() async throws {
        let service = FakeLoginItem()
        let (settings, _, directory) = try await makeSettings(
            service: service,
            stored: StoredSettings(loginChoice: .disabled, hasEnteredSettings: true)
        )
        defer { try? FileManager.default.removeItem(at: directory) }

        await settings.load()

        XCTAssertTrue(settings.hasEnteredSettings)
        XCTAssertFalse(settings.cardPending)
        XCTAssertEqual(settings.choice, .disabled)
    }
}
