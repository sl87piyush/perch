import AppKit
import SwiftUI

enum PerchDesign {
    static let graphite = Color(red: 23/255, green: 26/255, blue: 32/255)
    static let slate = Color(red: 53/255, green: 57/255, blue: 69/255)
    static let lavender = Color(red: 169/255, green: 184/255, blue: 1)
    static let silver = Color(red: 133/255, green: 139/255, blue: 156/255)
    static let primaryText = Color(red: 245/255, green: 245/255, blue: 247/255)
    static let accent = Color(nsColor: NSColor(name: nil) { appearance in
        if appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua {
            return NSColor(srgbRed: 169/255, green: 184/255, blue: 1, alpha: 1)
        }
        return NSColor(srgbRed: 0.29, green: 0.34, blue: 0.69, alpha: 1)
    })

    static let rule = Color.primary.opacity(0.10)
    static let surface = Color.primary.opacity(0.035)

    @MainActor static let appIcon: NSImage = {
        if let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleIconFile") as? String,
           let url = Bundle.main.url(forResource: name, withExtension: nil),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
    }()

    @MainActor static let icons = NSCache<NSString, NSImage>()
}

struct PerchMark: View {
    var size: CGFloat

    var body: some View {
        Image(nsImage: PerchDesign.appIcon)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct ItemIcon: View {
    let item: LauncherItem
    let size: CGFloat

    var body: some View {
        Group {
            if let image = fileIcon {
                Image(nsImage: image).resizable().scaledToFit()
            } else {
                Image(systemName: item.kind.symbol).font(.system(size: size * 0.55, weight: .medium))
                    .foregroundStyle(PerchDesign.lavender)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(PerchDesign.graphite.gradient, in: RoundedRectangle(cornerRadius: size * 0.24))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var fileIcon: NSImage? {
        guard let url = item.fileURL else { return nil }
        let key = url.path as NSString
        if let image = PerchDesign.icons.object(forKey: key) { return image }
        let resolved = item.bundleID.flatMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }
        let path = FileManager.default.fileExists(atPath: url.path) ? url.path : resolved?.path ?? url.path
        let image = NSWorkspace.shared.icon(forFile: path)
        image.size = NSSize(width: 128, height: 128)
        PerchDesign.icons.setObject(image, forKey: key)
        return image
    }
}

struct Keycaps: View {
    let keys: [String]
    var compact = false

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(keys.enumerated()), id: \.offset) { _, key in
                Text(key)
                    .font(.system(size: compact ? 11 : 12, weight: .medium, design: .monospaced))
                    .padding(.horizontal, compact ? 5 : 8)
                    .frame(minWidth: compact ? 20 : 24, minHeight: compact ? 20 : 26)
                    .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 5))
                    .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(PerchDesign.rule) }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
