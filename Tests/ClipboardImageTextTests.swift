// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import CoreImage

/// Words and codes inside picture clips, and Vorssaint screenshots saved to
/// files joining the history.
enum ClipboardImageTextTests {
    static func run(_ suite: TestSuite) {
        records(suite)
        searchable(suite)
        model(suite)
        newestFirst(suite)
        deletedWhileQueued(suite)
        unreadablePictures(suite)
        disabled(suite)
        storing(suite)
        qrLink(suite)
        screenshotHook(suite)
    }

    private static func picture(_ name: String, at seconds: TimeInterval) -> ClipboardHistoryEntry {
        ClipboardHistoryEntry(text: "", copiedAt: Date(timeIntervalSince1970: seconds), kind: .image,
                              imageFile: name, imageHash: name, imageWidth: 10, imageHeight: 10)
    }

    private static func records(_ suite: TestSuite) {
        let long = String(repeating: "a", count: ClipboardImageText.maxStoredCharacters + 1)
        let cut = ClipboardImageText(text: long)
        suite.expect(cut.text.count == ClipboardImageText.maxStoredCharacters && cut.isPartial == true
                     && cut.copyText(removingLineBreaks: false) == nil,
                     "a long read is kept for search only, and Copy Text reads the picture again")
        let read = ClipboardImageText(text: "Total due\n42 EUR")
        suite.expect(read.copyText(removingLineBreaks: false) == "Total due\n42 EUR"
                     && read.copyText(removingLineBreaks: true) == "Total due 42 EUR",
                     "Copy Text reuses the stored read, joined as Screen OCR joins it")
        suite.expect(ClipboardImageText.unstored.copyText(removingLineBreaks: false) == nil,
                     "a read the history file had no room for is read again on Copy Text")
        suite.expect(ClipboardImageText(text: "", code: "", link: "ftp://example.com").code == nil
                     && ClipboardImageText(text: "", code: "x", link: "javascript:alert(1)").linkURL == nil,
                     "only a web address becomes an Open Link action")
    }

    private static func searchable(_ suite: TestSuite) {
        var entry = picture("a.png", at: 1)
        suite.expect(!ClipboardHistorySearch.matches(entry.searchableText(imageLabel: "Image"), query: "invoice"),
                     "a picture is found by its label until it is read")
        entry.imageText = ClipboardImageText(text: "Invoice 2026-114", code: "WIFI:S:Office;;")
        let text = entry.searchableText(imageLabel: "Image")
        suite.expect(ClipboardHistorySearch.matches(text, query: "invoice")
                     && ClipboardHistorySearch.matches(text, query: "office"),
                     "stored image text and code payloads are searchable")
    }

