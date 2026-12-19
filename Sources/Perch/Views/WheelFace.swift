import SwiftUI

private extension LauncherItem {
    var wheelTitle: String {
        kind == .folder && target == NSHomeDirectory() ? "Home" : title
    }
}

private struct WheelPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct WheelFace: View {
    let items: [LauncherItem]
    let style: WheelStyle
    let mode: WheelMode
    let selected: LauncherItem.ID?
    let diameter: CGFloat
    let preview: Bool
    let isRunning: (LauncherItem) -> Bool
    let onHover: (LauncherItem.ID?) -> Void
    let onChoose: (LauncherItem) -> Void
    var onMode: (() -> Void)?
    var pagination: Pagination?
    var detailScale: CGFloat = 1

    struct Pagination {
        let page: Int
        let count: Int
        let change: (Int) -> Void
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var hub: CGFloat {
        max(84 * detailScale, diameter * (0.365 + (68 - style.thickness) * 0.003))
    }
    private var orbit: CGFloat { (diameter + hub) / 4 + diameter * 0.012 }
    private var focused: LauncherItem? { items.first { $0.id == selected } }
    private var bounds: CGRect { CGRect(x: 0, y: 0, width: diameter, height: diameter) }

    var body: some View {
        ZStack {
            backdrop.allowsHitTesting(false)
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                sectorButton(item, sector: sector(index))
            }
            hubButton
        }
        .frame(width: diameter, height: diameter)
        .foregroundStyle(PerchDesign.primaryText)
        .environment(\.colorScheme, .dark)
        .onContinuousHover { phase in
            guard case let .active(point) = phase else {
                onHover(nil)
                return
            }
            let index = items.indices.first { sector($0).path(in: bounds).contains(point) }
            let id = index.map { items[$0].id }
            if id != selected || preview { onHover(id) }
        }
        .animation(style.animateSelection && !reduceMotion ? .easeOut(duration: 0.14) : nil, value: selected)
    }

    private func sector(_ index: Int) -> GlassSector {
        GlassSector(index: index, count: items.count, innerRadius: hub / 2)
    }

