import Foundation

/// How often and how recently the user launched an application from this launcher.
nonisolated struct LaunchHistoryEntry: Codable, Hashable, Sendable {
    let launchCount: Int
    let lastLaunched: Date

    init(launchCount: Int = 1, lastLaunched: Date = Date()) {
        self.launchCount = max(0, launchCount)
        self.lastLaunched = lastLaunched
    }

    func recordingLaunch(at date: Date) -> LaunchHistoryEntry {
        LaunchHistoryEntry(
            launchCount: launchCount + 1,
            lastLaunched: max(lastLaunched, date)
        )
    }
}
