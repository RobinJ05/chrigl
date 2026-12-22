import Foundation

/// Persists launch counts and recency separately from the rebuildable application index.
actor LaunchHistoryStore {
    private struct Payload: Codable {
        let version: Int
        let entries: [String: LaunchHistoryEntry]
    }

    private static let currentVersion = 1

    private let fileURL: URL

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? ApplicationSupportDirectory.defaultDirectoryURL()
            .appendingPathComponent("launch-history.json", isDirectory: false)
    }

    func load() -> [String: LaunchHistoryEntry] {
        guard let data = try? Data(contentsOf: fileURL),
              let payload = try? JSONDecoder().decode(Payload.self, from: data),
              payload.version == Self.currentVersion
        else {
            return [:]
        }
        return payload.entries
    }

    func save(_ history: [String: LaunchHistoryEntry]) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let payload = Payload(version: Self.currentVersion, entries: history)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(payload)
        try data.write(to: fileURL, options: .atomic)
    }
}
