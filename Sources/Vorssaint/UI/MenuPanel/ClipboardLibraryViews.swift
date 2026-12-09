// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

extension ClipboardTagColor {
    var swiftUIColor: Color {
        Color(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1)
    }

    /// A colored dot for menu items. Menus draw SF Symbols as templates, in
    /// the text color, so the dot is a non-template bitmap instead.
    var menuSwatch: NSImage {
        if let cached = Self.swatches[self] { return cached }
        let (red, green, blue) = rgb
        let image = NSImage(size: NSSize(width: 10, height: 10), flipped: false) { rect in
            NSColor(srgbRed: red, green: green, blue: blue, alpha: 1).setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 0.5, dy: 0.5)).fill()
            return true
        }
        image.isTemplate = false
        Self.swatches[self] = image
        return image
    }

    private static var swatches: [ClipboardTagColor: NSImage] = [:]
}

/// The line above a clip's content: its title, then its note. Nil when the
/// clip has neither, so the content keeps the whole row.
enum ClipboardEntryHeadline {
    static func hasLine(_ entry: ClipboardHistoryEntry) -> Bool {
        entry.title != nil || entry.note != nil
    }

    /// `render` styles each part the way the surface styles its text, search
    /// matches included.
    static func line(for entry: ClipboardHistoryEntry, render: (String) -> Text) -> Text? {
        switch (entry.title, entry.note) {
        case let (title?, note?):
            return render(title) + Text("  ·  ") + render(note).fontWeight(.regular)
        case let (title?, nil):
            return render(title)
        case let (nil, note?):
            return render(note)
        case (nil, nil):
            return nil
        }
    }
}

/// A clip's tags as colored dots: small enough for any row's trailing edge,
/// named in full for the pointer and VoiceOver.
struct ClipboardTagDots: View {
    let tagIDs: [UUID]
    var size: CGFloat = 6
    @ObservedObject private var store = ClipboardTagStore.shared
    @ObservedObject private var l10n = L10n.shared

    private static let visibleLimit = 4

    var body: some View {
        let tags = tagIDs.compactMap(store.list.tag)
        if !tags.isEmpty {
            let names = tags.map(\.name).joined(separator: ", ")
            HStack(spacing: 3) {
                ForEach(tags.prefix(Self.visibleLimit)) { tag in
                    Circle()
                        .fill(tag.color.swiftUIColor)
                        .frame(width: size, height: size)
                }
                if tags.count > Self.visibleLimit {
                    Text("+\(tags.count - Self.visibleLimit)")
                        .font(.system(size: size + 3, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .help(names)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(ClipboardLibraryAccessibility.tags(names: tags.map(\.name),
                                                                   language: l10n.language) ?? names)
        }
    }
}

/// The title and tag items of a clip's menu, the same on every surface that
/// has one. `window` is the surface the name prompts open above.
struct ClipboardLibraryMenuItems: View {
    let entry: ClipboardHistoryEntry
    let window: () -> NSWindow?
    @ObservedObject private var store = ClipboardTagStore.shared
    @ObservedObject private var l10n = L10n.shared

    private var text: ClipboardLibraryStrings { FeatureStrings.clipboardLibrary(l10n.language) }

    var body: some View {
        Button(entry.title == nil ? text.addTitle : text.editTitle) {
            ClipboardLibraryActions.promptTitle(for: entry, in: window)
        }
        Menu(text.tags) {
            ForEach(store.tags) { tag in
                Toggle(isOn: Binding(get: { entry.tagIDs.contains(tag.id) },
                                     set: { ClipboardLibraryActions.setTag(tag.id, assigned: $0, on: entry.id) })) {
                    Label { Text(tag.name) } icon: { Image(nsImage: tag.color.menuSwatch) }
                }
            }
            if !store.tags.isEmpty { Divider() }
            Button(text.newTag) { ClipboardLibraryActions.createTag(assigningTo: entry.id, in: window) }
            if !store.tags.isEmpty {
                Menu(text.editTags) {
                    ForEach(store.tags) { tag in
                        Menu {
                            ClipboardTagEditorItems(tag: tag, window: window)
                        } label: {
                            Label { Text(tag.name) } icon: { Image(nsImage: tag.color.menuSwatch) }
                        }
                        .disabled(store.authority != .authoritative)
                    }
                }
            }
        }
        .disabled(store.authority != .authoritative && store.tags.isEmpty)
    }
}

/// Rename, recolor, reorder and delete one tag: a submenu of a clip's menu,
/// and a tag row's menu in the history window's sidebar.
struct ClipboardTagEditorItems: View {
    let tag: ClipboardTag
    let window: () -> NSWindow?
    @ObservedObject private var store = ClipboardTagStore.shared
    @ObservedObject private var l10n = L10n.shared

    private var text: ClipboardLibraryStrings { FeatureStrings.clipboardLibrary(l10n.language) }
    private var clipboardText: ClipboardFeatureStrings { FeatureStrings.clipboard(l10n.language) }

    var body: some View {
        Group {
            Button(text.rename) { ClipboardLibraryActions.renameTag(tag, in: window) }
            Menu(text.color) {
                ForEach(ClipboardTagColor.allCases, id: \.self) { color in
                    Toggle(isOn: Binding(get: { tag.color == color },
                                         set: { if $0 { ClipboardLibraryActions.recolorTag(tag, to: color) } })) {
                        Label { Text(text.colorName(color)) } icon: { Image(nsImage: color.menuSwatch) }
                    }
                }
            }
            Button(clipboardText.moveUp) { ClipboardLibraryActions.moveTag(tag, by: -1) }
                .disabled(store.tags.first?.id == tag.id)
            Button(clipboardText.moveDown) { ClipboardLibraryActions.moveTag(tag, by: 1) }
                .disabled(store.tags.last?.id == tag.id)
            Divider()
            Button(text.deleteTag, role: .destructive) { ClipboardLibraryActions.deleteTag(tag, in: window) }
        }
        .disabled(store.authority != .authoritative)
    }
}
