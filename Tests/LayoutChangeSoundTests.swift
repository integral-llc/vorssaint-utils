// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The sound on a keyboard layout change: when it is on, which sound each
/// layout plays, and that its preferences travel like the rest.
enum LayoutChangeSoundTests {
    static func run(_ suite: TestSuite) {
        let domain = "com.vorssaint.tests.layout-change-sound"
        let defaults = UserDefaults(suiteName: domain)!
        defaults.removePersistentDomain(forName: domain)
        defer { defaults.removePersistentDomain(forName: domain) }

        defaults.set(true, forKey: AppFeature.layoutSwitcher.availabilityKey)
        defaults.set(true, forKey: DefaultsKey.layoutChangeSoundEnabled)
        defaults.set(false, forKey: DefaultsKey.layoutSwitcherEnabled)
        suite.expect(LayoutChangeSoundSupport.isEnabled(in: defaults),
                     "the sound marks layout changes with word correction off")
        defaults.set(false, forKey: DefaultsKey.layoutChangeSoundEnabled)
        suite.expect(!LayoutChangeSoundSupport.isEnabled(in: defaults), "the sound follows its own toggle")
        defaults.set(true, forKey: DefaultsKey.layoutChangeSoundEnabled)
        defaults.set(false, forKey: AppFeature.layoutSwitcher.availabilityKey)
        suite.expect(!LayoutChangeSoundSupport.isEnabled(in: defaults),
                     "removing the Layout Switcher from the hub silences it, since its page is gone")

        let available = ["Basso", "Glass", "Morse", "Pop", "Tink"]
        let english = "com.apple.keylayout.US", russian = "com.apple.keylayout.Russian"
        let fresh = LayoutChangeSoundSupport.assignedSounds(layoutIDs: [english, russian], chosen: [:],
                                                            available: available)
        suite.expect(fresh[english] == "Pop" && fresh[russian] == "Glass",
                     "with nothing picked, layouts take distinct sounds in enabled order")
        let picked = LayoutChangeSoundSupport.assignedSounds(layoutIDs: [english, russian],
                                                             chosen: [russian: "Pop"], available: available)
        suite.expect(picked[russian] == "Pop" && picked[english] == "Glass",
                     "a layout with no pick avoids the sound another layout picked")
        let missing = LayoutChangeSoundSupport.assignedSounds(layoutIDs: [english, russian],
                                                              chosen: [english: "Missing", russian: "Basso"],
                                                              available: available)
        suite.expect(missing[russian] == "Basso" && missing[english] == "Pop",
                     "a pick this Mac cannot play falls back to a free default rather than silence")
        let crowded = LayoutChangeSoundSupport.assignedSounds(layoutIDs: ["a", "b", "c"], chosen: [:],
                                                              available: ["Tink", "Pop"])
        suite.expect(crowded["a"] == "Pop" && crowded["b"] == "Tink" && crowded["c"] == "Tink",
                     "more layouts than sounds still play something, after the distinct ones run out")
        suite.expect(Set(LayoutChangeSoundSupport.defaultSoundRotation).count
                        == LayoutChangeSoundSupport.defaultSoundRotation.count
                     && Set(LayoutChangeSoundSupport.defaultSoundRotation)
                        .isSubset(of: TextSnippetSupport.fallbackAlertSoundNames),
                     "the default sounds are distinct and ones macOS ships")

        defaults.set([russian: "Glass"], forKey: DefaultsKey.layoutChangeSounds)
        suite.expect(LayoutChangeSoundSupport.chosenSounds(in: defaults) == [russian: "Glass"],
                     "per-layout picks read back as stored")
        defaults.set("garbage", forKey: DefaultsKey.layoutChangeSounds)
        suite.expect(LayoutChangeSoundSupport.chosenSounds(in: defaults).isEmpty,
                     "a malformed value reads as no picks")

        suite.expect(Defaults.registeredDefaults[DefaultsKey.layoutChangeSoundEnabled] as? Bool == true,
                     "the layout change sound is on until turned off")
        suite.expect((Defaults.registeredDefaults[DefaultsKey.layoutChangeSounds] as? [String: String])?.isEmpty == true,
                     "no layout has a sound picked until one is")
        suite.expect(SettingsBackupSupport.exportKeys().isSuperset(of: [DefaultsKey.layoutChangeSoundEnabled,
                                                                        DefaultsKey.layoutChangeSounds]),
                     "layout change sound preferences travel in backup")

        for language in AppLanguage.allCases {
            let text = FeatureStrings.layoutChangeSound(language)
            suite.expect([text.toggle, text.caption].allSatisfy { !$0.isEmpty },
                         "layout change sound strings are filled in for \(language)")
        }
    }
}
