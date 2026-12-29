import Foundation
import ServiceManagement

/// The live state of the main app's login item as reported by the system.
enum LoginItemStatus: Equatable, Sendable {
    case enabled
    case notRegistered
    case requiresApproval
    case unavailable

    var isEnabled: Bool { self == .enabled }
}

/// Thin boundary around login-item registration so the setting can be tested
/// against a fake. `status` must always read live state, never a cached copy.
protocol LoginItemControlling: Sendable {
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() throws
    func openSystemSettingsLoginItems()
}

/// The only type that touches `SMAppService`. Its calls are a one-to-one
/// mapping, so it is deliberately not unit-tested; `LaunchAtLoginSettingTests`
/// covers the behaviour above this boundary.
struct SMAppServiceLoginItem: LoginItemControlling {
    nonisolated init() {}

    var status: LoginItemStatus {
        switch SMAppService.mainApp.status {
        case .enabled:
            .enabled
        case .notRegistered:
            .notRegistered
        case .requiresApproval:
            .requiresApproval
        case .notFound:
            .unavailable
        @unknown default:
            .unavailable
        }
    }

    func register() throws {
        try SMAppService.mainApp.register()
    }

    func unregister() throws {
        try SMAppService.mainApp.unregister()
    }

    func openSystemSettingsLoginItems() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
