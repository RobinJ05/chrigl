import Darwin
import Foundation

/// Walks the configured application sources and validates application bundles.
actor ApplicationScanner {
    private enum ScanError: LocalizedError {
        case notADirectory(String)
        case enumerationFailed(String)

        var errorDescription: String? {
            switch self {
            case let .notADirectory(path):
                return "Not a directory: \(path)"
            case let .enumerationFailed(path):
                return "Could not enumerate: \(path)"
            }
        }
    }

    private let sources: [ApplicationSource]

    init(sources: [ApplicationSource] = ApplicationScanner.defaultDirectorySources) {
        self.sources = ApplicationScanner.canonicalSources(sources)
    }

    /// The user-facing Applications folders, without curated system applications.
    static var defaultDirectorySources: [ApplicationSource] {
        let fileManager = FileManager.default
        var roots: [URL] = [
            URL(fileURLWithPath: "/System/Applications", isDirectory: true),
        ]

        if let local = fileManager.urls(for: .applicationDirectory, in: .localDomainMask).first {
            roots.append(local)
        }

        // App Sandbox redirects FileManager's user application directory into the
        // container. Resolve the real home directory from the account database so
        // the user's Applications folder keeps its documented location.
        if let home = userHomeDirectory() {
            roots.append(home.appendingPathComponent("Applications", isDirectory: true))
        }

        return roots.map(ApplicationSource.directory)
    }

    private static func userHomeDirectory() -> URL? {
        guard let passwordEntry = getpwuid(getuid()), let homePath = passwordEntry.pointee.pw_dir else {
            return nil
        }
        return URL(fileURLWithPath: String(cString: homePath), isDirectory: true)
    }

    /// Scans every configured source. Cancellation stops the scan without publishing a partial result.
    func scan() throws -> [ApplicationSourceScan] {
        var results: [ApplicationSourceScan] = []

        for source in sources {
            try Task.checkCancellation()

            let result: ApplicationSourceScan
            switch source {
            case let .directory(root):
                result = scan(directory: root, source: source)
            case let .bundle(url, expectedBundleIdentifier, aliases):
                let applications = makeApplication(
                    at: url,
                    expectedBundleIdentifier: expectedBundleIdentifier,
                    aliases: aliases
                ).map { [$0] } ?? []
                result = ApplicationSourceScan(
                    source: source,
                    applications: applications,
                    failureDescription: nil
                )
            }

            try Task.checkCancellation()
            results.append(result)
        }

        return results
    }

    private func scan(directory root: URL, source: ApplicationSource) -> ApplicationSourceScan {
        let fileManager = FileManager.default

        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: root.path, isDirectory: &isDirectory) else {
            return ApplicationSourceScan(source: source, applications: [], failureDescription: nil)
        }

        guard isDirectory.boolValue else {
            return ApplicationSourceScan(
                source: source,
                applications: nil,
                failureDescription: ScanError.notADirectory(root.path).localizedDescription
            )
        }

        let resourceKeys: [URLResourceKey] = [.isDirectoryKey, .isSymbolicLinkKey]
        let resourceKeySet = Set(resourceKeys)
        var enumerationError: String?
        var cancelled = false

        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: resourceKeys,
            options: [.skipsHiddenFiles, .skipsPackageDescendants],
            errorHandler: { url, error in
                if enumerationError == nil {
                    enumerationError = "\(url.path): \(error.localizedDescription)"
                }
                return true
            }
        ) else {
            return ApplicationSourceScan(
                source: source,
                applications: nil,
                failureDescription: ScanError.enumerationFailed(root.path).localizedDescription
            )
        }

        var applications: [InstalledApplication] = []
        var seenPaths = Set<String>()

        for case let url as URL in enumerator {
            if Task.isCancelled {
                cancelled = true
                break
            }

            guard url.pathExtension.lowercased() == "app" else { continue }

            // `.app` is a package, so the enumerator normally does not descend into it.
            // Calling this as well protects against unusual folder layouts.
            enumerator.skipDescendants()

            guard let values = try? url.resourceValues(forKeys: resourceKeySet),
                  values.isSymbolicLink != true,
                  values.isDirectory == true,
                  let application = makeApplication(at: url)
            else {
                continue
            }

            guard seenPaths.insert(application.bundleURL.path).inserted else { continue }
            applications.append(application)
        }

        if cancelled {
            return ApplicationSourceScan(source: source, applications: nil, failureDescription: "Cancelled")
        }

        if let enumerationError {
            return ApplicationSourceScan(source: source, applications: nil, failureDescription: enumerationError)
        }

        applications.sort {
            let nameOrder = $0.displayName.localizedStandardCompare($1.displayName)
            if nameOrder != .orderedSame {
                return nameOrder == .orderedAscending
            }
            return $0.bundleURL.path < $1.bundleURL.path
        }

        return ApplicationSourceScan(source: source, applications: applications, failureDescription: nil)
    }

    private func makeApplication(
        at url: URL,
        expectedBundleIdentifier: String? = nil,
        aliases: [String] = []
    ) -> InstalledApplication? {
        let bundleURL = url.resolvingSymlinksInPath().standardizedFileURL

        guard let bundle = Bundle(url: bundleURL),
              let info = bundle.infoDictionary,
              let executableName = info["CFBundleExecutable"] as? String,
              !executableName.isEmpty,
              let executableURL = bundle.executableURL
        else {
            return nil
        }

        // A malformed Info.plist must not be able to point the application's
        // executable at a file outside the bundle. Resolve directory symlinks
        // before checking containment as well.
        let bundlePrefix = bundleURL.path.hasSuffix("/") ? bundleURL.path : bundleURL.path + "/"
        let resolvedExecutableURL = executableURL.resolvingSymlinksInPath().standardizedFileURL
        guard resolvedExecutableURL.path.hasPrefix(bundlePrefix) else { return nil }

        guard let executableValues = try? executableURL.resourceValues(
            forKeys: [.isRegularFileKey, .isExecutableKey, .isSymbolicLinkKey]
        ),
        executableValues.isRegularFile == true,
        executableValues.isExecutable == true,
        executableValues.isSymbolicLink != true
        else {
            return nil
        }

        let localizedInfo = bundle.localizedInfoDictionary ?? [:]
        let fileName = bundleURL.deletingPathExtension().lastPathComponent
        let localizedDisplayName = nonEmptyString(localizedInfo["CFBundleDisplayName"])
        let localizedBundleName = nonEmptyString(localizedInfo["CFBundleName"])
        let infoDisplayName = nonEmptyString(info["CFBundleDisplayName"])
        let infoBundleName = nonEmptyString(info["CFBundleName"])

        let displayName = localizedDisplayName
            ?? localizedBundleName
            ?? infoDisplayName
            ?? infoBundleName
            ?? fileName

        let bundleIdentifier = nonEmptyString(bundle.bundleIdentifier)
            ?? nonEmptyString(info["CFBundleIdentifier"])

        if let expectedBundleIdentifier, bundleIdentifier != expectedBundleIdentifier {
            return nil
        }

        var searchableNames: [String] = []
        var seenNames = Set<String>()
        var candidates: [String?] = [
            displayName,
            fileName,
            localizedBundleName,
            infoDisplayName,
            infoBundleName,
        ]
        candidates.append(contentsOf: aliases.map(Optional.some))

        for candidate in candidates {
            guard let candidate, seenNames.insert(candidate).inserted else { continue }
            searchableNames.append(candidate)
        }

        return InstalledApplication(
            bundleURL: bundleURL,
            displayName: displayName,
            bundleIdentifier: bundleIdentifier,
            searchableNames: searchableNames
        )
    }

    private func nonEmptyString(_ value: Any?) -> String? {
        guard let string = value as? String else { return nil }
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func canonicalSources(_ sources: [ApplicationSource]) -> [ApplicationSource] {
        var seen = Set<ApplicationSource>()

        return sources
            .map { source in
                switch source {
                case let .directory(url):
                    return ApplicationSource.directory(url.resolvingSymlinksInPath().standardizedFileURL)
                case let .bundle(url, expectedBundleIdentifier, aliases):
                    return ApplicationSource.bundle(
                        url.resolvingSymlinksInPath().standardizedFileURL,
                        expectedBundleIdentifier: expectedBundleIdentifier,
                        aliases: aliases
                    )
                }
            }
            .filter { seen.insert($0).inserted }
    }
}

extension URL {
    /// Whether this URL is the given root or lives underneath it.
    nonisolated func isContained(in root: URL) -> Bool {
        let path = standardizedFileURL.path
        let rootPath = root.standardizedFileURL.path
        if path == rootPath { return true }
        let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
        return path.hasPrefix(prefix)
    }
}
