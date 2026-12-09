// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// One clip as a square tile in the list window's grid: the content large
/// enough to recognize a picture, with its title or kind, tags and ⌘ number
/// along the bottom. Clicks, hover and the menu come from the entry view
/// that wraps it, the same as a row's.
struct ClipboardLibraryGridTile: View {
    let entry: ClipboardHistoryEntry
    let tokens: [String]
    let shortcutIndex: Int?
    let isSelected: Bool
    let isBatchSelected: Bool
    let isHovered: Bool
    let text: ClipboardFeatureStrings
    // The entry view around the tile does not compare tags, so a rename only
    // reaches the spoken label if the tile watches the store itself.
    @ObservedObject private var store = ClipboardTagStore.shared

    private static let cornerRadius: CGFloat = 8
    private static let footerHeight: CGFloat = 22

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        VStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            footer
        }
        .aspectRatio(1, contentMode: .fit)
        .background(shape.fill(Color.primary.opacity(isHovered ? 0.08 : 0.045)))
        .clipShape(shape)
        .overlay(shape.strokeBorder(borderColor, lineWidth: isSelected || isBatchSelected ? 2 : 0))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        // Batch membership is only a border here; a row has its own toggle
        // button, a tile has nothing else that says it.
        .accessibilityAddTraits(isBatchSelected ? .isSelected : [])
    }

    private var accessibilityText: String {
        let names = entry.tagIDs.compactMap(store.list.tag).map(\.name)
        let detail = entry.title ?? (entry.kind == .image || entry.kind == .files ? nil : entry.cardPreview)
        return ClipboardLibraryAccessibility.tile(kind: kindLabel, detail: detail, pinned: entry.isPinned,
                                                  tagNames: names, shortcut: shortcutLabel,
                                                  language: L10n.shared.language)
    }

    private var shortcutLabel: String? {
        shortcutIndex.map { "⌘\($0 + 1)" }
    }

    private var borderColor: Color {
        isBatchSelected ? Color.accentColor.opacity(0.7) : isSelected ? Color.accentColor.opacity(0.5) : .clear
    }

    @ViewBuilder
    private var content: some View {
        if let color = entry.color {
            Color(.sRGB, red: color.red, green: color.green, blue: color.blue, opacity: color.alpha)
        } else if let source = thumbnailSource {
            // A square tile filled edge to edge: the picture's own shape
            // does not change the placeholder's.
            ClipboardThumbnailImage(source: source, contentMode: .fill, failureText: entry.fileNames.first)
        } else if entry.kind == .files {
            VStack(spacing: 6) {
                Image(systemName: entry.filePaths.count > 1 ? "doc.on.doc" : "doc")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(.secondary)
                SearchHighlightText.text(entry.fileNames.first ?? entry.preview,
                                         tokens: entry.filePaths.count == 1 ? tokens : [], fontSize: 11)
                    .font(.system(size: 11))
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .multilineTextAlignment(.center)
            }
            .padding(8)
        } else {
            SearchHighlightText.text(entry.cardPreview, tokens: tokens, fontSize: 11)
                .font(.system(size: 11))
                .lineLimit(6)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(8)
        }
    }

    private var thumbnailSource: ClipboardImageStore.ThumbnailSource? {
        switch ClipboardLibraryGrid.picture(for: entry) {
        case .stored(let name): return .stored(name: name)
        case .file(let path): return .file(path: path)
        case nil: return nil
        }
    }

    private var footer: some View {
        HStack(spacing: 4) {
            if entry.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 8.5))
                    .foregroundStyle(.secondary)
            }
            Text(entry.title ?? kindLabel)
                .font(.system(size: 10.5, weight: entry.title == nil ? .regular : .semibold))
                .foregroundStyle(entry.title == nil ? .secondary : .primary)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 2)
            ClipboardTagDots(tagIDs: entry.tagIDs, size: 5)
            if let shortcutLabel {
                Text(shortcutLabel)
                    .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 7)
        .frame(height: Self.footerHeight)
        .background(.regularMaterial)
    }

    private var kindLabel: String {
        switch entry.kind {
        case .image:
            if entry.origin == .dropped { return FeatureStrings.clipboardDrag(L10n.shared.language).dropped }
            return entry.origin == .screenshot
                ? FeatureStrings.clipboardCapture(L10n.shared.language).screenshot : text.imageEntryLabel
        case .files: return entry.filePaths.count == 1 ? (entry.fileNames.first ?? entry.preview) : entry.preview
        case .text:
            if entry.color != nil { return entry.preview }
            let formatted = entry.richTextFile == nil ? ""
                : FeatureStrings.clipboardLibraryView(L10n.shared.language).richText
            return entry.linkURL?.host ?? entry.note ?? formatted
        }
    }
}
