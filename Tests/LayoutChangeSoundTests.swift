// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The sound on a keyboard layout change: when it is on, which sound plays,
/// and that its preferences travel like the rest.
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

        let available = ["Glass", "Pop", "Tink"]
        suite.expect(LayoutChangeSoundSupport.resolvedSoundName(stored: "Glass", available: available) == "Glass",
                     "a sound this Mac ships plays as chosen")
        suite.expect(LayoutChangeSoundSupport.resolvedSoundName(stored: "Missing", available: available)
                        == LayoutChangeSoundSupport.defaultSoundName,
                     "a sound this Mac lacks falls back to the default")
        suite.expect(LayoutChangeSoundSupport.resolvedSoundName(stored: nil, available: ["Tink"]) == "Tink",
                     "without the default either, the first sound plays rather than none")

        suite.expect(Defaults.registeredDefaults[DefaultsKey.layoutChangeSoundEnabled] as? Bool == true,
                     "the layout change sound is on until turned off")
        suite.expect(Defaults.registeredDefaults[DefaultsKey.layoutChangeSoundName] as? String
                        == LayoutChangeSoundSupport.defaultSoundName,
                     "the layout change sound starts on its own default")
        suite.expect(TextSnippetSupport.fallbackAlertSoundNames.contains(LayoutChangeSoundSupport.defaultSoundName),
                     "the default is a sound macOS ships")
        suite.expect(SettingsBackupSupport.exportKeys().isSuperset(of: [DefaultsKey.layoutChangeSoundEnabled,
                                                                        DefaultsKey.layoutChangeSoundName]),
                     "layout change sound preferences travel in backup")

        for language in AppLanguage.allCases {
            let text = FeatureStrings.layoutChangeSound(language)
            suite.expect([text.toggle, text.caption, text.pickerLabel, text.unavailable].allSatisfy { !$0.isEmpty },
                         "layout change sound strings are filled in for \(language)")
        }
    }
}
