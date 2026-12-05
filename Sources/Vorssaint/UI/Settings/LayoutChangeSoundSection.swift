// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// The layout change sound on the Layout Switcher page: on or off, and one
/// sound per enabled layout so each switch says where it landed.
struct LayoutChangeSoundSection: View {
    @ObservedObject private var l10n = L10n.shared
    @AppStorage(DefaultsKey.layoutChangeSoundEnabled) private var enabled = true
    /// Read when the page opens; a layout enabled while it is open shows up
    /// the next time, and plays its default sound until then.
    @State private var layouts = LayoutChangeSound.enabledLayouts()
    @State private var chosen = LayoutChangeSoundSupport.chosenSounds(in: .standard)

    private var text: LayoutChangeSoundStrings { FeatureStrings.layoutChangeSound(l10n.language) }

    private var assigned: [String: String] {
        LayoutChangeSoundSupport.assignedSounds(layoutIDs: layouts.map(\.id), chosen: chosen)
    }

    var body: some View {
        // Not tied to the correction toggle: the sound marks every layout
        // change, including ones nothing here corrected.
        Section {
            Toggle(text.toggle, isOn: $enabled)
                .onChange(of: enabled) { _, _ in
                    LayoutChangeSound.shared.syncWithPreferences()
                }
            Text(text.caption)
                .font(.caption)
                .foregroundStyle(.secondary)
            if enabled {
                ForEach(layouts) { layout in
                    Picker(layout.name, selection: selection(for: layout.id)) {
                        ForEach(AlertSoundStrings.sortedNames(TextSnippetSupport.alertSoundNames,
                                                              language: l10n.language), id: \.self) { name in
                            Text(AlertSoundStrings.displayName(for: name, language: l10n.language)).tag(name)
                        }
                    }
                }
            }
        }
    }

    private func selection(for layoutID: String) -> Binding<String> {
        Binding(
            get: { assigned[layoutID] ?? "" },
            set: { name in
                // Every layout shown keeps the sound it shows now. Otherwise
                // picking one layout's sound could move another layout off a
                // default it was already known by. Picks for layouts not
                // enabled right now are kept for when they come back.
                var next = chosen.merging(assigned) { $1 }
                next[layoutID] = name
                chosen = next
                UserDefaults.standard.set(next, forKey: DefaultsKey.layoutChangeSounds)
                LayoutChangeSound.shared.preview(name)
            }
        )
    }
}
