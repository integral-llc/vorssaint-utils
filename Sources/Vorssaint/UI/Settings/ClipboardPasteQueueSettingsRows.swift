// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// The Paste Next shortcut. Not gated on its own toggle: it is registered only
/// while a queue runs, so an idle shortcut takes no key from other apps.
struct ClipboardPasteQueueSettingsRows: View {
    @ObservedObject private var l10n = L10n.shared
    let historyEnabled: Bool

    var body: some View {
        let text = FeatureStrings.clipboardPasteQueue(l10n.language)
        ShortcutPreferenceRow(role: .clipboardPasteNext,
                              isEnabled: historyEnabled,
                              label: text.settingsPasteNext,
                              additionalConflict: WindowLayoutService.shared.shortcutConflictTitle) {
            ClipboardHistoryService.shared.pasteQueue.syncHotkey()
        }
        Text(text.settingsPasteNextCaption)
            .font(.caption)
            .foregroundStyle(.secondary)
    }
}
