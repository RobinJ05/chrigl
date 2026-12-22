import AppKit
import Carbon.HIToolbox
import OSLog

/// Entry point. The launcher has no SwiftUI scenes: its whole interface lives
/// in a single AppKit-owned panel that is shown on demand.
@main
enum MyApp {
    @MainActor
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let logger = Logger(subsystem: "chrigl", category: "Launcher")
    private var panelController: LauncherPanelController?
    private var hotKey: HotKey?

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Keeps the launcher out of the Dock and the menu bar even if the
        // generated Info.plist is ever built without LSUIElement.
        NSApp.setActivationPolicy(.accessory)
        // The menu is invisible; it only supplies the standard editing shortcuts.
        AppMenu.install()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = LauncherPanelController()
        panelController = controller
        hotKey = registerHotKey(for: controller)

        #if DEBUG
        // Lets `open … --args -showLauncher` present the panel without waiting
        // for the global shortcut, which may belong to Spotlight while testing.
        if ProcessInfo.processInfo.arguments.contains("-showLauncher") {
            Task {
                try? await Task.sleep(for: .milliseconds(700))
                controller.show()
            }
        }
        #endif
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotKey?.unregister()
    }

    private func registerHotKey(for controller: LauncherPanelController) -> HotKey? {
        let toggle: () -> Void = { [weak controller] in controller?.toggle() }

        if let commandSpace = HotKey(
            keyCode: UInt32(kVK_Space),
            modifiers: UInt32(cmdKey),
            action: toggle
        ) {
            return commandSpace
        }

        logger.error("⌘Space is already taken, falling back to ⌃⌥Space")
        if let fallback = HotKey(
            keyCode: UInt32(kVK_Space),
            modifiers: UInt32(controlKey | optionKey),
            action: toggle
        ) {
            return fallback
        }

        logger.error("No launcher hot key could be registered")
        return nil
    }
}
