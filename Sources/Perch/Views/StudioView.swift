import SwiftUI

struct StudioView: View {
    @Bindable var controller: AppController
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            Group {
                switch controller.tab {
                case .wheel: WheelStudio(controller: controller)
                case .preferences: PreferencesView(controller: controller)
                case .shortcuts: ShortcutsView(controller: controller)
                case .about: AboutView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 800, minHeight: 598)
        .background(.background)
        .background(StudioWindowAccess(onWindow: controller.setEditor))
        .tint(PerchDesign.accent)
        .onAppear {
            controller.openStudio = { openWindow(id: "studio") }
        }
        .alert("Perch", isPresented: Binding(
            get: { controller.banner != nil },
            set: { if !$0 { controller.banner = nil } }
        )) {
            Button("OK", role: .cancel) { controller.banner = nil }
        } message: {
            Text(controller.banner ?? "")
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            HStack(spacing: 9) {
                PerchMark(size: 30)
                Text("Perch")
                    .font(.system(size: 20, weight: .bold))
                    .tracking(-0.6)
            }
            .frame(width: 123, alignment: .leading)

            Spacer(minLength: 0)
            HStack(spacing: 3) {
                ForEach(StudioTab.allCases) { tab in
                    Button { controller.tab = tab } label: {
                        Label(tab.rawValue, systemImage: tab.icon)
                            .font(.system(size: 12, weight: controller.tab == tab ? .semibold : .medium))
                            .foregroundStyle(controller.tab == tab ? PerchDesign.accent : Color.secondary)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background {
                                if controller.tab == tab {
                                    RoundedRectangle(cornerRadius: 7).fill(PerchDesign.accent.opacity(0.13))
                                }
                            }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(controller.tab == tab ? .isSelected : [])
                }
            }
            .padding(3)
            .background(PerchDesign.surface, in: RoundedRectangle(cornerRadius: 10))
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(PerchDesign.rule) }

            Spacer(minLength: 0)
            Button(action: controller.toggleWheel) {
                Label("Open Wheel", systemImage: "arrow.up.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(PerchDesign.graphite)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(PerchDesign.lavender, in: RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
            .help("Show the launcher")
            .frame(width: 123, alignment: .trailing)
        }
        .padding(.horizontal, 24)
        .padding(.top, 34)
        .padding(.bottom, 15)
        .background(.bar)
    }
}
