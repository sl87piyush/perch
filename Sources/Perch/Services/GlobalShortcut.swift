import AppKit
import Carbon
import ApplicationServices

@MainActor
final class GlobalShortcut {
    private var handler: EventHandlerRef?
    private var registration: EventHotKeyRef?
    private var activeID: UInt32 = 0
    private var globalFlags: Any?
    private var localFlags: Any?
    private var lastPress: TimeInterval?
    private var holding = false
    var onTrigger: (() -> Void)?
    var onGesture: ((Bool) -> Void)?

    init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            let service = Unmanaged<GlobalShortcut>.fromOpaque(context).takeUnretainedValue()
            var identifier = EventHotKeyID()
            let status = GetEventParameter(
                event, OSType(kEventParamDirectObject), OSType(typeEventHotKeyID), nil,
                MemoryLayout<EventHotKeyID>.size, nil, &identifier
            )
            guard status == noErr, identifier.signature == 0x50455243 else {
                return OSStatus(eventNotHandledErr)
            }
            MainActor.assumeIsolated {
                if identifier.id == service.activeID { service.onTrigger?() }
            }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    deinit {
        if let registration { UnregisterEventHotKey(registration) }
        if let handler { RemoveEventHandler(handler) }
        if let globalFlags { NSEvent.removeMonitor(globalFlags) }
        if let localFlags { NSEvent.removeMonitor(localFlags) }
    }

    func register(_ shortcut: LauncherShortcut) -> Bool {
        guard handler != nil else { return false }
        let nextID = activeID &+ 1
        var next: EventHotKeyRef?
        let result = RegisterEventHotKey(
            shortcut.keyCode, shortcut.modifiers, EventHotKeyID(signature: 0x50455243, id: nextID),
            GetApplicationEventTarget(), 0, &next
        )
        guard result == noErr, let next else { return false }
        if let registration { UnregisterEventHotKey(registration) }
        registration = next
        activeID = nextID
        return true
    }

    func setGesture(_ mode: GestureMode) {
        if let globalFlags { NSEvent.removeMonitor(globalFlags) }
        if let localFlags { NSEvent.removeMonitor(localFlags) }
        globalFlags = nil
        localFlags = nil
        lastPress = nil
        if holding { onGesture?(false) }
        holding = false
        guard mode == .doublePress else { return }

        globalFlags = NSEvent.addGlobalMonitorForEvents(matching: [.flagsChanged]) { [weak self] event in
            MainActor.assumeIsolated { self?.flagsChanged(event) }
        }
        localFlags = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown]) { [weak self] event in
            MainActor.assumeIsolated {
                if event.type == .flagsChanged { self?.flagsChanged(event) }
                else { self?.lastPress = nil }
            }
            return event
        }
    }

    private func flagsChanged(_ event: NSEvent) {
        let mask: NSEvent.ModifierFlags = [.command, .option, .shift, .control]
        let active = event.modifierFlags.intersection(mask) == [.command, .option]
        if active {
            guard !holding else { return }
            if let lastPress, event.timestamp - lastPress <= 0.38 {
                self.lastPress = nil
                holding = true
                onGesture?(true)
            } else {
                lastPress = event.timestamp
            }
        } else if holding {
            holding = false
            onGesture?(false)
        }
    }
}
