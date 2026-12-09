// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The ⌥ variants of paste: the clips as plain text, whatever formatting
/// they were copied with. Shift already copies without pasting and extends
/// a selection, so Option carries this one.
extension ClipboardHistoryService {
    func pasteQuickEntriesAsPlainText(_ entries: [ClipboardHistoryEntry]) {
        guard !entries.isEmpty else { return }
        copyQuickEntries(entries.map(\.withoutFormatting))
    }

    func pasteSelectedQuickEntriesAsPlainText() {
        pasteQuickEntriesAsPlainText(quickEntriesForPrimaryAction())
    }

    func pasteQuickEntryAsPlainText(at index: Int) {
        let matches = filteredQuickEntries
        guard matches.indices.contains(index) else { return }
        pasteQuickEntriesAsPlainText([matches[index]])
    }
}
