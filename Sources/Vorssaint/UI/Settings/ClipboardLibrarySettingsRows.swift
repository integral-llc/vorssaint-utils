// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// The list window's sidebar, density and sort, also set from its own
/// toolbar. Both write the same preferences, so each shows the other's choice.
struct ClipboardLibrarySettingsRows: View {
    @ObservedObject private var library = ClipboardQuickLibrary.shared
    @ObservedObject private var l10n = L10n.shared

    private var text: ClipboardLibraryViewStrings { FeatureStrings.clipboardLibraryView(l10n.language) }

    var body: some View {
        Toggle(text.settingsSidebar, isOn: $library.showsSidebar)
        Picker(text.settingsDensity, selection: $library.density) {
            ForEach(ClipboardLibraryDensity.allCases, id: \.self) { density in
                Text(text.densityName(density)).tag(density)
            }
        }
        .pickerStyle(.segmented)
        Picker(text.settingsSort, selection: $library.sort) {
            ForEach(ClipboardLibrarySort.allCases, id: \.self) { sort in
                Text(text.sortName(sort)).tag(sort)
            }
        }
    }
}
