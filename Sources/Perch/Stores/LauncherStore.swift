import AppKit
import Observation

@MainActor @Observable
final class LauncherStore {
    private enum Key {
        static let items = "pinnedItems"
        static let recent = "recentItems"
        static let style = "wheelStyle"
        static let shortcut = "launcherShortcut"
        static let mode = "wheelMode"
        static let hideMenu = "hideMenuItem"
        static let focusMode = "focusMode"
        static let gesture = "gesture"
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var observers: [any NSObjectProtocol] = []

    private(set) var items: [LauncherItem] { didSet { save(items, as: Key.items) } }
    private(set) var recent: [LauncherItem] { didSet { save(recent, as: Key.recent) } }
    private(set) var running: [LauncherItem] = []
    var style: WheelStyle { didSet { save(style, as: Key.style) } }
    var shortcut: LauncherShortcut { didSet { save(shortcut, as: Key.shortcut) } }
    var mode: WheelMode { didSet { defaults.set(mode.rawValue, forKey: Key.mode) } }
    var hideMenu: Bool { didSet { defaults.set(hideMenu, forKey: Key.hideMenu) } }
    var focusMode: Bool { didSet { defaults.set(focusMode, forKey: Key.focusMode) } }
    var gesture: GestureMode { didSet { defaults.set(gesture.rawValue, forKey: Key.gesture) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        items = Self.load(Key.items, from: defaults) ?? Self.initialItems()
        recent = Self.load(Key.recent, from: defaults) ?? []
        style = (Self.load(Key.style, from: defaults) ?? WheelStyle()).bounded
        shortcut = Self.load(Key.shortcut, from: defaults) ?? .standard
        mode = WheelMode(rawValue: defaults.string(forKey: Key.mode) ?? "") ?? .pinned
        hideMenu = defaults.bool(forKey: Key.hideMenu)
        focusMode = defaults.bool(forKey: Key.focusMode)
        gesture = GestureMode(rawValue: defaults.string(forKey: Key.gesture) ?? "") ?? .off
    }

    func start() {
        guard observers.isEmpty else { return }
        refreshRunning()
        if let frontmost = NSWorkspace.shared.frontmostApplication { remember(frontmost) }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.didActivateApplicationNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                MainActor.assumeIsolated {
                    self?.refreshRunning()
                    if name == NSWorkspace.didActivateApplicationNotification,
                       let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
                        self?.remember(app)
                    }
                }
            })
        }
    }

    func entries(in mode: WheelMode) -> [LauncherItem] {
        switch mode {
        case .pinned: items
        case .running: running
        case .recent: recent
        }
    }

    func isRunning(_ item: LauncherItem) -> Bool {
        running.contains { $0.matches(item) }
    }

    @discardableResult
    func add(_ newItems: [LauncherItem]) -> [LauncherItem.ID] {
        var added: [LauncherItem] = []
        for item in newItems where item.isValid && items.count + added.count < LauncherItem.limit {
            if !items.contains(where: { $0.matches(item) }) && !added.contains(where: { $0.matches(item) }) {
                added.append(item)
            }
        }
        items += added
        return added.map(\.id)
    }

    func remove(_ id: LauncherItem.ID) {
        items.removeAll { $0.id == id }
    }

    func move(_ id: LauncherItem.ID, by offset: Int) {
        guard let index = items.firstIndex(where: { $0.id == id }),
              items.indices.contains(index + offset) else { return }
        items.swapAt(index, index + offset)
    }

    func apply(_ preset: WheelPreset) throws {
        guard preset.version == 1, preset.items.count <= LauncherItem.limit,
              preset.items.allSatisfy(\.isValid),
              Set(preset.items.map(\.id)).count == preset.items.count else {
            throw CocoaError(.fileReadCorruptFile)
        }
        items = preset.items
        style = preset.style.bounded
        mode = .pinned
    }

    private func refreshRunning() {
        let previous = running
        running = NSWorkspace.shared.runningApplications.compactMap { app in
            guard var item = Self.entry(for: app) else { return nil }
            if let existing = previous.first(where: { $0.matches(item) }) { item.id = existing.id }
            return item
        }.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    private func remember(_ app: NSRunningApplication) {
        guard var item = Self.entry(for: app), recent.first?.matches(item) != true else { return }
        if let existing = recent.first(where: { $0.matches(item) }) { item.id = existing.id }
        recent = Array(([item] + recent.filter { !$0.matches(item) }).prefix(LauncherItem.limit))
    }

    private static func entry(for app: NSRunningApplication) -> LauncherItem? {
        guard app.activationPolicy == .regular, !app.isTerminated,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier,
              let url = app.bundleURL, let name = app.localizedName else { return nil }
        return LauncherItem(title: name, kind: .app, target: url.path, bundleID: app.bundleIdentifier)
    }

    private static func initialItems() -> [LauncherItem] {
        let identifiers = ["com.apple.finder", "com.apple.Safari", "com.apple.Notes", "com.apple.Terminal"]
        let apps = identifiers.compactMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        return (apps + [downloads, FileManager.default.homeDirectoryForCurrentUser].compactMap { $0 })
            .map(LauncherItem.init(url:))
    }

    private func save<T: Encodable>(_ value: T, as key: String) {
        if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
    }

    private static func load<T: Decodable>(_ key: String, from defaults: UserDefaults) -> T? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
}
