import Foundation
import Observation

/// The launcher-facing owner of the application index, refresh lifecycle, and launch history.
@MainActor
@Observable
final class ApplicationCatalog {
    private(set) var snapshot: ApplicationSnapshot
    private(set) var history: [String: LaunchHistoryEntry] = [:]
    private(set) var isRefreshing = false
    private(set) var lastScanFailures: [String] = []

    private let scanner: ApplicationScanner
    private let cache: ApplicationCache
    private let historyStore: LaunchHistoryStore
    private let launcher: any ApplicationOpening
    private let staleInterval: TimeInterval

    private var didLoadCache = false
    private var cacheLoadTask: Task<Void, Never>?
    private var lastScanAttempt: Date?

    init(
        scanner: ApplicationScanner? = nil,
        cache: ApplicationCache = ApplicationCache(),
        historyStore: LaunchHistoryStore = LaunchHistoryStore(),
        launcher: any ApplicationOpening = ApplicationLauncher(),
        staleInterval: TimeInterval = 5 * 60
    ) {
        self.snapshot = ApplicationSnapshot(applications: [], generatedAt: .distantPast)
        self.scanner = scanner ?? ApplicationScanner(sources: Self.defaultSources())
        self.cache = cache
        self.historyStore = historyStore
        self.launcher = launcher
        self.staleInterval = staleInterval
    }

    private static func defaultSources() -> [ApplicationSource] {
        ApplicationScanner.defaultDirectorySources + CuratedApplicationLocator.sources()
    }

    /// Call at startup and whenever the launcher is about to be shown.
    ///
    /// Cached data is presented immediately. A background scan starts on the first
    /// presentation and after the snapshot becomes stale.
    func prepareForPresentation() async {
        await loadCacheIfNeeded()
        await refresh()
    }

    private func loadCacheIfNeeded() async {
        if didLoadCache { return }
        if let cacheLoadTask {
            await cacheLoadTask.value
            return
        }

        let task = Task { [weak self] in
            guard let self else { return }

            let cached = await self.cache.load()
            let storedHistory = await self.historyStore.load()

            // A scan may have completed while the cache was being read.
            if let cached, self.snapshot.generatedAt == .distantPast {
                self.snapshot = ApplicationSnapshot(
                    applications: cached.applications,
                    generatedAt: cached.savedAt
                )
            }
            self.history = storedHistory
            self.didLoadCache = true
        }

        cacheLoadTask = task
        await task.value
        cacheLoadTask = nil
    }

    /// Refreshes the catalog unless a scan is already running.
    func refresh(force: Bool = false) async {
        let attemptDate = Date()
        if !force, let lastScanAttempt, attemptDate.timeIntervalSince(lastScanAttempt) < staleInterval {
            return
        }
        guard !isRefreshing else { return }

        isRefreshing = true
        lastScanAttempt = attemptDate
        defer { isRefreshing = false }

        do {
            let results = try await scanner.scan()
            let applications = mergedApplications(from: results)

            lastScanFailures = results.compactMap { result in
                guard let failure = result.failureDescription else { return nil }
                return "\(result.source.location.path): \(failure)"
            }

            snapshot = ApplicationSnapshot(applications: applications, generatedAt: Date())
            try? await cache.save(applications)
        } catch is CancellationError {
            // Keep the previous snapshot when the process cancels an in-flight scan.
        } catch {
            lastScanFailures = [error.localizedDescription]
        }
    }

    /// Runs synchronously against the current immutable snapshot. Safe to call from a view body.
    func search(_ query: String, limit: Int = 20) -> [InstalledApplication] {
        snapshot.search(query, history: history, now: Date(), limit: limit)
    }

    /// Opens an application and records a successful launch.
    func launch(_ application: InstalledApplication) async throws {
        do {
            try await launcher.open(application)
        } catch {
            // The bundle may have been moved or deleted since it was indexed.
            Task { await self.refresh(force: true) }
            throw error
        }

        let date = Date()
        let existing = history[application.historyKey] ?? LaunchHistoryEntry(
            launchCount: 0,
            lastLaunched: .distantPast
        )
        history[application.historyKey] = existing.recordingLaunch(at: date)
        try? await historyStore.save(history)
    }

    private func mergedApplications(from results: [ApplicationSourceScan]) -> [InstalledApplication] {
        let previous = snapshot.applications
        var merged: [InstalledApplication] = []
        var seenPaths = Set<String>()

        for result in results {
            let candidates: [InstalledApplication]
            if let applications = result.applications {
                candidates = applications
            } else {
                // A transient failure must not make readable applications disappear.
                switch result.source {
                case let .directory(root):
                    candidates = previous.filter { $0.bundleURL.isContained(in: root) }
                case let .bundle(url, _, _):
                    let canonicalURL = url.resolvingSymlinksInPath().standardizedFileURL
                    candidates = previous.filter { $0.bundleURL == canonicalURL }
                }
            }

            for application in candidates where seenPaths.insert(application.bundleURL.path).inserted {
                merged.append(application)
            }
        }

        merged.sort {
            let nameOrder = $0.displayName.localizedStandardCompare($1.displayName)
            if nameOrder != .orderedSame {
                return nameOrder == .orderedAscending
            }
            return $0.bundleURL.path < $1.bundleURL.path
        }
        return merged
    }
}
