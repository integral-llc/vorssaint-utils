// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Title and tag changes to a history, as pure transforms over the entry
/// list. The service applies one with `applyLibraryEdit` and checks it with
/// `keepsEdit` before saving.
enum ClipboardLibraryEditing {
    static let maxTitleCharacters = 80

    /// One trimmed line capped at `maxTitleCharacters`; nil when nothing is left.
    static func normalizedTitle(_ raw: String) -> String? {
        let line = raw.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let capped = String(line.prefix(maxTitleCharacters)).trimmingCharacters(in: .whitespaces)
        return capped.isEmpty ? nil : capped
    }

    static func settingTitle(_ title: String?, on id: UUID,
                             in entries: [ClipboardHistoryEntry]) -> [ClipboardHistoryEntry] {
        entries.map { entry in
            guard entry.id == id else { return entry }
            var titled = entry
            titled.title = title
            return titled
        }
    }

    /// Adds or removes one tag on the given clips. A clip that loses its last
    /// tag (and is not pinned) is released like an unpinned one.
    static func settingTag(_ tagID: UUID, assigned: Bool, on ids: Set<UUID>,
                           in entries: [ClipboardHistoryEntry], now: Date = Date()) -> [ClipboardHistoryEntry] {
        let changed = entries.map { entry -> ClipboardHistoryEntry in
            guard ids.contains(entry.id), entry.tagIDs.contains(tagID) != assigned else { return entry }
            var tagged = entry
            tagged.tagIDs = assigned ? entry.tagIDs + [tagID] : entry.tagIDs.filter { $0 != tagID }
            return tagged
        }
        return released(changed, previous: entries, now: now)
    }

    /// Takes a deleted tag off every clip carrying it. Unlike untagging one
    /// clip, the clips keep their place and date: refreshing them all would
    /// push the newest recent clips past the item limit. Which of them the
    /// limits then remove is counted by `tagDeletion` for the user to
    /// confirm.
    static func removingTag(_ tagID: UUID, from entries: [ClipboardHistoryEntry]) -> [ClipboardHistoryEntry] {
        entries.map { entry in
            guard entry.tagIDs.contains(tagID) else { return entry }
            var untagged = entry
            untagged.tagIDs = entry.tagIDs.filter { $0 != tagID }
            return untagged
        }
    }

    /// The edit that deletes `tagID`, once `confirm` accepts how many clips
    /// the item limit and retention period remove after it: clips only that
    /// tag kept. Nil when declined, and nothing has changed. The edit takes
    /// the history as it is when applied, since a copy can land while the
    /// confirmation is open.
    static func tagDeletion(_ tagID: UUID, in entries: [ClipboardHistoryEntry],
                            retained: ([ClipboardHistoryEntry]) -> [ClipboardHistoryEntry],
                            confirm: (_ removedCount: Int) -> Bool)
        -> (([ClipboardHistoryEntry]) -> [ClipboardHistoryEntry])? {
        let edited = removingTag(tagID, from: entries)
        guard confirm(edited.count - retained(edited).count) else { return nil }
        return { removingTag(tagID, from: $0) }
    }

    /// A clip that just stopped being kept counts as used now and moves to
    /// the top of the recent ones, the way an unpinned clip does. Left where
    /// it was, an old clip would fall to the item limit or the retention
    /// period on the spot, and dropping a tag would silently delete content.
    static func released(_ entries: [ClipboardHistoryEntry], previous: [ClipboardHistoryEntry],
                         now: Date) -> [ClipboardHistoryEntry] {
        let previouslyKept = Set(previous.lazy.filter(\.isKept).map(\.id))
        var releasedEntries: [ClipboardHistoryEntry] = []
        var others: [ClipboardHistoryEntry] = []
        for entry in entries {
            if previouslyKept.contains(entry.id), !entry.isKept {
                var refreshed = entry
                refreshed.copiedAt = now
                releasedEntries.append(refreshed)
            } else {
                others.append(entry)
            }
        }
        guard !releasedEntries.isEmpty else { return entries }
        let firstRecent = others.firstIndex { !$0.isPinned } ?? others.endIndex
        others.insert(contentsOf: releasedEntries, at: firstRecent)
        return others
    }

    /// The clips an edit added or changed.
    static func changedIDs(from previous: [ClipboardHistoryEntry],
                           to edited: [ClipboardHistoryEntry]) -> Set<UUID> {
        let before = Dictionary(previous.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return Set(edited.lazy.filter { before[$0.id] != $0 }.map(\.id))
    }

    /// A reuse counts the use and fixes the first copy date, and either can
    /// grow a clip's saved record. When the kept clips would then overflow
    /// the saved file, the next save would drop one of them, so the reuse
    /// gives up the least it must: the new count first (one use), then the
    /// new first copy record (a date lost for good), then both. Either is
    /// worth less than a pinned or tagged clip. The clip still moves up.
    static func fittingReuseRecords(_ updated: [ClipboardHistoryEntry], previous: [ClipboardHistoryEntry],
                                    byteLimit: Int) -> [ClipboardHistoryEntry] {
        let fits = { ClipboardHistoryEditing.keptEntriesFit($0, byteLimit: byteLimit) }
        guard !fits(updated) else { return updated }
        let before = Dictionary(previous.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        func restoring(useCounts: Bool, firstCopies: Bool) -> [ClipboardHistoryEntry] {
            updated.map { entry in
                guard let old = before[entry.id] else { return entry }
                var entry = firstCopies ? entry.keepingFirstCopyRecord(of: old) : entry
                if useCounts { entry.useCount = old.useCount }
                return entry
            }
        }
        for (useCounts, firstCopies) in [(true, false), (false, true)] {
            let candidate = restoring(useCounts: useCounts, firstCopies: firstCopies)
            if fits(candidate) { return candidate }
        }
        return restoring(useCounts: true, firstCopies: true)
    }

    /// Whether a trimmed history still holds what the edit must not lose:
    /// every clip the edited list keeps, every clip in `required`, and a
    /// saved file with room for them.
    static func keepsEdit(_ required: Set<UUID>, edited: [ClipboardHistoryEntry],
                          in entries: [ClipboardHistoryEntry],
                          byteLimit: Int = ClipboardHistoryEditing.maxEncodedHistoryBytes) -> Bool {
        guard ClipboardHistoryEditing.preservesKeptEntries(from: edited, in: entries),
              ClipboardHistoryEditing.keptEntriesFit(entries, byteLimit: byteLimit) else { return false }
        let present = Dictionary(entries.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return required.allSatisfy { id in
            guard let entry = present[id] else { return false }
            return entry.isKept || ClipboardHistoryEditing.recentEntryFits(id, in: entries, byteLimit: byteLimit)
        }
    }
}