    private var backdrop: some View {
        ZStack {
            if reduceTransparency {
                Circle().fill(PerchDesign.slate)
            } else if preview {
                Circle().fill(PerchDesign.slate.opacity(0.55))
            } else {
                FrostedDisc(diameter: diameter).frame(width: diameter, height: diameter)
            }
            Circle().fill(RadialGradient(stops: [
                .init(color: PerchDesign.graphite.opacity(0.87), location: 0),
                .init(color: PerchDesign.slate.opacity(0.73), location: 0.76),
                .init(color: PerchDesign.silver.opacity(0.43), location: 1)
            ], center: .center, startRadius: hub / 2, endRadius: diameter / 2))
            Circle().strokeBorder(LinearGradient(
                colors: [.white.opacity(0.83), PerchDesign.silver.opacity(0.6), .white.opacity(0.55)],
                startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2)
        }
        .background {
            if !preview {
                Circle().fill(PerchDesign.graphite.opacity(0.46)).blur(radius: 10).offset(y: 6)
            }
        }
    }

    private func sectorButton(_ item: LauncherItem, sector: GlassSector) -> some View {
        let active = selected == item.id
        let x = diameter / 2 + cos(sector.angle) * orbit
        let y = diameter / 2 + sin(sector.angle) * orbit
        return Button { onChoose(item) } label: {
            ZStack {
                sector.fill(PerchDesign.slate.opacity(sector.index.isMultiple(of: 2) ? 0.09 : 0.19))
                sector.stroke(PerchDesign.silver.opacity(0.22), lineWidth: 0.55)
                if active {
                    sector.fill(RadialGradient(colors: [
                        PerchDesign.lavender.opacity(0.38), PerchDesign.lavender.opacity(0.19),
                        PerchDesign.lavender.opacity(0.52)
                    ], center: .center, startRadius: hub / 2, endRadius: diameter / 2))
                    sector.stroke(PerchDesign.lavender.opacity(0.95), lineWidth: 1)
                        .shadow(color: preview ? .clear : PerchDesign.lavender, radius: preview ? 0 : 5)
                }
                shortcut(item, active: active).position(x: x, y: y)
            }
            .frame(width: diameter, height: diameter)
            .contentShape(sector)
        }
        .buttonStyle(WheelPressStyle())
        .contentShape(sector)
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(active ? .isSelected : [])
        .zIndex(active ? 1 : 0)
    }

    private func shortcut(_ item: LauncherItem, active: Bool) -> some View {
        let spacing = items.count > 1 ? 2 * orbit * sin(.pi / CGFloat(items.count)) : diameter
        let room = min(spacing, (diameter - hub) / 2)
        let names = style.showNames && room > 50 * detailScale
        let size = min(style.iconSize * diameter / style.diameter * 1.36, room * (names ? 0.55 : 0.72))
        return VStack(spacing: 2 * detailScale) {
            ItemIcon(item: item, size: size)
                .shadow(color: preview ? .clear : (active ? PerchDesign.lavender : .black.opacity(0.24)), radius: preview ? 0 : (active ? 8 : 2), y: preview ? 0 : 1)
                .overlay(alignment: .topTrailing) {
                    if style.showRunning && isRunning(item) {
                        Circle().fill(PerchDesign.lavender).frame(width: 5 * detailScale, height: 5 * detailScale)
                    }
                }
            if names {
                Text(item.wheelTitle)
                    .font(.system(size: min(13 * detailScale, max(9 * detailScale, diameter * 0.028)), weight: .semibold))
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .shadow(color: preview ? .clear : .black.opacity(0.45), radius: preview ? 0 : 1, y: preview ? 0 : 1)
            }
        }
        .frame(width: min(diameter * 0.25, spacing * 0.79))
    }

    private var hubButton: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [PerchDesign.graphite, PerchDesign.slate.opacity(0.86),
                                                    PerchDesign.silver.opacity(0.44)],
                                         center: .center, startRadius: 0, endRadius: hub / 2))
                .overlay { Circle().strokeBorder(PerchDesign.silver.opacity(0.6)) }
                .shadow(color: preview ? .clear : .black.opacity(0.32), radius: preview ? 0 : 6, y: preview ? 0 : 3)
            VStack(spacing: 4) {
                if let onMode {
                    Button(action: onMode) {
                        centerLabel
                            .frame(width: hub, height: (pagination?.count ?? 1) > 1 ? nil : hub)
                            .contentShape(Circle())
                    }
                        .buttonStyle(WheelPressStyle())
                        .accessibilityLabel("Switch display mode, \(mode.rawValue)")
                } else {
                    centerLabel
                }
                if let pagination, pagination.count > 1 { paginationControls(pagination) }
            }
        }
        .frame(width: hub, height: hub)
        .contentShape(Circle())
        .zIndex(2)
    }

    private var centerLabel: some View {
        let paged = (pagination?.count ?? 1) > 1
        return VStack(spacing: hub * 0.035) {
            if !paged || hub > 112 {
                if let focused {
                    ItemIcon(item: focused, size: hub * 0.24)
                } else {
                    Image(systemName: mode.symbol).font(.system(size: hub * 0.17))
                        .foregroundStyle(PerchDesign.lavender)
                }
            }
            Text(focused?.wheelTitle ?? (items.isEmpty ? "No items" : mode.rawValue))
                .font(.system(size: max(11 * detailScale, hub * 0.105), weight: .semibold))
                .lineLimit(1).minimumScaleFactor(0.7)
            if let focused, !paged {
                Text("Open \(focused.kind.label.lowercased())")
                    .font(.system(size: max(9 * detailScale, hub * 0.065)))
                    .foregroundStyle(PerchDesign.primaryText.opacity(0.68))
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
        }
        .frame(width: hub * 0.83)
        .contentShape(Rectangle())
    }

    private func paginationControls(_ pagination: Pagination) -> some View {
        HStack(spacing: 3) {
            pageButton("chevron.left", offset: -1, pagination: pagination)
            Text("\(pagination.page + 1)/\(pagination.count)")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
            pageButton("chevron.right", offset: 1, pagination: pagination)
        }
        .foregroundStyle(.white.opacity(0.8))

    }

    private func pageButton(_ image: String, offset: Int, pagination: Pagination) -> some View {
        Button { pagination.change(offset) } label: {
            Image(systemName: image).font(.system(size: 10, weight: .semibold))
                .frame(width: 22, height: 22)
                .background(.white.opacity(0.08), in: Circle())
        }
        .buttonStyle(WheelPressStyle())
        .accessibilityLabel(offset < 0 ? "Previous page" : "Next page")
    }
}

struct WheelOverlay: View {
    let store: LauncherStore
    let session: WheelSession
    let diameter: CGFloat
    let onLaunch: (LauncherItem) -> Void
    let onDismiss: () -> Void

    var body: some View {
        WheelFace(items: session.items, style: store.style, mode: session.mode, selected: session.selection,
                  diameter: diameter, preview: false, isRunning: store.isRunning,
                  onHover: { session.selection = $0 }, onChoose: onLaunch,
                  onMode: { session.cycleMode(1) },
                  pagination: .init(page: session.currentPage, count: session.pageCount, change: session.changePage))
        .padding(20)
        .background {
            Color.clear.contentShape(Rectangle()).onTapGesture(perform: onDismiss)
        }
        .accessibilityIdentifier("perch-wheel")
    }
}
