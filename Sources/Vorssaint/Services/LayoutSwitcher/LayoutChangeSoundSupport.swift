// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The rules behind the sound played on a keyboard layout change, apart from
/// the player so the harness can pin them down.
enum LayoutChangeSoundSupport {
    /// Handed out in enabled order to layouts with no sound picked, so two
    /// layouts are told apart by ear from the first switch. Ordered so the
    /// neighbours differ most: a low pop, a bright ring, a buzz, a high tick.
    static let defaultSoundRotation = ["Pop", "Glass", "Morse", "Tink", "Bottle", "Purr"]

    /// The sound is a Layout Switcher preference, so it goes with the feature
    /// when the feature is removed, and stays independent of the correction
    /// toggle: hearing the layout change is useful without any correcting.
    static func isEnabled(in defaults: UserDefaults) -> Bool {
        AppFeature.layoutSwitcher.isAvailable(in: defaults)
            && defaults.bool(forKey: DefaultsKey.layoutChangeSoundEnabled)
    }

    /// Layout id to sound name, as picked in Settings.
    static func chosenSounds(in defaults: UserDefaults) -> [String: String] {
        defaults.dictionary(forKey: DefaultsKey.layoutChangeSounds) as? [String: String] ?? [:]
    }

    /// The sound each layout plays. A pick this Mac can play stands; every
    /// other layout gets the next sound no layout already has, so a new
    /// layout, or a pick restored from a Mac with other sounds, never ends
    /// up sounding like its neighbour.
    static func assignedSounds(layoutIDs: [String],
                               chosen: [String: String],
                               available: [String] = TextSnippetSupport.alertSoundNames) -> [String: String] {
        var assigned: [String: String] = [:]
        for id in layoutIDs {
            if let name = chosen[id], available.contains(name) { assigned[id] = name }
        }
        var taken = Set(assigned.values)
        var spare = (defaultSoundRotation + available).filter { available.contains($0) && taken.insert($0).inserted }
        for id in layoutIDs where assigned[id] == nil {
            // More layouts than sounds: sharing one beats silence.
            assigned[id] = spare.isEmpty ? available.first : spare.removeFirst()
        }
        return assigned
    }
}
