import AppKit
import Carbon

enum WheelMode: String, Codable, CaseIterable, Identifiable {
    case pinned = "Pinned", running = "Running", recent = "Recent"

    var id: Self { self }

    var symbol: String {
        switch self {
        case .pinned: "pin"
        case .running: "bolt"
        case .recent: "clock"
        }
    }

    func advanced(by offset: Int) -> Self {
        let modes = Self.allCases
        let index = modes.firstIndex(of: self) ?? 0
        return modes[(index + offset + modes.count) % modes.count]
    }
}

enum WheelPosition: String, Codable, CaseIterable, Identifiable {
    case cursor = "At the pointer", screen = "Screen center"
    var id: Self { self }
}

enum GestureMode: String, Codable, CaseIterable, Identifiable {
    case off = "Off", doublePress = "Double-press ⌘⌥"
    var id: Self { self }
}

struct WheelStyle: Codable, Equatable {
    var diameter = 380.0
    var thickness = 68.0
    var iconSize = 37.0
    var position = WheelPosition.cursor
    var showNames = true
    var showRunning = true
    var animateOpen = true
    var animateSelection = true

    var bounded: Self {
        var value = self
        value.diameter = min(max(value.diameter, 260), 500)
        value.thickness = min(max(value.thickness, 46), 96)
        value.iconSize = min(max(value.iconSize, 24), 56)
        return value
    }
}

struct LauncherItem: Codable, Equatable, Identifiable {
    static let limit = 12

    enum Kind: String, Codable {
        case app, folder, file, website

        var label: String {
            switch self {
            case .app: "Application"
            case .folder: "Folder"
            case .file: "File"
            case .website: "Website"
            }
        }

        var symbol: String {
            switch self {
            case .app: "app"
            case .folder: "folder.fill"
            case .file: "doc.fill"
            case .website: "globe"
            }
        }
    }

    var id = UUID()
    var title: String
    var kind: Kind
    var target: String
    var bundleID: String? = nil

    var fileURL: URL? {
        guard kind != .website else { return nil }
        return URL(fileURLWithPath: target)
    }

    var location: URL? {
        kind == .website ? Self.websiteURL(target) : fileURL
    }

    var isValid: Bool {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        if kind == .website { return location != nil }
        return target.hasPrefix("/") && !target.contains("\0")
    }

    init(title: String, kind: Kind, target: String, bundleID: String? = nil) {
        self.title = title
        self.kind = kind
        self.target = target
        self.bundleID = bundleID
    }

    init(url: URL) {
        let values = try? url.resourceValues(forKeys: [.localizedNameKey, .isDirectoryKey])
        let isApp = url.pathExtension.lowercased() == "app"
        let fallback = isApp ? url.deletingPathExtension().lastPathComponent : url.lastPathComponent
        let name = values?.localizedName ?? fallback
        self.init(
            title: isApp && name.hasSuffix(".app") ? String(name.dropLast(4)) : name,
            kind: isApp ? .app : (values?.isDirectory == true ? .folder : .file),
            target: url.standardizedFileURL.path,
            bundleID: isApp ? Bundle(url: url)?.bundleIdentifier : nil
        )
    }

    func matches(_ other: Self) -> Bool {
        kind == other.kind && (
            target == other.target || (kind == .app && bundleID != nil && bundleID == other.bundleID)
        )
    }

    static func websiteURL(_ input: String) -> URL? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty,
              let parts = URLComponents(string: text.contains("://") ? text : "https://" + text),
              let scheme = parts.scheme?.lowercased(), ["https", "http"].contains(scheme),
              let host = parts.host, !host.isEmpty, parts.user == nil, parts.password == nil
        else { return nil }
        return parts.url
    }
}

struct WheelPreset: Codable {
    var version = 1
    var items: [LauncherItem]
    var style: WheelStyle
}

struct LauncherShortcut: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: UInt32
    var keyName: String

    static let standard = Self(keyCode: UInt32(kVK_Space), modifiers: UInt32(controlKey | optionKey), keyName: "Space")

    var keys: [String] {
        let pairs = [(controlKey, "⌃"), (optionKey, "⌥"), (shiftKey, "⇧"), (cmdKey, "⌘")]
        return pairs.compactMap { modifiers & UInt32($0.0) != 0 ? $0.1 : nil } + [keyName]
    }

    init(keyCode: UInt32, modifiers: UInt32, keyName: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.keyName = keyName
    }

    init?(event: NSEvent) {
        let keys: [(NSEvent.ModifierFlags, Int)] = [
            (.command, cmdKey), (.control, controlKey), (.option, optionKey), (.shift, shiftKey)
        ]
        let modifiers = keys.reduce(UInt32(0)) { flags, key in
            event.modifierFlags.contains(key.0) ? flags | UInt32(key.1) : flags
        }
        guard modifiers & UInt32(cmdKey | controlKey | optionKey) != 0 else { return nil }
        let names: [Int: String] = [
            kVK_Space: "Space", kVK_Tab: "Tab", kVK_Return: "Return", kVK_Delete: "Delete",
            kVK_ForwardDelete: "Forward Delete", kVK_LeftArrow: "←", kVK_RightArrow: "→",
            kVK_UpArrow: "↑", kVK_DownArrow: "↓", kVK_Home: "Home", kVK_End: "End",
            kVK_PageUp: "Page Up", kVK_PageDown: "Page Down", kVK_F1: "F1", kVK_F2: "F2",
            kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7",
            kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12"
        ]
        let name = names[Int(event.keyCode)] ?? event.charactersIgnoringModifiers?.uppercased()
        guard let name, !name.isEmpty, name.unicodeScalars.allSatisfy({
            !CharacterSet.controlCharacters.contains($0) && !CharacterSet.illegalCharacters.contains($0)
        }) else { return nil }
        self.init(keyCode: UInt32(event.keyCode), modifiers: modifiers, keyName: name)
    }
}