    private static func model(_ suite: TestSuite) {
        var entry = picture("a.png", at: 1)
        entry.imageText = ClipboardImageText(text: "Hello", code: "https://example.com", link: "https://example.com")
        entry.origin = .screenshot
        let saved = (try? JSONEncoder().encode([entry]))
            .flatMap { try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: $0) }
        suite.expect(saved == [entry], "image text and the screenshot marker survive a save")
        let plain = (try? JSONEncoder().encode([picture("b.png", at: 1)])).map { String(decoding: $0, as: UTF8.self) } ?? ""
        suite.expect(!plain.contains("imageText") && !plain.contains("origin"),
                     "an unread copied picture saves as older versions wrote it")
        let future = try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: Data(#"""
            [{"text":"","kind":"image","imageFile":"x.png","origin":"teleported","imageText":{"bad":1}}]
            """#.utf8))
        suite.expect(future?.first.map { $0.origin == nil && $0.imageText == nil } == true,
                     "an unknown marker or a damaged read decodes as absent, keeping the clip")
    }

    /// The index over a list the test owns, with reads run by hand.
    private final class Harness {
        var entries: [ClipboardHistoryEntry]
        var enabled = true
        var read: [String] = []
        var stored: [UUID] = []
        var pending: [() -> Void] = []
        var answer: (String) -> ClipboardImageText? = { ClipboardImageText(text: "text in \($0)") }
        lazy var index = ClipboardImageTextIndex(
            makeRecognizer: { [unowned self] in
                { picture in
                    guard case .stored(let name) = picture else { return nil }
                    self.read.append(name)
                    return self.answer(name)
                }
            },
            entries: { [unowned self] in self.entries },
            isEnabled: { [unowned self] in self.enabled },
            store: { [unowned self] record, id in
                self.stored.append(id)
                if let updated = ClipboardImageTextIndex.recording(record, for: id, in: self.entries, byteLimit: .max) {
                    self.entries = updated
                }
            },
            runInBackground: { [unowned self] in self.pending.append($0) },
            runOnMain: { $0() })

        init(_ entries: [ClipboardHistoryEntry]) { self.entries = entries }

        func drain() {
            index.resume()
            while !pending.isEmpty { pending.removeFirst()() }
        }
    }

    private static func newestFirst(_ suite: TestSuite) {
        var done = picture("done.png", at: 50)
        done.imageText = ClipboardImageText(text: "")
        let harness = Harness([picture("old.png", at: 10), ClipboardHistoryEntry(text: "words"),
                               picture("new.png", at: 30), done, picture("mid.png", at: 20)])
        harness.drain()
        suite.expect(harness.read == ["new.png", "mid.png", "old.png"],
                     "backfill reads pictures newest first, one at a time, each once")
        suite.expect(harness.entries.filter { $0.kind == .image }.allSatisfy { $0.imageText != nil },
                     "every picture ends up read")
        harness.drain()
        suite.expect(harness.read.count == 3, "a read picture is never read again")
    }

    private static func deletedWhileQueued(_ suite: TestSuite) {
        let harness = Harness([picture("a.png", at: 30), picture("b.png", at: 20), picture("c.png", at: 10)])
        harness.index.resume()
        // Deleted while a is being read: never reached.
        harness.entries.removeAll { $0.imageFile == "b.png" }
        while !harness.pending.isEmpty { harness.pending.removeFirst()() }
        suite.expect(harness.read == ["a.png", "c.png"], "a clip deleted while queued is skipped")

        let midRead = Harness([picture("a.png", at: 30), picture("b.png", at: 20)])
        let deleted = midRead.entries[0].id
        midRead.index.resume()
        midRead.entries.removeAll { $0.id == deleted }
        while !midRead.pending.isEmpty { midRead.pending.removeFirst()() }
        suite.expect(!midRead.stored.contains(deleted) && midRead.read == ["a.png", "b.png"],
                     "a read finishing after its clip was deleted is dropped, and the queue goes on")
    }

    private static func unreadablePictures(_ suite: TestSuite) {
        let harness = Harness([picture("gone.png", at: 30), picture("ok.png", at: 20)])
        harness.answer = { $0 == "gone.png" ? nil : ClipboardImageText(text: "ok") }
        harness.drain()
        harness.drain()
        suite.expect(harness.read == ["gone.png", "ok.png"],
                     "a picture that does not read is tried once per launch, not in a loop")
        suite.expect(harness.entries.first { $0.imageFile == "gone.png" }?.imageText == nil,
                     "and stays unread, so a later launch tries it again")
    }

    private static func disabled(_ suite: TestSuite) {
        let harness = Harness([picture("a.png", at: 1)])
        harness.enabled = false
        harness.drain()
        suite.expect(harness.read.isEmpty, "with image text off no picture is read")
        harness.enabled = true
        harness.drain()
        suite.expect(harness.read == ["a.png"], "turned back on, the backfill resumes")
    }

    private static func storing(_ suite: TestSuite) {
        let record = ClipboardImageText(text: String(repeating: "dense text ", count: 400))
        let loose = picture("loose.png", at: 1)
        suite.expect(ClipboardImageTextIndex.recording(record, for: loose.id, in: [loose], byteLimit: .max)?
                        .first?.imageText == record,
                     "a read is stored with its clip")
        suite.expect(ClipboardImageTextIndex.recording(record, for: UUID(), in: [loose], byteLimit: .max) == nil,
                     "a read for a clip that is gone changes nothing")

        var lowest = 2, highest = 1 << 20
        while lowest < highest {
            let middle = (lowest + highest) / 2
            if ClipboardHistoryEditing.recentEntryFits(loose.id, in: [loose], byteLimit: middle) {
                highest = middle
            } else {
                lowest = middle + 1
            }
        }
        suite.expect(ClipboardImageTextIndex.recording(record, for: loose.id, in: [loose], byteLimit: lowest + 10)?
                        .first?.imageText == .unstored,
                     "a recent picture whose text would not fit the history file keeps only the read mark")

        suite.expect(ClipboardImageText(text: "db password=hunter2").filtered(skippingSensitive: true) == .unstored
                     && ClipboardImageText(text: "db password=hunter2").filtered(skippingSensitive: false).text
                        == "db password=hunter2"
                     && ClipboardImageText(text: "Lunch menu").filtered(skippingSensitive: true).text == "Lunch menu",
                     "with the sensitive filter on, a credential read in a picture is not stored")

        let pinnedAt = Date()
        var pinned = picture("pinned.png", at: 1)
        pinned.pinnedAt = pinnedAt
        let others = (0..<3).map { ClipboardHistoryEntry(text: String(repeating: "kept \($0) ", count: 30),
                                                         copiedAt: pinnedAt, pinnedAt: pinnedAt) }
        let kept = [pinned] + others
        let limit = ClipboardLibraryTests.nearlyFullLimit(for: kept)
        let tight = ClipboardImageTextIndex.recording(record, for: pinned.id, in: kept, byteLimit: limit)
        suite.expect(tight?.first?.imageText == .unstored,
                     "a pinned picture whose text would push kept clips out of the file keeps only the read mark")
    }

    private static func qrLink(_ suite: TestSuite) {
        let address = "https://example.com/menu"
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else {
            suite.expect(false, "a QR code with a web link becomes an Open Link action")
            return
        }
        filter.setValue(Data(address.utf8), forKey: "inputMessage")
        let context = CIContext()
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 12, y: 12)),
              let padded = Optional(output.composited(over: CIImage(color: .white).cropped(
                  to: output.extent.insetBy(dx: -48, dy: -48)))),
              let image = context.createCGImage(padded, from: padded.extent),
              let code = BarcodeDetector.read(image) else {
            suite.expect(false, "a QR code with a web link becomes an Open Link action")
            return
        }
        let record = ClipboardImageText(text: "", code: code.payload, link: code.url?.absoluteString)
        suite.expect(record.code == address && record.linkURL?.absoluteString == address,
                     "a QR code with a web link becomes an Open Link action")
    }

    /// Only captures saved without a copy are posted: a copied capture reaches
    /// history through the pasteboard, and posting it too would add it twice.
    private static func screenshotHook(_ suite: TestSuite) {
        func source(_ path: String) -> String { (try? String(contentsOfFile: path, encoding: .utf8)) ?? "" }
        let service = source("Sources/Vorssaint/Services/QuickTools/ScreenshotService.swift")
        let editor = source("Sources/Vorssaint/Services/QuickTools/ScreenshotEditorController.swift")
        let saveOnly = service.range(of: "private func saveDirect(")
            .map { String(service[$0.lowerBound...].prefix(900)) } ?? ""
        let saveAndCopy = service.range(of: "private func saveAndCopyDirect(")
            .map { String(service[$0.lowerBound...].prefix(1400)) } ?? ""
        suite.expect(saveOnly.contains("ClipboardScreenshotCapture.saved(url)"),
                     "a capture saved to a file joins history")
        suite.expect(saveAndCopy.contains("if !copied { ClipboardScreenshotCapture.saved(url) }"),
                     "a saved and copied capture joins only through the pasteboard, unless the copy failed")
        suite.expect(editor.components(separatedBy: "ClipboardScreenshotCapture.saved(url)").count == 3,
                     "a capture saved from the editor, by Save or Save As, joins history")
        let history = source("Sources/Vorssaint/Services/Clipboard/ClipboardHistoryService.swift")
        let insert = history.range(of: "private func insertPromoted(")
            .map { String(history[$0.lowerBound...].prefix(700)) } ?? ""
        suite.expect(insert.contains("guard isPasteboardCopy else { return }\n        latestPasteboardEntry = entry"),
                     "a saved screenshot is not announced as what the pasteboard holds")
        suite.expect(service.contains("ClipboardScreenshotCapture.trashed(saved.url)"),
                     "trashing a saved capture from its preview takes its clip back out")
    }
}
