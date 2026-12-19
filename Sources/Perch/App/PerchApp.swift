import AppKit
import SwiftUI

@main
struct PerchApp: App {
    @NSApplicationDelegateAdaptor(PerchDelegate.self) private var delegate

    var body: some Scene {
        WindowGroup("Perch", id: "studio") {
            StudioView(controller: delegate.controller)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 930, height: 652)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Perch") { delegate.controller.showStudio(.about) }
            }
            CommandGroup(replacing: .newItem) {
                Button("Open Perch") { delegate.controller.showStudio() }
                Button("Open Wheel") { delegate.controller.toggleWheel() }
            }
            CommandGroup(replacing: .appSettings) {
                Button("Preferences…") { delegate.controller.showStudio(.preferences) }
                    .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}

@MainActor
final class PerchDelegate: NSObject, NSApplicationDelegate {
    let controller = AppController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.applicationIconImage = PerchDesign.appIcon
        controller.start()
        NSApp.activate()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        controller.refreshSettings()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { controller.showStudio() }
        return false
    }
}

struct StudioWindowAccess: NSViewRepresentable {
    let onWindow: (NSWindow) -> Void

    func makeNSView(context: Context) -> WindowView {
        let view = WindowView()
        view.onWindow = onWindow
        return view
    }

    func updateNSView(_ view: WindowView, context: Context) {
        view.onWindow = onWindow
    }

    final class WindowView: NSView {
        var onWindow: ((NSWindow) -> Void)?
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            onWindow?(window)
        }
    }
}
