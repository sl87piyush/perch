import AppKit
import ApplicationServices
import Observation
import OSLog
import ServiceManagement

enum StudioTab: String, CaseIterable, Identifiable {
    case wheel = "Wheel", preferences = "Preferences", shortcuts = "Shortcuts", about = "About"
    var id: Self { self }

    var icon: String {
        switch self {
        case .wheel: "circle.dotted.circle"
        case .preferences: "slider.horizontal.3"
        case .shortcuts: "command"
        case .about: "info.circle"
        }
    }
}

@MainActor @Observable
final class AppController: NSObject {
    let store = LauncherStore()
    var tab = StudioTab.wheel
    var banner: String?
    var shortcutReady = false
    var loginStatus = SMAppService.Status.notRegistered
    var gestureTrusted = false

    @ObservationIgnored private lazy var wheel = WheelPanel(store: store)
    @ObservationIgnored private let hotkey = GlobalShortcut()
    @ObservationIgnored private var status: NSStatusItem?
    @ObservationIgnored private weak var editor: NSWindow?
    @ObservationIgnored private var gestureOpened = false
    @ObservationIgnored private let logger = Logger(subsystem: "dev.tarun.perch", category: "launcher")
    @ObservationIgnored var openStudio: (() -> Void)?

    func start() {
        store.start()
        wheel.onEditor = { [weak self] in self?.showStudio(.preferences) }
        wheel.onLaunch = { [weak self] item in self?.launch(item) }
        hotkey.onTrigger = { [weak self] in self?.toggleWheel() }
        hotkey.onGesture = { [weak self] open in
            guard let self else { return }
            if open {
                self.gestureOpened = !self.wheel.isVisible
                if self.gestureOpened { self.wheel.show() }
            } else if self.gestureOpened {
                self.gestureOpened = false
                self.wheel.finishGesture()
            }
        }
        shortcutReady = hotkey.register(store.shortcut)
        hotkey.setGesture(store.gesture)
        refreshSettings()
        syncMenuItem()
        logger.info("Perch started; global shortcut active: \(self.shortcutReady)")
    }

    func setEditor(_ window: NSWindow) {
        editor = window
    }

    func showStudio(_ destination: StudioTab? = nil) {
        wheel.dismiss()
        if let destination { tab = destination }
        NSApp.activate()
        if let editor, editor.isVisible {
            editor.makeKeyAndOrderFront(nil)
        } else {
            openStudio?()
        }
    }

    func toggleWheel() {
        if wheel.isVisible { wheel.dismiss() }
        else { wheel.show() }
    }

    func launch(_ item: LauncherItem) {
        PlatformActions.open(item, focusMode: store.focusMode) { [weak self] message in
            guard let message, let self else { return }
            self.showStudio()
            self.banner = message
        }
    }

    func updateShortcut(_ shortcut: LauncherShortcut) -> Bool {
        guard !shortcutReady || shortcut != store.shortcut else { return true }
        guard hotkey.register(shortcut) else { return false }
        store.shortcut = shortcut
        shortcutReady = true
        return true
    }

    func setGesture(_ mode: GestureMode) {
        store.gesture = mode
        hotkey.setGesture(mode)
        refreshSettings()
    }

    func requestGesturePermission() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        gestureTrusted = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    func refreshSettings() {
        loginStatus = SMAppService.mainApp.status
        gestureTrusted = AXIsProcessTrusted()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch { banner = error.localizedDescription }
        refreshSettings()
    }

    func openLoginSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    func syncMenuItem() {
        if store.hideMenu {
            if let status { NSStatusBar.system.removeStatusItem(status) }
            status = nil
        } else if status == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            let image = PerchDesign.appIcon.copy() as? NSImage
            image?.size = NSSize(width: 18, height: 18)
            item.button?.image = image
            item.button?.setAccessibilityLabel("Perch")
            item.button?.toolTip = "Perch • Click to open wheel"
            item.button?.target = self
            item.button?.action = #selector(statusClicked(_:))
            item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
            status = item
        }
    }

    @objc private func statusClicked(_ button: NSStatusBarButton) {
        guard NSApp.currentEvent?.type == .rightMouseUp else {
            toggleWheel()
            return
        }
        wheel.dismiss()
        let menu = NSMenu()
        let open = menu.addItem(withTitle: "Open Wheel", action: #selector(openFromMenu), keyEquivalent: "")
        open.target = self
        let settings = menu.addItem(withTitle: "Perch Preferences…", action: #selector(settingsFromMenu), keyEquivalent: ",")
        settings.target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Perch", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 3), in: button)
    }

    @objc private func openFromMenu() { wheel.show() }
    @objc private func settingsFromMenu() { showStudio(.preferences) }
}
