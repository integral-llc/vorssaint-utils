// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// What a clip is, for the library's type filter. Every clip is exactly one,
/// so the type counts add up to the whole history.
enum ClipboardLibraryCategory: String, CaseIterable {
    case text, richText, link, color, image, file

    init(_ entry: ClipboardHistoryEntry) {
        switch entry.kind {
        case .text:
            if entry.color != nil {
                self = .color
            } else if entry.linkURL != nil {
                self = .link
            } else {
                self = entry.richTextFile == nil ? .text : .richText
            }
        case .image:
            self = .image
        case .files:
            // A single copied picture is an image to the person looking for it.
            let isPicture = entry.filePaths.count == 1
                && ClipboardHistoryImageSupport.isImageFileName(entry.filePaths[0])
            self = isPicture ? .image : .file
        }
    }
}

enum ClipboardLibraryFilter: Hashable {
    case all
    case pinned
    case category(ClipboardLibraryCategory)
    case tag(UUID)
    /// Clips copied from one app, by bundle identifier.
    case app(String)
    /// Clips with a global shortcut.
    case shortcuts

    func includes(_ entry: ClipboardHistoryEntry) -> Bool {
        switch self {
        case .all: return true
        case .pinned: return entry.isPinned
        case .shortcuts: return entry.clipShortcut != nil
        case .category(let category): return ClipboardLibraryCategory(entry) == category
        case .tag(let id): return entry.tagIDs.contains(id)
        case .app(let bundleID): return entry.sourceBundleID == bundleID
        }
    }
}

enum ClipboardLibrarySort: String, CaseIterable {
    /// The history's own order: newest copy first, hand-made moves kept.
    case recent
    /// Oldest first, by when the content first reached history.
    case firstCopied
    case mostUsed
    /// By the clip's title, or its text where it has none.
    case title
}

/// One listing of the history: pinned clips first, then the rest.
struct ClipboardLibraryResult: Equatable {
    let pinned: [ClipboardHistoryEntry]
    let others: [ClipboardHistoryEntry]
    /// Whether a surface shows the pinned clips as their own section. A
    /// plain search lists its matches by relevance in one run, as it always has.
    let isSectioned: Bool

    var entries: [ClipboardHistoryEntry] {
        isSectioned ? pinned + others : others
    }
}

/// The one place every clipboard surface gets its listing from. Search
/// ranking stays with the history's index; this narrows and orders what the
/// search returned.
enum ClipboardLibraryQuery {
    /// - Parameters:
    ///   - searched: the history, or the search's matches ranked by relevance.
    ///   - isSearching: whether `searched` came from a non-empty query.
    static func result(searched: [ClipboardHistoryEntry], isSearching: Bool,
                       filter: ClipboardLibraryFilter = .all,
                       sort: ClipboardLibrarySort = .recent) -> ClipboardLibraryResult {
        let narrowed = filter == .all ? searched : searched.filter(filter.includes)
        // The default listing is exactly the one every surface showed before
        // the library existed.
        if isSearching, filter == .all, sort == .recent {
            return ClipboardLibraryResult(pinned: [], others: narrowed, isSectioned: false)
        }
        let ordered = sorted(narrowed, by: sort)
        return ClipboardLibraryResult(pinned: ordered.filter(\.isPinned),
                                      others: ordered.filter { !$0.isPinned },
                                      isSectioned: true)
    }

    /// Stable: clips that tie keep the order they came in, which is the
    /// history's order or the search's ranking.
    static func sorted(_ entries: [ClipboardHistoryEntry], by sort: ClipboardLibrarySort) -> [ClipboardHistoryEntry] {
        switch sort {
        case .recent:
            return entries
        case .firstCopied:
            return stableSorted(entries, key: \.firstCopiedAt, by: <)
        case .mostUsed:
            return stableSorted(entries, key: \.useCount, by: >)
        case .title:
            return stableSorted(entries, key: titleKey(for:)) {
                $0.localizedStandardCompare($1) == .orderedAscending
            }
        }
    }

    /// The text a clip sorts by under Title A-Z: its title, else what its row shows.
    static func titleKey(for entry: ClipboardHistoryEntry) -> String {
        entry.title ?? String(entry.preview.prefix(200))
    }

    /// Each key is computed once; equal keys keep their incoming order.
    private static func stableSorted<Key>(_ entries: [ClipboardHistoryEntry],
                                          key: (ClipboardHistoryEntry) -> Key,
                                          by precedes: (Key, Key) -> Bool) -> [ClipboardHistoryEntry] {
        entries.enumerated()
            .map { (offset: $0.offset, entry: $0.element, key: key($0.element)) }
            .sorted { lhs, rhs in
                if precedes(lhs.key, rhs.key) { return true }
                if precedes(rhs.key, lhs.key) { return false }
                return lhs.offset < rhs.offset
            }
            .map(\.entry)
    }
}

/// How many clips each sidebar row stands for, over the whole history.
struct ClipboardLibraryCounts: Equatable {
    struct AppCount: Equatable {
        let bundleID: String
        let count: Int
    }

    let total: Int
    let pinned: Int
    /// Clips with a global shortcut.
    let shortcuts: Int
    let categories: [ClipboardLibraryCategory: Int]
    let tags: [UUID: Int]
    /// Most clips first; apps with the same count in bundle id order.
    let apps: [AppCount]

    init(_ entries: [ClipboardHistoryEntry]) {
        var categories: [ClipboardLibraryCategory: Int] = [:]
        var tags: [UUID: Int] = [:]
        var apps: [String: Int] = [:]
        var pinned = 0
        var shortcuts = 0
        for entry in entries {
            if entry.clipShortcut != nil { shortcuts += 1 }
            categories[ClipboardLibraryCategory(entry), default: 0] += 1
            for id in Set(entry.tagIDs) { tags[id, default: 0] += 1 }
            if let bundleID = entry.sourceBundleID { apps[bundleID, default: 0] += 1 }
            if entry.isPinned { pinned += 1 }
        }
        self.total = entries.count
        self.pinned = pinned
        self.shortcuts = shortcuts
        self.categories = categories
        self.tags = tags
        self.apps = apps.map { AppCount(bundleID: $0.key, count: $0.value) }
            .sorted { $0.count == $1.count ? $0.bundleID < $1.bundleID : $0.count > $1.count }
    }
}
