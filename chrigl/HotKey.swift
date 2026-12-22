import Carbon.HIToolbox
import Foundation

/// Registers a system-wide keyboard shortcut through Carbon.
///
/// `RegisterEventHotKey` needs no Accessibility permission and no third-party
/// package, and it fails cleanly when another app (notably Spotlight) already
/// owns the combination.
@MainActor
final class HotKey {
    private static let signature: OSType = 0x6368_726C // 'chrl'
    private static let identifier: UInt32 = 1

    private let action: () -> Void
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?

    /// Registers `keyCode` with Carbon `modifiers`. Returns `nil` when macOS
    /// refuses the shortcut, which usually means another app already uses it.
    init?(keyCode: UInt32, modifiers: UInt32, action: @escaping () -> Void) {
        self.action = action

        var installedHandler: EventHandlerRef?
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return OSStatus(eventNotHandledErr) }

                // Carbon dispatches hot key events on the main thread.
                return MainActor.assumeIsolated {
                    var pressedID = EventHotKeyID()
                    let status = GetEventParameter(
                        event,
                        EventParamName(kEventParamDirectObject),
                        EventParamType(typeEventHotKeyID),
                        nil,
                        MemoryLayout<EventHotKeyID>.size,
                        nil,
                        &pressedID
                    )
                    guard status == noErr,
                          pressedID.signature == HotKey.signature,
                          pressedID.id == HotKey.identifier
                    else {
                        return OSStatus(eventNotHandledErr)
                    }

                    let hotKey = Unmanaged<HotKey>.fromOpaque(userData).takeUnretainedValue()
                    hotKey.action()
                    return noErr
                }
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &installedHandler
        )
        guard installStatus == noErr, let installedHandler else { return nil }
        handlerRef = installedHandler

        var registeredHotKey: EventHotKeyRef?
        let registrationStatus = RegisterEventHotKey(
            keyCode,
            modifiers,
            EventHotKeyID(signature: Self.signature, id: Self.identifier),
            GetApplicationEventTarget(),
            0,
            &registeredHotKey
        )
        guard registrationStatus == noErr, let registeredHotKey else {
            unregister()
            return nil
        }
        hotKeyRef = registeredHotKey
    }

    /// Releases the shortcut and its Carbon event handler.
    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let handlerRef {
            RemoveEventHandler(handlerRef)
            self.handlerRef = nil
        }
    }
}
