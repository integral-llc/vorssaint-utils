// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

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
}

/// What the title and tag menus do: ask for a name above the surface that
/// asked, then change the tag store and the history together. A refused
/// change beeps, the way a note that cannot be kept does.
enum ClipboardLibraryActions {
    private static var history: ClipboardHistoryService { .shared }
    private static var store: ClipboardTagStore { .shared }
    private static var text: ClipboardLibraryStrings { FeatureStrings.clipboardLibrary(L10n.shared.language) }
    private static var clipboardText: ClipboardFeatureStrings { FeatureStrings.clipboard(L10n.shared.language) }

    /// Run once the history has loaded; see `ClipboardTagStore.adoptUnknownTags`.
    static func adoptUnknownTags(in entries: [ClipboardHistoryEntry]) {
        store.adoptUnknownTags(in: entries) { String(format: text.recoveredTagFormat, $0) }
    }

    static func promptTitle(for entry: ClipboardHistoryEntry, in window: @escaping () -> NSWindow?) {
        // Let the context menu close before the dialog opens.
        DispatchQueue.main.async {
            guard let value = NSAlert.textAboveIsland(text.titlePrompt, initial: entry.title ?? "",
                                                      placeholder: text.titlePrompt,
                                                      action: clipboardText.save, cancel: clipboardText.cancel,
                                                      over: window())
            else { return }
            let title = ClipboardLibraryEditing.normalizedTitle(value)
            let kept = history.applyLibraryEdit { ClipboardLibraryEditing.settingTitle(title, on: entry.id, in: $0) }
            if !kept { NSSound.beep() }
        }
    }

    static func setTag(_ tagID: UUID, assigned: Bool, on entryID: UUID) {
        let kept = history.applyLibraryEdit {
            ClipboardLibraryEditing.settingTag(tagID, assigned: assigned, on: [entryID], in: $0)
        }
        if !kept { NSSound.beep() }
    }

    /// A new tag, put on the clip it was made from.
    static func createTag(assigningTo entryID: UUID, in window: @escaping () -> NSWindow?) {
        DispatchQueue.main.async {
            promptTagName(heading: text.newTagTitle, initial: "", action: text.create, in: window) { name in
                let tag = try store.create(named: name)
                setTag(tag.id, assigned: true, on: entryID)
            }
        }
    }

    static func renameTag(_ tag: ClipboardTag, in window: @escaping () -> NSWindow?) {
        DispatchQueue.main.async {
            promptTagName(heading: text.renameTagTitle, initial: tag.name, action: clipboardText.save, in: window) {
                try store.rename(tag.id, to: $0)
            }
        }
    }

    static func recolorTag(_ tag: ClipboardTag, to color: ClipboardTagColor) {
        perform { try store.recolor(tag.id, to: color) }
    }

    static func moveTag(_ tag: ClipboardTag, by offset: Int) {
        perform { try store.move(tag.id, by: offset) }
    }

    /// Clips lose the tag before the tag goes, so a refused history change
    /// leaves both as they were. The confirmation names how many clips the
    /// item limit and retention period then remove, since only the tag kept them.
    static func deleteTag(_ tag: ClipboardTag, in window: @escaping () -> NSWindow?) {
        DispatchQueue.main.async {
            let removed = ClipboardLibraryEditing.removedByDeleting(tag.id, from: history.entries,
                                                                    retained: history.retainedUnderCurrentLimits)
            let message = removed > 0
                ? text.deleteTagMessage + " " + String(format: text.deleteTagRemovesFormat, removed)
                : text.deleteTagMessage
            guard NSAlert.confirmAboveIsland(String(format: text.deleteTagTitleFormat, tag.name),
                                             message: message,
                                             action: clipboardText.delete, destructive: true,
                                             cancel: clipboardText.cancel, over: window())
            else { return }
            guard store.authority == .authoritative,
                  history.applyLibraryEdit(keepingChanged: false, { ClipboardLibraryEditing.removingTag(tag.id, from: $0) })
            else {
                NSSound.beep()
                return
            }
            perform { try store.delete(tag.id) }
        }
    }

    /// Asks again, naming the clash, until the name is free or the user cancels.
    private static func promptTagName(heading: String, initial: String, action: String,
                                      in window: () -> NSWindow?, accept: (String) throws -> Void) {
        var prompt = heading
        var value = initial
        while let entered = NSAlert.textAboveIsland(prompt, initial: value, placeholder: text.tagNamePlaceholder,
                                                    action: action, cancel: clipboardText.cancel, over: window()) {
            do {
                try accept(entered)
                return
            } catch ClipboardTagError.nameTaken(let name) {
                prompt = String(format: text.tagNameTakenFormat, name)
                value = entered
            } catch ClipboardTagError.emptyName {
                prompt = heading
                value = ""
            } catch {
                NSSound.beep()
                return
            }
        }
    }

    private static func perform(_ change: () throws -> Void) {
        do { try change() } catch { NSSound.beep() }
    }
}
