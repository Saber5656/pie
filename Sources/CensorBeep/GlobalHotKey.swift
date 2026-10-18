import Carbon
import Foundation

/// Carbon hotkeys deliver both edges while another application has keyboard focus.
final class GlobalHotKey {
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private static let signature: OSType = 0x50454550 // PEEP
    var onChange: ((Bool) -> Void)?

    func register() -> OSStatus {
        if hotKey != nil { return noErr }
        if handler == nil {
            let events = [
                EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
                EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
            ]
            let status = events.withUnsafeBufferPointer { buffer in
                InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
                    guard let event, let context else { return OSStatus(eventNotHandledErr) }
                    var identifier = EventHotKeyID()
                    let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                        EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size,
                        nil, &identifier)
                    guard status == noErr, identifier.signature == GlobalHotKey.signature,
                          identifier.id == 1 else { return OSStatus(eventNotHandledErr) }
                    let owner = Unmanaged<GlobalHotKey>.fromOpaque(context).takeUnretainedValue()
                    owner.onChange?(GetEventKind(event) == UInt32(kEventHotKeyPressed))
                    return noErr
                }, events.count, buffer.baseAddress,
                Unmanaged.passUnretained(self).toOpaque(), &handler)
            }
            guard status == noErr else { return status }
        }
        return RegisterEventHotKey(UInt32(kVK_ANSI_B), UInt32(controlKey | optionKey),
            EventHotKeyID(signature: Self.signature, id: 1), GetApplicationEventTarget(),
            OptionBits(kEventHotKeyExclusive), &hotKey)
    }

    func unregister() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        hotKey = nil
    }

    deinit {
        unregister()
        if let handler { RemoveEventHandler(handler) }
    }
}
