import Foundation
import XCTest
@testable import chrigl

nonisolated enum ApplicationTestSupport {
    static func makeTemporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("chrigl-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    static func makeRecord(
        _ name: String,
        path: String? = nil,
        aliases: [String]? = nil,
        bundleIdentifier: String? = nil
    ) -> InstalledApplication {
        let bundleURL = URL(
            fileURLWithPath: path ?? "/Applications/\(name).app",
            isDirectory: true
        )
        return InstalledApplication(
            bundleURL: bundleURL,
            displayName: name,
            bundleIdentifier: bundleIdentifier,
            searchableNames: aliases ?? [name]
        )
    }

    @discardableResult
    static func makeApplication(
        in root: URL,
        name: String,
        bundleIdentifier: String? = nil,
        executableName: String? = nil,
        executablePermissions: Int? = 0o755,
        createExecutable: Bool = true,
        createInfoPlist: Bool = true,
        infoPlistOverrides: [String: Any]? = nil
    ) throws -> URL {
        let appURL = root.appendingPathComponent("\(name).app", isDirectory: true)
        let contentsURL = appURL.appendingPathComponent("Contents", isDirectory: true)
        let executableFolderURL = contentsURL.appendingPathComponent("MacOS", isDirectory: true)
        try FileManager.default.createDirectory(at: executableFolderURL, withIntermediateDirectories: true)

        let resolvedExecutableName = executableName ?? name
        if createExecutable {
            let executableURL = executableFolderURL.appendingPathComponent(resolvedExecutableName)
            try Data("#!/bin/sh\nexit 0\n".utf8).write(to: executableURL)
            if let executablePermissions {
                try FileManager.default.setAttributes(
                    [.posixPermissions: executablePermissions],
                    ofItemAtPath: executableURL.path
                )
            }
        }

        if createInfoPlist {
            var info: [String: Any] = [
                "CFBundleDisplayName": name,
                "CFBundleExecutable": resolvedExecutableName,
                "CFBundleIdentifier": bundleIdentifier ?? "com.example.\(UUID().uuidString.lowercased())",
                "CFBundleName": name,
                "CFBundlePackageType": "APPL",
            ]
            infoPlistOverrides?.forEach { info[$0.key] = $0.value }

            let data = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
            try data.write(to: contentsURL.appendingPathComponent("Info.plist", isDirectory: false))
        }

        return appURL
    }
}
