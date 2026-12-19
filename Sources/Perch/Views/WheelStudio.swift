import SwiftUI

struct WheelStudio: View {
    let controller: AppController
    @State private var selection: LauncherItem.ID?
    @State private var showWebsite = false
    @State private var replacement: WheelPreset?
    @State private var hovered: LauncherItem.ID?
    @State private var previewPage = 0

    private var store: LauncherStore { controller.store }
    private var items: [LauncherItem] { store.entries(in: store.mode) }
    private var selectedItem: LauncherItem? { items.first { $0.id == selection } }
    private var pageCount: Int { max(1, (items.count + LauncherItem.limit - 1) / LauncherItem.limit) }
    private var currentPage: Int { min(previewPage, pageCount - 1) }
    private var visibleItems: [LauncherItem] {
        Array(items.dropFirst(currentPage * LauncherItem.limit).prefix(LauncherItem.limit))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 19) {
            heading
            HStack(alignment: .top, spacing: 18) {
                preview
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                collection
                    .frame(width: 282)
            }
        }
        .padding(24)
        .onChange(of: store.mode) { _, _ in
            selection = nil
            previewPage = 0
            hovered = nil
        }
        .sheet(isPresented: $showWebsite) {
            WebsiteSheet { item in add([item]) }
        }
        .confirmationDialog("Replace your pinned items and wheel appearance?",
                            isPresented: Binding(get: { replacement != nil }, set: { if !$0 { replacement = nil } })) {
            Button("Import Wheel", role: .destructive) {
                guard let replacement else { return }
                do {
                    try store.apply(replacement)
                    selection = nil
                } catch {
                    controller.banner = "This file isn’t a valid Perch wheel preset."
                }
                self.replacement = nil
            }
        } message: {
            Text("The imported preset will replace the current wheel.")
        }
    }

    private var heading: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Your launch wheel")
                    .font(.system(size: 30, weight: .semibold)).tracking(-0.9)
                    .accessibilityAddTraits(.isHeader)
                Text("Keep the apps and places you reach for within a shortcut.")
                    .font(.system(size: 13)).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Appearance…", systemImage: "slider.horizontal.3") {
                controller.tab = .preferences
            }
            Menu {
                Button("Import Wheel…", systemImage: "square.and.arrow.down", action: importWheel)
                Button("Export Wheel…", systemImage: "square.and.arrow.up") {
                    PlatformActions.export(.init(items: store.items, style: store.style)) { controller.banner = $0 }
                }
            } label: {
                Label("Wheel Preset", systemImage: "square.and.arrow.up")
                    .font(.system(size: 12, weight: .medium))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
    }

    private var preview: some View {
        GeometryReader { proxy in
            let available = min(proxy.size.width - 48, proxy.size.height - 100, 390)
            let scale = 0.82 + 0.18 * (store.style.diameter - 260) / 240
            let diameter = max(214, available * scale)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(LinearGradient(colors: [PerchDesign.silver, PerchDesign.slate, PerchDesign.graphite],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                WheelFace(
                    items: visibleItems, style: store.style, mode: store.mode, selected: hovered ?? selection,
                    diameter: diameter, preview: true,
                    isRunning: store.isRunning, onHover: { hovered = $0 }, onChoose: { selection = $0.id },
                    pagination: .init(page: currentPage, count: pageCount, change: { offset in
                        previewPage = (currentPage + pageCount + offset) % pageCount
                        selection = nil
                    })
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack(spacing: 6) {
                    Circle().fill(PerchDesign.lavender).frame(width: 6, height: 6)
                    Text("Live preview")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(.white.opacity(0.79))
                .padding(17)

                HStack {
                    if controller.shortcutReady {
                        Keycaps(keys: store.shortcut.keys, compact: true)
                        Text("to open anywhere")
                            .font(.system(size: 11))
                    } else {
                        Text("Set a global shortcut in Preferences")
                            .font(.system(size: 11))
                    }
                    Spacer()
                    Text("\(Int(store.style.diameter)) pt")
                        .font(.system(size: 11, design: .monospaced))
                }
                .foregroundStyle(.white.opacity(0.75))
                .padding(16)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .allowsHitTesting(false)
            }
        }
    }

    private var collection: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    Text("Display mode")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text(store.mode == .pinned ? "\(items.count) / \(LauncherItem.limit)" : "\(items.count) apps")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                Picker("Display mode", selection: Binding(get: { store.mode }, set: { store.mode = $0 })) {
                    ForEach(WheelMode.allCases) { mode in Text(mode.rawValue).tag(mode) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            .padding(13)

            Divider()
            if items.isEmpty {
                VStack(spacing: 7) {
                    Image(systemName: store.mode.symbol).font(.system(size: 19, weight: .light))
                    Text(store.mode == .pinned ? "Pin your first item" : "No \(store.mode.rawValue.lowercased()) apps")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(items) { item in itemRow(item) }
                    }
                    .padding(6)
                }
            }

            Divider()
            if store.mode == .pinned {
                pinnedActions
            } else {
                Button {
                    if let selectedItem { controller.launch(selectedItem) }
                } label: {
                    Label("Open Selected", systemImage: "arrow.up.right")
                        .frame(maxWidth: .infinity)
                }
                .disabled(selectedItem == nil)
                .padding(12)
            }
        }
        .background(PerchDesign.surface, in: RoundedRectangle(cornerRadius: 15))
        .overlay { RoundedRectangle(cornerRadius: 15).strokeBorder(PerchDesign.rule).allowsHitTesting(false) }
    }

    private func itemRow(_ item: LauncherItem) -> some View {
        let selected = selection == item.id
        return Button {
            selection = item.id
            if let index = items.firstIndex(where: { $0.id == item.id }) { previewPage = index / LauncherItem.limit }
        } label: {
            HStack(spacing: 9) {
                ItemIcon(item: item, size: 27)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                    Text(item.kind.label).font(.system(size: 10)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 5)
                if store.isRunning(item) {
                    Circle().fill(PerchDesign.accent).frame(width: 6, height: 6)
                        .accessibilityLabel("Running")
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(selected ? PerchDesign.accent.opacity(0.13) : .clear, in: RoundedRectangle(cornerRadius: 7))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .contextMenu {
            Button("Open") { controller.launch(item) }
            if store.mode == .pinned {
                Button("Remove from Wheel", role: .destructive) { remove(item.id) }
            } else {
                Button("Pin to Wheel") {
                    if !store.add([item]).isEmpty { store.mode = .pinned }
                }
                .disabled(store.items.count >= LauncherItem.limit || store.items.contains { $0.matches(item) })
            }
        }
    }

    private var pinnedActions: some View {
        HStack(spacing: 6) {
            Menu {
                Button("Application…", systemImage: "app") { pick(applicationsOnly: true) }
                Button("File or Folder…", systemImage: "folder") { pick(applicationsOnly: false) }
                Button("Website…", systemImage: "globe") { showWebsite = true }
            } label: {
                Label("Add Item", systemImage: "plus")
                    .font(.system(size: 12, weight: .medium))
            }
            .disabled(items.count >= LauncherItem.limit)
            .help(items.count >= LauncherItem.limit ? "The wheel holds up to 12 pinned items" : "Add a pinned item")

            Spacer(minLength: 3)
            iconButton("chevron.up", "Move earlier", disabled: selection == nil || items.first?.id == selection) {
                if let selection { store.move(selection, by: -1) }
            }
            iconButton("chevron.down", "Move later", disabled: selection == nil || items.last?.id == selection) {
                if let selection { store.move(selection, by: 1) }
            }
            iconButton("minus", "Remove selected item", disabled: selection == nil) {
                if let selection { remove(selection) }
            }
        }
        .padding(10)
    }

    private func iconButton(_ icon: String, _ label: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 11, weight: .medium)).frame(width: 17, height: 17)
        }
        .disabled(disabled)
        .help(label)
        .accessibilityLabel(label)
    }

    private func pick(applicationsOnly: Bool) {
        PlatformActions.chooseItems(applicationsOnly: applicationsOnly, limit: LauncherItem.limit - items.count, completion: add)
    }

    private func add(_ newItems: [LauncherItem]) {
        if let id = store.add(newItems).first { selection = id }
        else if !newItems.isEmpty { controller.banner = "Those items are already pinned or the wheel is full." }
    }

    private func remove(_ id: LauncherItem.ID) {
        store.remove(id)
        if selection == id { selection = nil }
    }

    private func importWheel() {
        PlatformActions.choosePreset { result in
            switch result {
            case .success(let preset): replacement = preset
            case .failure: controller.banner = "This file isn’t a valid Perch wheel preset."
            }
        }
    }
}

private struct WebsiteSheet: View {
    let onAdd: (LauncherItem) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var address = ""
    @State private var title = ""

    private var url: URL? { LauncherItem.websiteURL(address) }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Label("Pin a website", systemImage: "globe")
                .font(.system(size: 19, weight: .semibold))
            TextField("Address", text: $address, prompt: Text("example.com"))
            TextField("Name", text: $title, prompt: Text("Optional"))
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Pin Website") {
                    guard let url else { return }
                    let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
                    onAdd(LauncherItem(title: name.isEmpty ? url.host ?? url.absoluteString : name,
                                       kind: .website, target: url.absoluteString))
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(url == nil)
            }
        }
        .padding(22)
        .frame(width: 380)
    }
}
