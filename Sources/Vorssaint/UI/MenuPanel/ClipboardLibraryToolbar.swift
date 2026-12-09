// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// The list window's sidebar button, placed before the search field.
struct ClipboardLibrarySidebarButton: View {
    @ObservedObject private var library = ClipboardQuickLibrary.shared
    @ObservedObject private var l10n = L10n.shared

    private var text: ClipboardLibraryViewStrings { FeatureStrings.clipboardLibraryView(l10n.language) }

    var body: some View {
        let label = library.showsSidebar ? text.hideSidebar : text.showSidebar
        Button {
            library.showsSidebar.toggle()
        } label: {
            Image(systemName: "sidebar.left")
                .foregroundStyle(library.showsSidebar ? Color.accentColor : Color.secondary)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .help(label)
        .accessibilityLabel(label)
    }
}

/// The sort menu and the rows or grid choice, placed after the search field.
struct ClipboardLibraryViewControls: View {
    @ObservedObject private var library = ClipboardQuickLibrary.shared
    @ObservedObject private var l10n = L10n.shared

    private var text: ClipboardLibraryViewStrings { FeatureStrings.clipboardLibraryView(l10n.language) }

    var body: some View {
        HStack(spacing: 6) {
            Menu {
                Picker(text.sortBy, selection: $library.sort) {
                    ForEach(ClipboardLibrarySort.allCases, id: \.self) { sort in
                        Text(text.sortName(sort)).tag(sort)
                    }
                }
                .pickerStyle(.inline)
            } label: {
                Image(systemName: "arrow.up.arrow.down")
                    .foregroundStyle(library.sort == .recent ? Color.secondary : Color.accentColor)
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .fixedSize()
            .help(text.sortBy)
            .accessibilityLabel(ClipboardLibraryAccessibility.sort(current: library.sort, language: l10n.language))

            Picker(text.density, selection: $library.density) {
                ForEach(ClipboardLibraryDensity.allCases, id: \.self) { density in
                    Image(systemName: density == .rows ? "list.bullet" : "square.grid.2x2")
                        .accessibilityLabel(text.densityName(density))
                        .help(text.densityName(density))
                        .tag(density)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .accessibilityValue(ClipboardLibraryAccessibility.densityValue(current: library.density,
                                                                           language: l10n.language))
            .accessibilityHint(ClipboardLibraryAccessibility.densityHint(current: library.density,
                                                                         language: l10n.language))
        }
        .controlSize(.small)
    }
}
