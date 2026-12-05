// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The rules behind the sound played on a keyboard layout change, apart from
/// the player so the harness can pin them down.
enum LayoutChangeSoundSupport {
    static let defaultSoundName = "Pop"

    /// The sound is a Layout Switcher preference, so it goes with the feature
    /// when the feature is removed, and stays independent of the correction
    /// toggle: hearing the layout change is useful without any correcting.
    static func isEnabled(in defaults: UserDefaults) -> Bool {
        AppFeature.layoutSwitcher.isAvailable(in: defaults)
            && defaults.bool(forKey: DefaultsKey.layoutChangeSoundEnabled)
    }

    /// Same resolution as the snippet sound, so a name this Mac does not ship
    /// falls back instead of leaving the toggle on and the switch silent.
    static func resolvedSoundName(stored: String?,
                                  available: [String] = TextSnippetSupport.alertSoundNames) -> String? {
        TextSnippetSupport.resolvedSoundName(stored: stored, available: available, fallback: defaultSoundName)
    }
}
