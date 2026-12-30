import Foundation
import Carbon
import Combine

class HotKeyManager {
    static let shared = HotKeyManager()
    private static let signature: OSType = 0x41545950 // 'ATYP'
    
    private var hotKeyRefs: [Int: EventHotKeyRef] = [:]
    private var eventHandler: EventHandlerRef?
    private var slotCountObserver: AnyCancellable?
    
    private init() {}
    
    // The index is the Carbon hotkey ID. Zero is reserved for the clipboard.
    static func keyCodes(slotCount: Int) -> [Int] {
        let digits = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
                      kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
        return [kVK_ANSI_V] + digits.prefix(slotCount)
    }

    private func updateHotKeys(slotCount: Int) {
        let keys = Self.keyCodes(slotCount: slotCount)
        for (id, ref) in hotKeyRefs where !keys.indices.contains(id) {
            UnregisterEventHotKey(ref)
            hotKeyRefs[id] = nil
        }
        let modifiers = UInt32(cmdKey | shiftKey | optionKey)
        for (id, code) in keys.enumerated() where hotKeyRefs[id] == nil {
            var hotKeyID = EventHotKeyID()
            hotKeyID.signature = Self.signature
            hotKeyID.id = UInt32(id)
            
            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(UInt32(code),
                                             modifiers,
                                             hotKeyID,
                                             GetApplicationEventTarget(),
                                             0,
                                             &ref)
            
            if status == noErr, let ref = ref {
                hotKeyRefs[id] = ref
            } else {
                print("Failed to register hotkey ID \(id): \(status)")
            }
        }
    }

    func start() {
        guard slotCountObserver == nil else { return }
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))
        
        let handler: EventHandlerUPP = { _, event, _ in
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(event,
                                           EventParamName(kEventParamDirectObject),
                                           EventParamType(typeEventHotKeyID),
                                           nil,
                                           MemoryLayout<EventHotKeyID>.size,
                                           nil,
                                           &hotKeyID)
            guard status == noErr, hotKeyID.signature == HotKeyManager.signature else {
                return OSStatus(eventNotHandledErr)
            }
            if hotKeyID.id == 0 {
                Typer.shared.typeClipboardContent()
            } else {
                Typer.shared.typeSlot(index: Int(hotKeyID.id) - 1)
            }
            
            return noErr
        }
        
        let status = InstallEventHandler(GetApplicationEventTarget(),
                                         handler,
                                         1,
                                         &eventType,
                                         nil,
                                         &eventHandler)
        guard status == noErr else {
            print("Failed to install hotkey handler: \(status)")
            return
        }

        slotCountObserver = Typer.shared.$slots
            .map(\.count)
            .removeDuplicates()
            .sink { [weak self] count in self?.updateHotKeys(slotCount: count) }
    }
    
    func stop() {
        slotCountObserver = nil
        for ref in hotKeyRefs.values {
            UnregisterEventHotKey(ref)
        }
        hotKeyRefs.removeAll()
        
        if let eventHandler = eventHandler {
            RemoveEventHandler(eventHandler)
            self.eventHandler = nil
        }
    }
}
