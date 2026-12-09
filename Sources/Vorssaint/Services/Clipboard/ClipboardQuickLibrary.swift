// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Carbon.HIToolbox
import Combine

/// How the list window lays out clips: rows for reading text, square tiles
/// for spotting images.
enum ClipboardLibraryDensity: String, CaseIterable {
    case rows
    case grid
}

/// The list window's library choices and the listing they produce. The
/// shelf of cards ignores them and keeps the history's own order.
final class ClipboardQuickLibrary: ObservableObject {
    static let shared = ClipboardQuickLibrary()

    /// Not remembered, unlike the sort the user picked on purpose: a filter
    /// left on from last time would hide the latest copies without a word.
    /// Hiding the sidebar clears it too, since the sidebar is what shows it.
    @Published var filter: ClipboardLibraryFilter = .all
    @Published var sort: ClipboardLibrarySort {
        didSet { defaults.set(sort.rawValue, forKey: DefaultsKey.clipboardLibrarySort) }
    }
    @Published var showsSidebar: Bool {
        didSet {
            defaults.set(showsSidebar, forKey: DefaultsKey.clipboardLibrarySidebar)
            if !showsSidebar { filter = .all }
        }
    }
    @Published var density: ClipboardLibraryDensity {
        didSet { defaults.set(density.rawValue, forKey: DefaultsKey.clipboardLibraryDensity) }
    }
    /// Tiles per grid row as last laid out; the up and down arrows move by it.
    var gridColumns = 1

    private let defaults: UserDefaults
    private var cachedListing: (searched: [ClipboardHistoryEntry], isSearching: Bool,
                                filter: ClipboardLibraryFilter, sort: ClipboardLibrarySort,
                                result: ClipboardLibraryResult)?
    private var cachedCounts: (entries: [ClipboardHistoryEntry], counts: ClipboardLibraryCounts)?

    /// A value this version does not know, such as one from a newer version,
    /// reads as the default.
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        _sort = Published(initialValue: defaults.string(forKey: DefaultsKey.clipboardLibrarySort)
            .flatMap(ClipboardLibrarySort.init(rawValue:)) ?? .recent)
        _showsSidebar = Published(initialValue: defaults.object(forKey: DefaultsKey.clipboardLibrarySidebar) as? Bool
            ?? true)
        _density = Published(initialValue: defaults.string(forKey: DefaultsKey.clipboardLibraryDensity)
            .flatMap(ClipboardLibraryDensity.init(rawValue:)) ?? .rows)
    }

    /// Whether the window lists the history in its own order, the only
    /// order moving a clip up or down means anything in.
    var keepsHistoryOrder: Bool { filter == .all && sort == .recent }

    /// SwiftUI asks for the listing several times per render and the
    /// keyboard once per key. The search hands back the same array until
    /// something changes, and an untouched array compares by identity.
    /// The shelf passes `appliesChoices: false` and gets the history's own
    /// order, cached the same way.
    func listing(searched: [ClipboardHistoryEntry], isSearching: Bool,
                 appliesChoices: Bool = true) -> ClipboardLibraryResult {
        let filter = appliesChoices ? self.filter : .all
        let sort = appliesChoices ? self.sort : .recent
        if let cached = cachedListing, cached.isSearching == isSearching, cached.filter == filter,
           cached.sort == sort, cached.searched == searched {
            return cached.result
        }
        let result = ClipboardLibraryQuery.result(searched: searched, isSearching: isSearching,
                                                  filter: filter, sort: sort)
        cachedListing = (searched, isSearching, filter, sort, result)
        return result
    }

    /// The sidebar redraws with every selection move, and sorting a clip into
    /// its type reads its whole text; counts wait for the history to change.
    func counts(for entries: [ClipboardHistoryEntry]) -> ClipboardLibraryCounts {
        if let cached = cachedCounts, cached.entries == entries { return cached.counts }
        let counts = ClipboardLibraryCounts(entries)
        cachedCounts = (entries, counts)
        return counts
    }

    /// A filter whose sidebar row is gone, a deleted tag or an app whose last
    /// clip went, falls back to All instead of leaving an empty list with
    /// nothing highlighted to undo it.
    func dropVanishedFilter(tags: Set<UUID>, counts: ClipboardLibraryCounts) {
        switch filter {
        case .tag(let id) where !tags.contains(id):
            filter = .all
        case .app(let bundleID) where !counts.apps.contains(where: { $0.bundleID == bundleID }):
            filter = .all
        case .shortcuts where counts.shortcuts == 0:
            filter = .all
        default:
            break
        }
    }
}

