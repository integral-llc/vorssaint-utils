// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// The list window's sidebar: every type, tag and source app with how many
/// clips it holds. Picking a row narrows the list; the search narrows it
/// further.
struct ClipboardLibrarySidebar: View {
    @ObservedObject private var history = ClipboardHistoryService.shared
    @ObservedObject private var library = ClipboardQuickLibrary.shared
    @ObservedObject private var store = ClipboardTagStore.shared
    @ObservedObject private var l10n = L10n.shared

    private var text: ClipboardLibraryViewStrings { FeatureStrings.clipboardLibraryView(l10n.language) }
    private var tagText: ClipboardLibraryStrings { FeatureStrings.clipboardLibrary(l10n.language) }

    var body: some View {
        let counts = library.counts(for: history.entries)
        ScrollView {
            VStack(alignment: .leading, spacing: 1) {
                header(text.types)
                row(.all, title: text.allClips, count: counts.total) { symbol("doc.on.clipboard") }
                ForEach(ClipboardLibraryCategory.allCases, id: \.self) { category in
                    row(.category(category), title: text.categoryName(category),
                        count: counts.categories[category] ?? 0) { symbol(Self.symbolName(category)) }
                }
                if counts.shortcuts > 0 {
                    row(.shortcuts, title: FeatureStrings.clipboardClipShortcuts(l10n.language).sidebarRow,
                        count: counts.shortcuts) { symbol("keyboard") }
                }
                header(tagText.tags) { newTagButton }
                ForEach(store.tags) { tag in
                    row(.tag(tag.id), title: tag.name, count: counts.tags[tag.id] ?? 0) {
                        Circle().fill(tag.color.swiftUIColor).frame(width: 8, height: 8)
                    }
                    .contextMenu { ClipboardTagEditorItems(tag: tag) { history.historyWindow } }
                }
                if !counts.apps.isEmpty {
                    header(text.apps)
                    ForEach(counts.apps, id: \.bundleID) { app in
                        row(.app(app.bundleID), title: ClipboardSidebarApps.name(app.bundleID), count: app.count) {
                            Image(nsImage: ClipboardSidebarApps.icon(app.bundleID))
                                .resizable()
                                .frame(width: 16, height: 16)
                        }
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
        }
        .frame(width: ClipboardHistoryWindowSizing.sidebarExtraWidth)
        // A tag deleted from a clip's menu, or an app's last clip removed,
        // while the sidebar was not on screen.
        .onAppear {
            library.dropVanishedFilter(tags: store.list.ids, counts: counts)
        }
        .onChange(of: counts) { _, latest in
            library.dropVanishedFilter(tags: store.list.ids, counts: latest)
        }
        .onChange(of: store.list) { _, latest in
            library.dropVanishedFilter(tags: latest.ids, counts: counts)
        }
    }

    private func header(_ title: String) -> some View {
        header(title) { EmptyView() }
    }

    private func header<Accessory: View>(_ title: String, @ViewBuilder accessory: () -> Accessory) -> some View {
        HStack(spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .tracking(0.6)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            accessory()
        }
        .padding(.horizontal, 6)
        .padding(.top, 10)
        .padding(.bottom, 3)
    }

    private var newTagButton: some View {
        Button {
            ClipboardLibraryActions.createTag(assigningTo: nil) { history.historyWindow }
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 10, weight: .semibold))
                .frame(width: 16, height: 16)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .disabled(store.authority != .authoritative)
        .help(tagText.newTag)
        .accessibilityLabel(tagText.newTag)
    }

    private func row<Icon: View>(_ filter: ClipboardLibraryFilter, title: String, count: Int,
                                 @ViewBuilder icon: () -> Icon) -> some View {
        let isSelected = library.filter == filter
        return Button {
            library.filter = filter
        } label: {
            HStack(spacing: 7) {
                icon().frame(width: 16, alignment: .center)
                Text(title)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 4)
                Text("\(count)")
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .font(.system(size: 12))
            .padding(.horizontal, 6)
            .frame(height: 24)
            .contentShape(Rectangle())
            .background(RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(isSelected ? Color.accentColor.opacity(0.18) : .clear))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(ClipboardLibraryAccessibility.sidebarRow(name: title, count: count,
                                                                     language: l10n.language))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
    }

    private static func symbolName(_ category: ClipboardLibraryCategory) -> String {
        switch category {
        case .text: return "text.alignleft"
        case .richText: return "textformat"
        case .link: return "link"
        case .color: return "paintpalette"
        case .image: return "photo"
        case .file: return "doc"
        }
    }
}

/// Each app's name and icon, looked up once: both read the app bundle from
/// disk, and the sidebar redraws as the selection moves.
private enum ClipboardSidebarApps {
    private static var names: [String: String] = [:]
    private static var icons: [String: NSImage] = [:]

    static func name(_ bundleID: String) -> String {
        if let cached = names[bundleID] { return cached }
        let name = InstalledApps.name(for: bundleID)
        names[bundleID] = name
        return name
    }

    static func icon(_ bundleID: String) -> NSImage {
        if let cached = icons[bundleID] { return cached }
        let icon = InstalledApps.icon(for: bundleID)
        icons[bundleID] = icon
        return icon
    }
}
