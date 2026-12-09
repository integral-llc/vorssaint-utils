// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// What Vision found in a picture clip, stored with the clip so search finds
/// a screenshot by what it shows. Present means the picture was read; empty
/// text means it holds none.
struct ClipboardImageText: Codable, Equatable {
    /// Recognized lines, top to bottom, one per line.
    var text: String
    /// The payload of the barcodes or QR codes in the picture, if any.
    var code: String?
    /// The code's web address, when it holds exactly one.
    var link: String?
    /// The text was cut to fit the history file, or not stored at all, so
    /// Copy Text reads the picture again rather than copy part of it.
    var isPartial: Bool?

    /// Past this the text is kept for search only: a page of dense text runs
    /// to a few thousand characters, and the history file is shared with
    /// every clip.
    static let maxStoredCharacters = 20_000

    init(text: String, code: String? = nil, link: String? = nil) {
        let isLong = text.count > Self.maxStoredCharacters
        self.text = isLong ? String(text.prefix(Self.maxStoredCharacters)) : text
        self.code = code.flatMap { $0.isEmpty ? nil : $0 }
        self.link = link.flatMap { QuickToolsSupport.openableURL(from: $0)?.absoluteString }
        isPartial = isLong ? true : nil
    }

    /// Read, with nothing kept: a pinned or tagged clip the result would push
    /// out of the history file. Marked so the picture is not read again.
    static let unstored: ClipboardImageText = {
        var record = ClipboardImageText(text: "")
        record.isPartial = true
        return record
    }()

    /// With the sensitive filter on, a read that looks like a credential is
    /// not stored: it would be searchable plain text in the history file.
    func filtered(skippingSensitive: Bool) -> ClipboardImageText {
        guard skippingSensitive, ClipboardHistorySensitiveText.looksSensitive(searchText) else { return self }
        return .unstored
    }

    var searchText: String {
        [text, code ?? ""].filter { !$0.isEmpty }.joined(separator: " ")
    }

    var linkURL: URL? { link.flatMap(QuickToolsSupport.openableURL(from:)) }

    /// The text Copy Text puts down, joined the way Screen OCR joins it.
    /// Nil when only reading the picture again gives the whole text.
    func copyText(removingLineBreaks: Bool) -> String? {
        guard isPartial != true else { return nil }
        guard removingLineBreaks else { return text }
        // Stored lines are already in reading order; descending y keeps it.
        let lines = text.split(separator: "\n").enumerated().map { index, line in
            QuickToolsSupport.RecognizedLine(text: String(line), x: 0, y: -Double(index))
        }
        return QuickToolsSupport.joinedRecognizedText(lines, removingLineBreaks: true)
    }
}

/// Where a clip came from, when not from an ordinary copy. An unknown
/// value from a newer version reads as absent.
enum ClipboardClipOrigin: String, Codable {
    case screenshot
    /// Dropped onto a history surface rather than copied.
    case dropped
}

/// Reads picture clips one at a time, newest first, on a background queue,
/// and hands each result back to the history on the main thread. It never
/// keeps its own list: each turn picks the next clip from the history as it
/// is then, so a clip deleted while waiting is never read, a new copy goes
/// ahead of older backfill, and a result for a clip deleted mid-read is
/// dropped.
final class ClipboardImageTextIndex {
    /// Runs on the background queue. Nil when the picture could not be
    /// read at all, such as a copied file that has since moved.
    typealias Recognizer = (ClipboardLibraryGrid.Picture) -> ClipboardImageText?

    /// Called on the main thread before each read, so the recognizer can
    /// carry main-thread state such as the recognition languages.
    private let makeRecognizer: () -> Recognizer
    private let entries: () -> [ClipboardHistoryEntry]
    private let isEnabled: () -> Bool
    private let store: (ClipboardImageText, UUID) -> Void
    private let runInBackground: (@escaping () -> Void) -> Void
    private let runOnMain: (@escaping () -> Void) -> Void
    private var isReading = false
    /// Pictures that did not read this session, so they are not retried in
    /// a loop; the next launch tries them again.
    private var unreadable: Set<UUID> = []

    init(makeRecognizer: @escaping () -> Recognizer,
         entries: @escaping () -> [ClipboardHistoryEntry],
         isEnabled: @escaping () -> Bool,
         store: @escaping (ClipboardImageText, UUID) -> Void,
         runInBackground: @escaping (@escaping () -> Void) -> Void,
         runOnMain: @escaping (@escaping () -> Void) -> Void) {
        self.makeRecognizer = makeRecognizer
        self.entries = entries
        self.isEnabled = isEnabled
        self.store = store
        self.runInBackground = runInBackground
        self.runOnMain = runOnMain
    }

    /// Main thread. Cheap while a read is running; otherwise one pass over
    /// the history to find the next picture.
    func resume() {
        guard !isReading, isEnabled(),
              let next = Self.next(in: entries(), skipping: unreadable),
              let picture = ClipboardLibraryGrid.picture(for: next) else { return }
        isReading = true
        let id = next.id
        let recognize = makeRecognizer()
        runInBackground { [weak self, runOnMain] in
            let record = recognize(picture)
            runOnMain {
                self?.finish(id: id, picture: picture, record: record)
            }
        }
    }

    private func finish(id: UUID, picture: ClipboardLibraryGrid.Picture, record: ClipboardImageText?) {
        isReading = false
        if let record {
            let current = entries().first { $0.id == id }
            if let current, current.imageText == nil, ClipboardLibraryGrid.picture(for: current) == picture {
                store(record, id)
            }
        } else {
            unreadable.insert(id)
        }
        resume()
    }

    /// The history with a read stored on clip `id`, or nil when the clip is
    /// gone or already read. A clip whose text would push itself, or a kept
    /// clip, out of the history file keeps only the mark that it was read.
    static func recording(_ record: ClipboardImageText, for id: UUID, in entries: [ClipboardHistoryEntry],
                          byteLimit: Int) -> [ClipboardHistoryEntry]? {
        guard let index = entries.firstIndex(where: { $0.id == id }), entries[index].imageText == nil else { return nil }
        var updated = entries
        updated[index].imageText = record
        let fits = updated[index].isKept
            ? ClipboardHistoryEditing.keptEntriesFit(updated, byteLimit: byteLimit)
            : ClipboardHistoryEditing.recentEntryFits(id, in: updated, byteLimit: byteLimit)
        if !fits { updated[index].imageText = .unstored }
        return updated
    }

    /// The newest picture clip not yet read.
    static func next(in entries: [ClipboardHistoryEntry], skipping: Set<UUID>) -> ClipboardHistoryEntry? {
        entries.lazy
            .filter { $0.imageText == nil && !skipping.contains($0.id) && ClipboardLibraryGrid.picture(for: $0) != nil }
            .max { $0.copiedAt < $1.copiedAt }
    }
}
