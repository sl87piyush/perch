import Foundation
import Observation

@MainActor @Observable
final class WheelSession {
    private(set) var mode: WheelMode
    private(set) var page = 0
    var selection: LauncherItem.ID?
    private let store: LauncherStore

    init(store: LauncherStore) {
        self.store = store
        self.mode = store.mode
    }

    private var allItems: [LauncherItem] { store.entries(in: mode) }

    var pageCount: Int { max(1, (allItems.count + LauncherItem.limit - 1) / LauncherItem.limit) }

    var currentPage: Int { min(page, pageCount - 1) }

    var items: [LauncherItem] {
        Array(allItems.dropFirst(currentPage * LauncherItem.limit).prefix(LauncherItem.limit))
    }

    var selectedItem: LauncherItem? { items.first { $0.id == selection } }

    func reset() {
        mode = store.mode
        page = 0
        selection = nil
    }

    func cycleMode(_ offset: Int) {
        mode = mode.advanced(by: offset)
        page = 0
        selection = nil
    }

    func changePage(_ offset: Int) {
        page = (currentPage + pageCount + offset) % pageCount
        selection = nil
    }

    func step(_ offset: Int) {
        let entries = allItems
        guard !entries.isEmpty else { return }
        let start = currentPage * LauncherItem.limit
        let fallback = offset > 0 ? start - 1 : min(start + LauncherItem.limit, entries.count)
        let position = selection.flatMap { id in entries.firstIndex { $0.id == id } } ?? fallback
        let next = (position + entries.count + offset) % entries.count
        page = next / LauncherItem.limit
        selection = entries[next].id
    }
}
