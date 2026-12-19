import SwiftUI

struct ShortcutsView: View {
    let controller: AppController

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 19) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Keyboard shortcuts").font(.system(size: 30, weight: .semibold)).tracking(-0.9)
                        .accessibilityAddTraits(.isHeader)
                    Text("Open the wheel from any app, then use these keys to move around.")
                        .font(.system(size: 13)).foregroundStyle(.secondary)
                }
                HStack {
                    Label("Open or close the wheel", systemImage: "circle.dotted.circle")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    if controller.shortcutReady { Keycaps(keys: controller.store.shortcut.keys) }
                    Button("Edit in Preferences") { controller.tab = .preferences }
                }
                .padding(14)
                .background(PerchDesign.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 12))
                HStack(alignment: .top, spacing: 16) {
                    section("Navigation", rows: [
                        ("Previous / next item", ["←", "→"]),
                        ("Previous / next mode", ["[", "]"]),
                        ("Previous / next page", ["Page Up", "Page Down"]),
                        ("Clear selection or close", ["Esc"])
                    ])
                    section("Actions", rows: [
                        ("Open selected item", ["Return"]),
                        ("Hide selected app", ["↓"]),
                        ("Unhide selected app", ["↑"]),
                        ("Open Perch Preferences", [","])
                    ])
                }
            }
            .padding(24)
        }
    }

    private func section(_ title: String, rows: [(String, [String])]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.system(size: 14, weight: .semibold))
                .padding(13)
                .accessibilityAddTraits(.isHeader)
            ForEach(rows, id: \.0) { label, keys in
                Divider()
                HStack {
                    Text(label).font(.system(size: 12))
                    Spacer()
                    Keycaps(keys: keys)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
            }
        }
        .frame(maxWidth: .infinity)
        .background(PerchDesign.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(PerchDesign.rule).allowsHitTesting(false) }
    }
}
