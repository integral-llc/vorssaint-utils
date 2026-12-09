// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

/// The formatting a copy came with: its RTF and HTML, as the copying app put
/// them on the pasteboard. The clip's text stays the plain text it always
/// was, so search and every plain paste are unchanged.
struct ClipboardRichTextPayload: Codable, Equatable {
    var rtf: Data?
    var html: Data?

    var byteCount: Int { (rtf?.count ?? 0) + (html?.count ?? 0) }
}

/// Formatted copies: read at capture, kept in a sidecar file per clip next
/// to the image store, and written back when the clip is pasted. A sidecar
/// lives outside the history file, so formatting never counts against the
/// room pinned and tagged clips need there.
enum ClipboardRichText {
    /// Past this a clip keeps only its plain text, as copies did before.
    static let maxBytes = 8 * 1024 * 1024

    static var directory: URL? {
        PrivateFileStore.containerURL?.appendingPathComponent("ClipboardRichText", isDirectory: true)
    }

    /// What a copy's formatting is worth keeping: nothing when it carries
    /// none, or more than the cap.
    static func payload(rtf: Data?, html: Data?) -> ClipboardRichTextPayload? {
        let payload = ClipboardRichTextPayload(rtf: rtf.flatMap { $0.isEmpty ? nil : $0 },
                                               html: html.flatMap { $0.isEmpty ? nil : $0 })
        guard payload.rtf != nil || payload.html != nil, payload.byteCount <= maxBytes else { return nil }
        return payload
    }

    /// Runs on the pasteboard lane, after the concealed and transient checks,
    /// since a read can block behind the pasteboard server.
    static func payload(from pasteboard: NSPasteboard,
                        types: [NSPasteboard.PasteboardType]) -> ClipboardRichTextPayload? {
        let hasRTF = types.contains(.rtf), hasHTML = types.contains(.html)
        guard hasRTF || hasHTML else { return nil }
        return payload(rtf: hasRTF ? pasteboard.data(forType: .rtf) : nil,
                       html: hasHTML ? pasteboard.data(forType: .html) : nil)
    }

    /// What pasting a text clip writes: its formatting with its plain text,
    /// so apps that take only text still paste, or just the text when it has
    /// no formatting or the sidecar no longer reads.
    static func write(text: String, payload: ClipboardRichTextPayload?) -> ClipboardHistoryWrite {
        guard let payload else { return .text(text) }
        return .formatted(plain: text, rtf: payload.rtf, html: payload.html)
    }

    /// The clip a text copy records, the saved one copied again or a new
    /// one, carrying this copy's formatting: the latest copy decides how the
    /// clip pastes. A pinned or tagged clip keeps its old formatting when a
    /// new sidecar name would leave kept clips no room in the history file.
    static func recopied(_ existing: ClipboardHistoryEntry?, text: String, rich: ClipboardRichTextPayload?,
                         among others: [ClipboardHistoryEntry], byteLimit: Int,
                         store: (ClipboardRichTextPayload) -> String? = { store($0) }) -> ClipboardHistoryEntry {
        var entry = existing?.recopied() ?? ClipboardHistoryEntry(text: text)
        entry.richTextFile = rich.flatMap(store)
        if let existing, entry.isKept,
           !ClipboardHistoryEditing.keptEntriesFit(others + [entry], byteLimit: byteLimit) {
            entry.richTextFile = existing.richTextFile
        }
        return entry
    }

    static func store(_ payload: ClipboardRichTextPayload, in directory: URL? = directory) -> String? {
        guard let directory, payload.byteCount <= maxBytes,
              let data = try? encoder.encode(payload) else { return nil }
        PrivateFileStore.createDirectory(at: directory)
        let name = UUID().uuidString + ".plist"
        guard PrivateFileStore.write(data, to: directory.appendingPathComponent(name)) else { return nil }
        return name
    }

    /// Nil for a name that is not a plain file name: the name comes from the
    /// history file, which is read from disk and trusted no further.
    static func payload(named name: String, in directory: URL? = directory) -> ClipboardRichTextPayload? {
        guard let directory, isFileName(name),
              let data = try? Data(contentsOf: directory.appendingPathComponent(name)),
              let payload = try? PropertyListDecoder().decode(ClipboardRichTextPayload.self, from: data)
        else { return nil }
        return Self.payload(rtf: payload.rtf, html: payload.html)
    }

    static func cleanup(keeping names: Set<String>, in directory: URL? = directory) {
        guard let directory,
              let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        else { return }
        for file in files where !names.contains(file.lastPathComponent) {
            try? FileManager.default.removeItem(at: file)
        }
    }

    /// The formatted text for the preview, from RTF only. HTML would go
    /// through WebKit's importer, which blocks the main thread and fetches
    /// the images and style sheets the page names, so a copied email's
    /// tracking pixel would fire on preview. HTML-only clips preview as
    /// their plain text and still paste with their formatting.
    static func attributedString(_ payload: ClipboardRichTextPayload) -> NSAttributedString? {
        payload.rtf.flatMap { NSAttributedString(rtf: $0, documentAttributes: nil) }
    }

    private static let encoder: PropertyListEncoder = {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        return encoder
    }()

    private static func isFileName(_ name: String) -> Bool {
        !name.isEmpty && !name.hasPrefix(".") && (name as NSString).lastPathComponent == name
    }
}
