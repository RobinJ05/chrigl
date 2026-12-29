import Foundation
import Observation

/// Owns the launcher's persisted settings: the launch-at-login answer and
/// whether the user has ever entered the settings namespace.
///
/// The live `SMAppService` status — not the stored choice — decides whether
/// the login item is effectively on, so a change made in System Settings is
/// always reflected.
@MainActor
@Observable
final class LauncherSettings {
    private(set) var choice: LoginChoice = .undecided
    private(set) var status: LoginItemStatus = .notRegistered
    private(set) var hasEnteredSettings = false
    /// True while the first-run info card is still due to be shown. It is
    /// separate from `hasEnteredSettings` so the very render that shows the
    /// card still sees it as pending; it is consumed after that frame.
    private(set) var cardPending = true
    private(set) var isWorking = false

    private let store: SettingsStore
    private let service: any LoginItemControlling

    init(store: SettingsStore = SettingsStore(), service: any LoginItemControlling = SMAppServiceLoginItem()) {
        self.store = store
        self.service = service
    }

    /// Whether the login item is actually enabled right now.
    var isEnabled: Bool { status.isEnabled }

    /// The user turned the item off in System Settings; it cannot be
    /// re-enabled from here without their approval.
    var requiresApproval: Bool { status == .requiresApproval }

    /// The state-dependent action the launch-at-login row performs when
    /// pressed, phrased with "Enable"/"Disable" rather than on/off.
    var loginCaption: String {
        if requiresApproval {
            return "Enable launch at login in System Settings"
        }
        return isEnabled ? "Disable launch at login" : "Enable launch at login"
    }

    /// Reads the stored settings and the live login-item status. Called every
    /// time the launcher is shown so a change made in System Settings is seen.
    func load() async {
        let stored = await store.load()
        if choice == .undecided {
            choice = stored.loginChoice
        }
        if !hasEnteredSettings {
            hasEnteredSettings = stored.hasEnteredSettings
            cardPending = !stored.hasEnteredSettings
        }
        status = service.status

        // The user enabled the login item on an earlier run whose choice was
        // never stored, or the settings file was removed. Trust the system and
        // record the answer so the settings row reflects it.
        if choice == .undecided, status.isEnabled {
            choice = .enabled
            await persist()
        }
    }

    /// Applies the user's answer to the launch-at-login setting.
    func setEnabled(_ enabled: Bool) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }

        if enabled {
            try? service.register()
        } else {
            try? service.unregister()
        }

        status = service.status

        // Record the user's intent. Whether the setting is effectively on is
        // still read from the live status: a registration that needs approval
        // shows as off with the approval hint.
        choice = enabled ? .enabled : .disabled
        await persist()
    }

    /// Retires the first-run info card and records that the user has entered
    /// the settings namespace. Called after the frame that rendered the card,
    /// so the card is visible exactly once.
    func consumeInfoCard() async {
        guard cardPending else { return }
        cardPending = false
        hasEnteredSettings = true
        await persist()
    }

    func openSystemSettingsLoginItems() {
        service.openSystemSettingsLoginItems()
    }

    private func persist() async {
        try? await store.save(
            StoredSettings(loginChoice: choice, hasEnteredSettings: hasEnteredSettings)
        )
    }
}
