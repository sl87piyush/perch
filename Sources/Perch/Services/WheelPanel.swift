import AppKit
import Carbon
import SwiftUI

@MainActor
final class WheelPanel: NSObject, NSWindowDelegate {
    private final class Panel: NSPanel {
        override var canBecomeKey: Bool { true }
        override var canBecomeMain: Bool { false }
    }

    private let store: LauncherStore
    private let session: WheelSession
    private var panel: Panel?
    private var localMonitor: Any?
    private var mouseMonitor: Any?

    var onEditor: (() -> Void)?
    var onLaunch: ((LauncherItem) -> Void)?
    var isVisible: Bool { panel?.isVisible == true }

    init(store: LauncherStore) {
        self.store = store
        self.session = WheelSession(store: store)
    }

    func show() {
        guard !isVisible else { return }
        let pointer = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) }) ?? NSScreen.main else { return }
        session.reset()
        let visible = screen.visibleFrame.insetBy(dx: 7, dy: 7)
        let diameter = max(180, min(store.style.diameter, visible.width - 40, visible.height - 40))
        let size = diameter + 40
        let center = store.style.position == .cursor ? pointer : NSPoint(x: visible.midX, y: visible.midY)
        let origin = NSPoint(
            x: max(visible.minX, min(center.x - size / 2, visible.maxX - size)),
            y: max(visible.minY, min(center.y - size / 2, visible.maxY - size))
        )
        let window = panel ?? makePanel()
        let content = WheelOverlay(
            store: store, session: session, diameter: diameter,
            onLaunch: { [weak self] item in self?.launch(item) },
            onDismiss: { [weak self] in self?.dismiss() }
        )
        let hosting = NSHostingView(rootView: content)
        window.contentView = hosting
        window.setFrame(NSRect(origin: origin, size: NSSize(width: size, height: size)), display: true)
        let animated = store.style.animateOpen && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        window.alphaValue = animated ? 0 : 1
        window.makeKeyAndOrderFront(nil)
        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.15
                window.animator().alphaValue = 1
            }
        }
        monitorEvents()
    }

    func dismiss() {
        guard let panel, panel.isVisible else { return }
        removeMonitors()
        panel.orderOut(nil)
        panel.contentView = nil
    }

    func finishGesture() {
        guard isVisible else { return }
        if let item = session.selectedItem { launch(item) }
        else { dismiss() }
    }

    func windowDidResignKey(_ notification: Notification) { dismiss() }

    private func makePanel() -> Panel {
        let panel = Panel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false
        )
        panel.identifier = NSUserInterfaceItemIdentifier("perch-wheel")
        panel.title = "Perch Wheel"
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.acceptsMouseMovedEvents = true
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        self.panel = panel
        return panel
    }

    private func monitorEvents() {
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown]) { [weak self] event in
            let handled = MainActor.assumeIsolated {
                guard let self else { return false }
                if event.type != .keyDown {
                    if event.window !== self.panel { self.dismiss() }
                    return false
                }
                guard event.window === self.panel || self.panel?.isKeyWindow == true else { return false }
                return self.handleKey(event)
            }
            return handled ? nil : event
        }
        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.dismiss() }
        }
    }

    private func removeMonitors() {
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let mouseMonitor { NSEvent.removeMonitor(mouseMonitor) }
        localMonitor = nil
        mouseMonitor = nil
    }

    private func launch(_ item: LauncherItem) {
        dismiss()
        onLaunch?(item)
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        // Escape clears a selection; a second press closes the wheel.
        switch Int(event.keyCode) {
        case kVK_Escape:
            if session.selection != nil { session.selection = nil }
            else { dismiss() }
        case kVK_LeftArrow: session.step(-1)
        case kVK_RightArrow, kVK_Tab: session.step(event.modifierFlags.contains(.shift) ? -1 : 1)
        case kVK_ANSI_LeftBracket: session.cycleMode(-1)
        case kVK_ANSI_RightBracket: session.cycleMode(1)
        case kVK_PageUp: session.changePage(-1)
        case kVK_PageDown: session.changePage(1)
        case kVK_Return, kVK_ANSI_KeypadEnter, kVK_Space:
            if let item = session.selectedItem { launch(item) }
        case kVK_DownArrow:
            if let item = session.selectedItem, let app = PlatformActions.runningApplication(for: item) { app.hide() }
        case kVK_UpArrow:
            if let item = session.selectedItem, let app = PlatformActions.runningApplication(for: item) { app.unhide() }
        case kVK_ANSI_Comma:
            dismiss()
            onEditor?()
        default: return false
        }
        return true
    }
}
