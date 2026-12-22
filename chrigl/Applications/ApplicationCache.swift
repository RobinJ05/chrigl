import Foundation

nonisolated enum ApplicationSupportDirectory {
    static func defaultDirectoryURL() -> URL {
        let fileManager = FileManager.default
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return base.appendingPathComponent("chrigl", isDirectory: true)
    }
}

nonisolated struct CachedApplicationIndex: Sendable {
    let applications: [InstalledApplication]
    let savedAt: Date
}

/// Stores the application catalog so a cold launcher can show results while a scan runs.
actor ApplicationCache {
    private struct Payload: Codable {
        let version: Int
        let savedAt: Date
        let applications: [InstalledApplication]
    }

    private static let currentVersion = 1

    private let fileURL: URL

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? ApplicationSupportDirectory.defaultDirectoryURL()
            .appendingPathComponent("applications.json", isDirectory: false)
    }

    func load() -> CachedApplicationIndex? {
        guard let data = try? Data(contentsOf: fileURL),
              let payload = try? JSONDecoder().decode(Payload.self, from: data),
              payload.version == Self.currentVersion
        else {
            return nil
        }

        return CachedApplicationIndex(applications: payload.applications, savedAt: payload.savedAt)
    }

    func save(_ applications: [InstalledApplication]) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let payload = Payload(
            version: Self.currentVersion,
            savedAt: Date(),
            applications: applications
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(payload)
        try data.write(to: fileURL, options: .atomic)
    }
}