/// Square tiles in rows, one block per section, so the pinned clips stay a
/// section of their own above the rest.
enum ClipboardLibraryGrid {
    /// The picture a tile shows.
    enum Picture: Equatable {
        case stored(name: String)
        case file(path: String)
    }

    /// Decided from the clip alone, a file by its extension: the tile asks
    /// on every redraw, and touching the disk there would stall the window
    /// on a slow or absent volume. The background loader finds out whether
    /// the file reads, and the tile shows the file's name if not.
    static func picture(for entry: ClipboardHistoryEntry) -> Picture? {
        switch entry.kind {
        case .image:
            return entry.imageFile.map { .stored(name: $0) }
        case .files:
            guard entry.filePaths.count == 1, let path = entry.filePaths.first,
                  ClipboardHistoryImageSupport.isImageFileName(path) else { return nil }
            return .file(path: path)
        case .text:
            return nil
        }
    }

    static let tileSide: CGFloat = 128
    static let spacing: CGFloat = 8

    static func columns(fitting width: CGFloat) -> Int {
        guard width.isFinite, width > 0 else { return 1 }
        return max(1, Int((width + spacing) / (tileSide + spacing)))
    }

    /// The tile one row up or down from `index`, in the same column where
    /// that row reaches it, else the row's last tile. Each section starts a
    /// new row, so a short pinned row does not shift the columns below it.
    static func verticalTarget(from index: Int, rowDelta: Int, sectionSizes: [Int], columns: Int) -> Int {
        let rows = rowSpans(sectionSizes: sectionSizes, columns: max(1, columns))
        guard let current = rows.firstIndex(where: { $0.contains(index) }) else { return index }
        let target = rows[min(max(current + rowDelta, 0), rows.count - 1)]
        let column = index - rows[current].lowerBound
        return min(target.lowerBound + column, target.upperBound - 1)
    }

    /// How far a key moves the highlight in the grid, or nil when it is not
    /// a move. Up and down go a row; Control-N and Control-P one tile, as in
    /// the rows. The side arrows walk the tiles only while the search field
    /// is empty, since otherwise they belong to its caret.
    static func step(keyCode: UInt16, modifiers: NSEvent.ModifierFlags, key: String?, queryIsEmpty: Bool,
                     from index: Int, sectionSizes: [Int], columns: Int) -> Int? {
        if modifiers == [.control] && key == "n" { return 1 }
        if modifiers == [.control] && key == "p" { return -1 }
        guard modifiers.isEmpty else { return nil }
        switch Int(keyCode) {
        case kVK_DownArrow, kVK_UpArrow:
            let rowDelta = Int(keyCode) == kVK_DownArrow ? 1 : -1
            return verticalTarget(from: index, rowDelta: rowDelta, sectionSizes: sectionSizes,
                                  columns: columns) - index
        case kVK_RightArrow where queryIsEmpty:
            return 1
        case kVK_LeftArrow where queryIsEmpty:
            return -1
        default:
            return nil
        }
    }

    private static func rowSpans(sectionSizes: [Int], columns: Int) -> [Range<Int>] {
        var rows: [Range<Int>] = []
        var start = 0
        for size in sectionSizes where size > 0 {
            let end = start + size
            rows.append(contentsOf: stride(from: start, to: end, by: columns).map { $0..<min($0 + columns, end) })
            start = end
        }
        return rows
    }
}
