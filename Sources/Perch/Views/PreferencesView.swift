import SwiftUI

struct PreferencesView: View {
    let controller: AppController
    @State private var recording = false
    @State private var keyMonitor: Any?
    @State private var shortcutError: String?
    @State private var showsPreview = false
    @State private var previewSelection: LauncherItem.ID?

    private var store: LauncherStore { controller.store }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 19) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Preferences").font(.system(size: 30, weight: .semibold)).tracking(-0.9)
                        .accessibilityAddTraits(.isHeader)
                    Text("Adjust how Perch opens and how the wheel behaves.")
                        .font(.system(size: 13)).foregroundStyle(.secondary)
                }
                HStack(alignment: .top, spacing: 16) {
                    VStack(spacing: 15) {
                        group("Activation", icon: "bolt.circle") { activation }
                        group("System", icon: "macwindow") { system }
                    }
                    .frame(maxWidth: .infinity)
                    VStack(spacing: 15) {
                        group("Wheel appearance", icon: "circle.dotted") {
                            appearancePreview
                            appearance
                        }
                        group("Motion", icon: "waveform.path") { motion }
                    }
                    .frame(maxWidth: .infinity)
                }
                HStack(spacing: 9) {
                    PerchMark(size: 22)
                    Text("Perch").font(.system(size: 12, weight: .semibold))
                    Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                .padding(.top, 2)
                .accessibilityElement(children: .combine)
            }
            .padding(24)
        }
        .onDisappear(perform: stopRecording)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
            if recording { stopRecording() }
        }
    }

    private var activation: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Text("Global shortcut").font(.system(size: 12, weight: .medium))
                Spacer()
                Button {
                    if recording { stopRecording() }
                    else { beginRecording() }
                } label: {
                    if recording { Text("Press shortcut…").padding(.vertical, 3) }
                    else { Keycaps(keys: store.shortcut.keys, compact: true) }
                }
                .help(recording ? "Press Escape to cancel" : "Record a new shortcut")
                .accessibilityLabel(recording ? "Stop recording" : "Record global shortcut")
                .accessibilityValue(store.shortcut.keys.joined(separator: " "))
                Button {
                    if controller.updateShortcut(.standard) { shortcutError = nil }
                    else { shortcutError = "The default shortcut is already in use." }
                } label: {
                    Image(systemName: "arrow.counterclockwise").frame(width: 15)
                }
                .disabled(store.shortcut == .standard && controller.shortcutReady)
                .help("Restore default shortcut")
                .accessibilityLabel("Restore default shortcut")
            }
            if let shortcutError {
                Text(shortcutError).font(.system(size: 11)).foregroundStyle(.red)
            } else if !controller.shortcutReady {
                Text("This shortcut is unavailable. Record a different combination.")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Divider()
            Picker("Modifier gesture", selection: Binding(get: { store.gesture }, set: controller.setGesture)) {
                ForEach(GestureMode.allCases) { mode in Text(mode.rawValue).tag(mode) }
            }
            if store.gesture == .doublePress {
                Text("Press ⌘⌥ twice and hold on the second press. Select an item, then release to open it.")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                if !controller.gestureTrusted {
                    Button("Allow gesture in Accessibility…", action: controller.requestGesturePermission)
                }
            }
        }
    }

    private var system: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: Binding(
                get: { controller.loginStatus == .enabled || controller.loginStatus == .requiresApproval },
                set: controller.setLaunchAtLogin
            )) {
                Text("Launch at login")
            }
            if controller.loginStatus == .requiresApproval {
                Button("Open Login Items Settings…", action: controller.openLoginSettings)
            }
            Toggle("Hide menu bar icon", isOn: Binding(
                get: { store.hideMenu },
                set: { store.hideMenu = $0; controller.syncMenuItem() }
            ))
            Toggle("Hide other apps after switching", isOn: Binding(
                get: { store.focusMode }, set: { store.focusMode = $0 }
            ))
        }
        .toggleStyle(.checkbox)
    }

    private var appearancePreview: some View {
        let style = store.style
        let items = Array(store.entries(in: store.mode).prefix(LauncherItem.limit))
        let scale = 0.42
        let previewDiameter = style.diameter * scale

        return ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: 12)
                .fill(LinearGradient(colors: [PerchDesign.silver, PerchDesign.slate, PerchDesign.graphite],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))

            if showsPreview {
                WheelFace(
                    items: items, style: style, mode: store.mode, selected: previewSelection,
                    diameter: previewDiameter, preview: true, isRunning: store.isRunning,
                    onHover: { previewSelection = $0 }, onChoose: { previewSelection = $0.id },
                    detailScale: scale
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            Text("Live preview")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.84))
                .padding(8)
                .allowsHitTesting(false)
        }
        .frame(height: 230)
        .task {
            // Let the controls draw before mounting the interactive preview.
            try? await Task.sleep(for: .milliseconds(35))
            guard !Task.isCancelled else { return }
            showsPreview = true
        }
    }

    private var appearance: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 4) {
                ForEach([("Tiny", 260.0), ("Small", 320.0), ("Medium", 380.0), ("Large", 440.0), ("XL", 500.0)], id: \.0) { preset in
                    Button(preset.0) {
                        var style = store.style
                        style.diameter = preset.1
                        style.thickness = 46 + (preset.1 - 260) / 5
                        style.iconSize = 25 + (preset.1 - 260) / 10
                        store.style = style
                    }
                    .buttonStyle(.bordered)
                    .tint(store.style.diameter == preset.1 ? PerchDesign.accent : .secondary)
                    .frame(maxWidth: .infinity)
                }
            }
            measurement("Diameter", key: \.diameter, range: 260...500)
            measurement("Ring width", key: \.thickness, range: 46...96)
            measurement("Icon size", key: \.iconSize, range: 24...56)
            Divider()
            Picker("Position", selection: styleBinding(\.position)) {
                ForEach(WheelPosition.allCases) { position in Text(position.rawValue).tag(position) }
            }
            Toggle("Show item names", isOn: styleBinding(\.showNames))
            Toggle("Mark running apps", isOn: styleBinding(\.showRunning))
        }
        .toggleStyle(.checkbox)
    }

    private var motion: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("Animate wheel opening", isOn: styleBinding(\.animateOpen))
            Toggle("Animate selection changes", isOn: styleBinding(\.animateSelection))
        }
        .toggleStyle(.checkbox)
    }

    private func styleBinding<Value>(_ key: WritableKeyPath<WheelStyle, Value>) -> Binding<Value> {
        Binding(get: { store.style[keyPath: key] }, set: { store.style[keyPath: key] = $0 })
    }

    private func measurement(_ title: String, key: WritableKeyPath<WheelStyle, Double>,
                             range: ClosedRange<Double>) -> some View {
        HStack(spacing: 10) {
            Text(title).frame(width: 62, alignment: .leading)
            Slider(value: styleBinding(key), in: range, step: 1) { Text(title) }.labelsHidden()
            Text("\(Int(store.style[keyPath: key])) pt")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 46, alignment: .trailing)
        }
    }

    private func group<Content: View>(_ title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Divider()
            content()
                .font(.system(size: 12))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PerchDesign.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(PerchDesign.rule).allowsHitTesting(false) }
    }

    private func beginRecording() {
        stopRecording()
        recording = true
        shortcutError = nil
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            MainActor.assumeIsolated {
                if event.keyCode == 53 {
                    stopRecording()
                } else if let shortcut = LauncherShortcut(event: event) {
                    if controller.updateShortcut(shortcut) { stopRecording() }
                    else { shortcutError = "That shortcut is already in use. Try another combination." }
                } else {
                    shortcutError = "Use Control, Option, or Command with another key."
                }
            }
            return nil
        }
    }

    private func stopRecording() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        recording = false
    }
}
