import AppKit
import ServiceManagement
import UniformTypeIdentifiers

@MainActor
enum PlatformActions {
    static func runningApplication(for item: LauncherItem) -> NSRunningApplication? {
        guard item.kind == .app else { return nil }
        if let identifier = item.bundleID,
           let app = NSRunningApplication.runningApplications(withBundleIdentifier: identifier).first {
            return app
        }
        return NSWorkspace.shared.runningApplications.first { $0.bundleURL?.path == item.target }
    }

    static func open(_ item: LauncherItem, focusMode: Bool, completion: @escaping (String?) -> Void) {
        let workspace = NSWorkspace.shared
        guard let url = item.location else {
            completion("This item has an invalid destination.")
            return
        }

        if item.kind != .website && item.kind != .app && !FileManager.default.fileExists(atPath: url.path) {
            completion("“\(item.title)” could not be found. Remove it from Pinned and add it again.")
            return
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        let finish: (NSRunningApplication?, Error?) -> Void = { app, error in
            DispatchQueue.main.async {
                if let error {
                    completion("Couldn’t open “\(item.title)”. \(error.localizedDescription)")
                    return
                }
                if focusMode, let app {
                    for other in workspace.runningApplications where
                        other.activationPolicy == .regular &&
                        other.processIdentifier != app.processIdentifier {
                        other.hide()
                    }
                }
                completion(nil)
            }
        }

        if item.kind == .app {
            let installed = item.bundleID.flatMap { workspace.urlForApplication(withBundleIdentifier: $0) }
            let applicationURL = runningApplication(for: item)?.bundleURL ??
                (FileManager.default.fileExists(atPath: url.path) ? url : installed ?? url)
            workspace.openApplication(at: applicationURL, configuration: configuration, completionHandler: finish)
        } else {
            workspace.open(url, configuration: configuration, completionHandler: finish)
        }
    }

    static func chooseItems(applicationsOnly: Bool, limit: Int, completion: @escaping ([LauncherItem]) -> Void) {
        let panel = NSOpenPanel()
        panel.message = applicationsOnly ? "Choose applications to pin to your wheel." : "Choose files or folders to pin to your wheel."
        panel.prompt = "Pin"
        panel.allowsMultipleSelection = limit > 1
        panel.canChooseDirectories = !applicationsOnly
        if applicationsOnly {
            panel.allowedContentTypes = [.applicationBundle]
            panel.directoryURL = URL(fileURLWithPath: "/Applications", isDirectory: true)
        }
        present(panel) { response in
            if response == .OK { completion(panel.urls.map(LauncherItem.init(url:))) }
        }
    }

    static func export(_ preset: WheelPreset, completion: @escaping (String) -> Void) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "Perch Wheel.json"
        panel.prompt = "Export"
        present(panel) { response in
            guard response == .OK, let url = panel.url else { return }
            do {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                try encoder.encode(preset).write(to: url, options: .atomic)
            } catch { completion(error.localizedDescription) }
        }
    }

    static func choosePreset(completion: @escaping (Result<WheelPreset, Error>) -> Void) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.prompt = "Import"
        present(panel) { response in
            guard response == .OK, let url = panel.url else { return }
            completion(Result { try JSONDecoder().decode(WheelPreset.self, from: Data(contentsOf: url)) })
        }
    }

    private static func present(_ panel: NSSavePanel, completion: @escaping (NSApplication.ModalResponse) -> Void) {
        if let window = NSApp.keyWindow {
            panel.beginSheetModal(for: window, completionHandler: completion)
        } else {
            panel.begin(completionHandler: completion)
        }
    }
}
