import Foundation

/// Everything persisted in the launcher's settings file.
nonisolated struct StoredSettings: Equatable, Sendable {
    let loginChoice: LoginChoice
    let hasEnteredSettings: Bool
}

/// Persists the launcher's settings choices, separately from the app index.
actor SettingsStore {
    private struct Payload: Codable {
        let version: Int
        let loginChoice: LoginChoice
        let hasEnteredSettings: Bool
    }

    private static let currentVersion = 2

    let fileURL: URL

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? ApplicationSupportDirectory.defaultDirectoryURL()
            .appendingPathComponent("settings.json", isDirectory: false)
    }

    func load() -> StoredSettings {
        guard let data = try? Data(contentsOf: fileURL),
              let payload = try? JSONDecoder().decode(Payload.self, from: data),
              payload.version == Self.currentVersion
        else {
            return StoredSettings(loginChoice: .undecided, hasEnteredSettings: false)
        }
        return StoredSettings(
            loginChoice: payload.loginChoice,
            hasEnteredSettings: payload.hasEnteredSettings
        )
    }

    func save(_ settings: StoredSettings) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let payload = Payload(
            version: Self.currentVersion,
            loginChoice: settings.loginChoice,
            hasEnteredSettings: settings.hasEnteredSettings
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(payload)
        try data.write(to: fileURL, options: .atomic)
    }
}
