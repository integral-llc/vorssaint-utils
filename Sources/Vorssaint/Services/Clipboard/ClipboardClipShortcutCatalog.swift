// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The live shortcut catalog for clip shortcuts. It reads the app's services
/// and preferences, so it stays out of the pure rules file and the tests.
extension ClipboardClipShortcuts.Catalog {
    /// Every Vorssaint shortcut counts, including the ones switched off:
    /// switching one on later must not find its key already taken. Main thread.
    static let live = ClipboardClipShortcuts.Catalog(
        vorssaintConflict: { GlobalShortcutRole.conflict(for: $0, excluding: nil, includeInactive: true) },
        vorssaintTitleConflict: { liveTitleConflict(for: $0) },
        conflictsWithSystem: { $0.conflictsWithSystemShortcut }
    )

    private static func liveTitleConflict(for shortcut: GlobalShortcut) -> String? {
        windowLayoutTitle(for: shortcut) ?? commandBarTitle(for: shortcut)
    }

    /// Unlike the Settings fields, a switched-off window layout still holds
    /// its keys here, for the reason above.
    private static func windowLayoutTitle(for shortcut: GlobalShortcut) -> String? {
        guard AppFeature.windowLayout.isAvailable else { return nil }
        let defaults = UserDefaults.standard
        let directional = defaults.string(forKey: DefaultsKey.windowDirectionalShortcut)
            .flatMap(GlobalShortcut.init(storageValue:))
        let language = L10n.shared.language
        switch WindowLayoutShortcutConflict.find(shortcut, directional: directional,
                                                 actionShortcut: { $0.savedShortcut }) {
        case .directional:
            return WindowDirectionalStrings.localized(language).title
        case .action(let action):
            return action.title(FeatureStrings.windowLayout(language))
        case nil:
            return nil
        }
    }

    private static func commandBarTitle(for shortcut: GlobalShortcut) -> String? {
        guard AppFeature.commandBar.isAvailable,
              let row = CommandBarRowShortcuts.key(for: shortcut, in: CommandBarService.shared.rowShortcuts)
        else { return nil }
        return CommandBarService.shared.entryTitle(forStableKey: row)
            ?? FeatureStrings.commandBar(L10n.shared.language).namedTitle
    }
}
