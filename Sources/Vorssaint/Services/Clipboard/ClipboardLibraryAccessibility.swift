// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint
import Foundation

/// The VoiceOver text of the clipboard library, composed in one place so the
/// views stay declarative and the wording can be tested without a window.
enum ClipboardLibraryAccessibility {
    /// "Images, 12 clips": a sidebar row as one element.
    static func sidebarRow(name: String, count: Int, language: AppLanguage) -> String {
        let text = FeatureStrings.clipboardAccessibility(language)
        return String(format: text.sidebarRowFormat, name, text.clips(count))
    }

    /// "Tags: Work, Invoices". Nil when there are no names to read.
    static func tags(names: [String], language: AppLanguage) -> String? {
        guard !names.isEmpty else { return nil }
        let text = FeatureStrings.clipboardAccessibility(language)
        return String(format: FeatureStrings.clipboardLibrary(language).tagsAccessibilityFormat,
                      names.joined(separator: text.separator))
    }

    static func sort(current: ClipboardLibrarySort, language: AppLanguage) -> String {
        let name = FeatureStrings.clipboardLibraryView(language).sortName(current)
        return String(format: FeatureStrings.clipboardAccessibility(language).sortFormat, name)
    }

    /// The density toggle's state. A value, not a hint, because hints can be
    /// turned off.
    static func densityValue(current: ClipboardLibraryDensity, language: AppLanguage) -> String {
        FeatureStrings.clipboardLibraryView(language).densityName(current)
    }

    static func densityHint(current: ClipboardLibraryDensity, language: AppLanguage) -> String {
        let other: ClipboardLibraryDensity = current == .rows ? .grid : .rows
        return String(format: FeatureStrings.clipboardAccessibility(language).densitySwitchFormat,
                      FeatureStrings.clipboardLibraryView(language).densityName(other))
    }

    /// "Paste queue, 2 of 5": what is announced after each paste.
    static func queueProgress(position: Int, total: Int, language: AppLanguage) -> String {
        let text = FeatureStrings.clipboardPasteQueue(language)
        return text.queueTitle + FeatureStrings.clipboardAccessibility(language).separator
            + text.counter(position: position, total: total)
    }

    static func queueEnded(language: AppLanguage) -> String {
        FeatureStrings.clipboardPasteQueue(language).queueEnded
    }

    /// A grid tile as one element: kind, title or preview, pinned, tags,
    /// shortcut. Empty parts are dropped and a detail that repeats the kind is
    /// read once.
    static func tile(kind: String, detail: String?, pinned: Bool, tagNames: [String],
                     shortcut: String? = nil, language: AppLanguage) -> String {
        let text = FeatureStrings.clipboardAccessibility(language)
        var parts = [kind]
        if let detail, !detail.isEmpty, detail != kind { parts.append(detail) }
        if pinned { parts.append(text.pinned) }
        if let tags = tags(names: tagNames, language: language) { parts.append(tags) }
        if let shortcut { parts.append(shortcut) }
        return parts.filter { !$0.isEmpty }.joined(separator: text.separator)
    }
}
