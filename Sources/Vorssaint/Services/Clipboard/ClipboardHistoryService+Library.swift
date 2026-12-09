// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine

extension ClipboardHistoryService {
    /// The listing a surface shows: the search's matches, narrowed and
    /// ordered by the library query.
    func libraryEntries(matching query: String, surface: ClipboardHistorySearchSurface,
                        filter: ClipboardLibraryFilter = .all,
                        sort: ClipboardLibrarySort = .recent) -> ClipboardLibraryResult {
        let isSearching = !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return ClipboardLibraryQuery.result(searched: filteredEntries(matching: query, surface: surface),
                                            isSearching: isSearching, filter: filter, sort: sort)
    }

    /// What the history window lists, in the order its selection, ⌘1 to ⌘9
    /// and the arrow keys follow. Only the list layout narrows and sorts;
    /// the shelf keeps the history's own order.
    var quickListing: ClipboardLibraryResult {
        ClipboardQuickLibrary.shared.listing(
            searched: filteredEntries(matching: quickQuery),
            isSearching: !quickQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            appliesChoices: quickLayout == .list)
    }

    /// The order several selected clips are pasted in: the order shown when
    /// a sort rearranges the list, then any selected clip the search hides,
    /// in the history's order. Otherwise the history's order, as before.
    var quickBatchOrder: [ClipboardHistoryEntry] {
        guard quickLayout == .list, ClipboardQuickLibrary.shared.sort != .recent else { return entries }
        let shown = quickListing.entries
        let shownIDs = Set(shown.map(\.id))
        return shown + entries.filter { !shownIDs.contains($0.id) }
    }

    /// Batch clips the sidebar filter no longer shows, such as one whose tag
    /// was just removed: Return or Delete Selected would otherwise act on
    /// them unseen. Clips hidden only by the search stay selected, as before.
    var quickBatchIDsOutsideLibraryFilter: Set<UUID> {
        guard !quickBatchEntryIDs.isEmpty, quickLayout == .list else { return [] }
        let filter = ClipboardQuickLibrary.shared.filter
        guard filter != .all else { return [] }
        return Set(entries.lazy.filter { self.quickBatchEntryIDs.contains($0.id) && !filter.includes($0) }.map(\.id))
    }

    /// A new filter or order starts from its first clip, as a new search
    /// does: a highlight kept from the old order could land anywhere in the
    /// new one, out of sight, and Return or Option-Delete would act on it.
    /// A new filter also drops the batch, which it may hide. A clip with an
    /// unsaved draft keeps the highlight instead: the preview follows it, and
    /// moving it would throw the draft away. The shelf ignores both choices,
    /// so it keeps its selection.
    func observeLibraryChoices() -> AnyCancellable {
        let library = ClipboardQuickLibrary.shared
        // @Published emits its current value on subscribing; only changes count.
        let filters = library.$filter.removeDuplicates().dropFirst().map { _ in true }
        let sorts = library.$sort.removeDuplicates().dropFirst().map { _ in false }
        return filters.merge(with: sorts).sink { [weak self] filterChanged in
            guard let self, self.quickLayout == .list else { return }
            if filterChanged { self.clearQuickBatchSelection() }
            if let editing = self.editingEntryID, let entry = self.entries.first(where: { $0.id == editing }) {
                self.selectQuickEntry(entry)
            } else {
                self.resetQuickSelection()
            }
        }
    }

    var quickSidebarShown: Bool {
        quickLayout == .list && ClipboardQuickLibrary.shared.showsSidebar
    }

    /// The grid moves by rows; rows and the shelf keep their own keys.
    func quickNavigationStep(keyCode: UInt16, modifiers: NSEvent.ModifierFlags, key: String?) -> Int? {
        let library = ClipboardQuickLibrary.shared
        guard quickLayout == .list, library.density == .grid else {
            return ClipboardHistoryNavigation.step(keyCode: keyCode, modifiers: modifiers, key: key,
                                                   layout: quickLayout)
        }
        let listing = quickListing
        let index = listing.entries.firstIndex { $0.id == quickSelectionID } ?? 0
        let sections = listing.isSectioned ? [listing.pinned.count, listing.others.count] : [listing.others.count]
        return ClipboardLibraryGrid.step(keyCode: keyCode, modifiers: modifiers, key: key,
                                         queryIsEmpty: quickQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                                         from: index, sectionSizes: sections, columns: library.gridColumns)
    }
}
