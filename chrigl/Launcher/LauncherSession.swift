import AppKit
import Observation

@MainActor
protocol PasteboardWriting {
    func write(_ string: String)
}

@MainActor
struct SystemPasteboard: PasteboardWriting {
    // Required so @MainActor default arguments like `LauncherSession(pasteboard:)`
    // can be evaluated from nonisolated contexts; SwiftLint cannot see that need.
    // swiftlint:disable:next unneeded_synthesized_initializer
    nonisolated init() {}

    func write(_ string: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(string, forType: .string)
    }
}

/// Holds transient launcher state that AppKit needs outside SwiftUI, such as
/// the current calculation result available to the ⌘C key equivalent.
@MainActor
@Observable
final class LauncherSession {
    private(set) var copyPayload: String?
    private(set) var copied = false

    private let pasteboard: any PasteboardWriting
    private var feedbackTask: Task<Void, Never>?

    init(pasteboard: any PasteboardWriting = SystemPasteboard()) {
        self.pasteboard = pasteboard
    }

    func setCopyPayload(_ payload: String?) {
        guard payload != copyPayload else { return }
        copyPayload = payload
        clearCopiedFeedback()
    }

    @discardableResult
    func copyIfAvailable() -> Bool {
        guard let copyPayload else { return false }
        copy(copyPayload)
        return true
    }

    func copy(_ text: String) {
        pasteboard.write(text)
        copied = true
        scheduleFeedbackReset()
    }

    func reset() {
        feedbackTask?.cancel()
        feedbackTask = nil
        copyPayload = nil
        copied = false
    }

    private func clearCopiedFeedback() {
        feedbackTask?.cancel()
        feedbackTask = nil
        copied = false
    }

    private func scheduleFeedbackReset() {
        feedbackTask?.cancel()
        feedbackTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(1.2))
            } catch {
                return
            }
            self?.copied = false
        }
    }
}
