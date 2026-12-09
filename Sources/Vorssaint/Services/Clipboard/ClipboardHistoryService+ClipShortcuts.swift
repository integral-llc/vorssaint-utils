// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

extension ClipboardHistoryService {
    /// Sets or removes a pinned clip's global shortcut and saves it. False
    /// when the clip is not pinned or the history cannot keep the edit.
    @discardableResult
    func setClipShortcut(_ shortcut: GlobalShortcut?, for id: UUID) -> Bool {
        guard entries.first(where: { $0.id == id })?.isPinned == true else { return false }
        return applyLibraryEdit { list in
            list.map { entry in
                guard entry.id == id else { return entry }
                var edited = entry
                edited.clipShortcut = shortcut
                return edited
            }
        }
    }

    /// A clip's own key was pressed: the same pick the history makes for
    /// ⌘1 to ⌘9, aimed at the app in front, with the same formatting,
    /// Accessibility and remote desktop rules. The clip is read again here,
    /// so a key that outlived its clip pastes nothing.
    func pasteClipFromShortcut(_ id: UUID) {
        guard let entry = entries.first(where: { $0.id == id }), entry.isPinned else { return }
        rememberPasteTarget()
        copyQuickEntries([entry])
    }
}
