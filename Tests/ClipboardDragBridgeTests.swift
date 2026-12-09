// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import UniformTypeIdentifiers

/// Dragging clips out and which drags may land: the drag carries what a
/// paste writes. What a drop adds is `ClipboardDropReadTests`.
enum ClipboardDragBridgeTests {
    static func run(_ suite: TestSuite) {
        dragEqualsPaste(suite)
        providers(suite)
        admission(suite)
        origin(suite)
        strings(suite)
    }

    private static let rtf = Data(#"{\rtf1\ansi {\b Bold} plain}"#.utf8)
    private static let html = Data("<p><b>Bold</b> plain</p>".utf8)
    private static let png = Data([0x89, 0x50, 0x4E, 0x47, 1, 2, 3])
    private static let tiff = Data([0x49, 0x49, 0x2A, 0x00, 9])

    /// What a paste of `write` leaves on a private pasteboard, as a payload.
    private static func pasted(_ write: ClipboardHistoryWrite) -> ClipboardDragBridge.Payload {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        _ = write.write(to: pasteboard, isExpired: { false })
        let urls = (pasteboard.readObjects(forClasses: [NSURL.self],
                                           options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
        return ClipboardDragBridge.Payload(plain: pasteboard.string(forType: .string),
                                           rtf: pasteboard.data(forType: .rtf),
                                           html: pasteboard.data(forType: .html),
                                           png: pasteboard.data(forType: .png),
                                           tiff: pasteboard.data(forType: .tiff),
                                           fileURLs: urls)
    }

    private static func dragEqualsPaste(_ suite: TestSuite) {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("vorss-drag-\(UUID().uuidString).txt")
        let cases: [(String, ClipboardHistoryWrite)] = [
            ("text", .text("hello")),
            ("link", .text("https://example.com/a")),
            ("rich text", ClipboardRichText.write(text: "Bold plain",
                                                  payload: ClipboardRichTextPayload(rtf: rtf, html: html))),
            ("image", .image(png: png, tiff: tiff)),
            ("files", .files([file as NSURL])),
        ]
        for (name, write) in cases {
            var drag = ClipboardDragBridge.payload(for: write)
            var paste = pasted(write)
            // The pasteboard hands file URLs back resolved; compare them standardized.
            drag.fileURLs = drag.fileURLs.map(\.standardizedFileURL)
            paste.fileURLs = paste.fileURLs.map(\.standardizedFileURL)
            suite.expect(drag == paste, "a dragged \(name) clip carries what pasting it writes")
        }
        let rich = ClipboardDragBridge.payload(for: ClipboardRichText.write(
            text: "Bold plain", payload: ClipboardRichTextPayload(rtf: rtf, html: html)))
        suite.expect(rich.rtf == rtf && rich.html == html && rich.plain == "Bold plain",
                     "a formatted clip drags its RTF and HTML with its plain text")
        let attributed = ClipboardDragBridge.payload(for: .rich(NSAttributedString(string: "x"), plain: "x"))
        suite.expect(attributed.rtfd != nil && attributed.plain == "x", "a batch of rich parts drags as RTFD and text")
    }

    private static func providers(_ suite: TestSuite) {
        suite.expect(ClipboardDragBridge.itemProvider(for: ClipboardDragBridge.Payload()) == nil,
                     "an empty payload makes no drag")
        let rich = ClipboardDragBridge.itemProvider(for: ClipboardDragBridge.Payload(plain: "p", rtf: rtf, html: html))
        let ids = rich?.registeredTypeIdentifiers ?? []
        suite.expect(ids.contains(UTType.rtf.identifier) && ids.contains(UTType.html.identifier)
                     && ids.contains(UTType.utf8PlainText.identifier),
                     "a formatted drag offers RTF, HTML and plain text")
        suite.expect(ids.last == ClipboardDragBridge.internalMarkerType,
                     "a drag is marked so history does not take its own clip back")
        let image = ClipboardDragBridge.itemProvider(for: ClipboardDragBridge.Payload(png: png, tiff: tiff))
        suite.expect(image?.registeredTypeIdentifiers.contains(UTType.png.identifier) == true
                     && image?.registeredTypeIdentifiers.contains(UTType.tiff.identifier) == true,
                     "an image drag offers PNG and TIFF")
        suite.expect(ClipboardDragBridge.itemProvider(for: ClipboardDragBridge.Payload(
            fileURLs: [URL(fileURLWithPath: "/tmp/a.txt")])) == nil,
                     "files drag as pasteboard items, never as one provider")
        let urls = (0..<3).map { URL(fileURLWithPath: "/tmp/drag-\($0).txt") }
        let items = ClipboardDragBridge.fileItems(for: urls)
        let fileType = NSPasteboard.PasteboardType(UTType.fileURL.identifier)
        suite.expect(items.count == 3
                     && items.map({ $0.string(forType: fileType) }) == urls.map(\.absoluteString),
                     "a multi-file clip drags one item per file")
        suite.expect(items.allSatisfy { $0.types.contains(NSPasteboard.PasteboardType(ClipboardDragBridge.internalMarkerType)) },
                     "every dragged file item carries the history marker")
    }

    private static func admission(_ suite: TestSuite) {
        let file = UTType.fileURL.identifier
        let text = UTType.utf8PlainText.identifier
        let marker = ClipboardDragBridge.internalMarkerType
        suite.expect(ClipboardDragBridge.admitsDrop([text])
                     && ClipboardDragBridge.admitsDrop([UTType.png.identifier])
                     && ClipboardDragBridge.admitsDrop([UTType.url.identifier])
                     && ClipboardDragBridge.admitsDrop([file]),
                     "text, images, links and files are admitted")
        suite.expect(!ClipboardDragBridge.admitsDrop([text, marker])
                     && !ClipboardDragBridge.admitsDrop([file, marker]),
                     "a drag out of history is never admitted back")
        suite.expect(!ClipboardDragBridge.admitsDrop([])
                     && !ClipboardDragBridge.admitsDrop(["com.example.opaque"]),
                     "a drag with nothing history keeps is not admitted")
        let marks = ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType",
                     "org.nspasteboard.AutoGeneratedType"]
        for mark in marks {
            suite.expect(!ClipboardDragBridge.admitsDrop([text, mark]) && !ClipboardDragBridge.admitsDrop([file, mark]),
                         "a drag marked \(mark) is refused from its identifiers alone")
        }
        validation(suite)
        shelfPrecedence(suite)
    }

    /// While the drag is over the target SwiftUI only answers conformance
    /// questions; its providers come in `performDrop`. Each drag here is the
    /// identifiers its items carry, asked the way DropInfo answers.
    private static func validation(_ suite: TestSuite) {
        func admits(_ identifiers: [String]) -> Bool {
            ClipboardDragBridge.admitsDrop(hasItemsConforming: { wanted in
                identifiers.contains { id in wanted.contains { UTType(importedAs: id).conforms(to: $0) } }
            })
        }
        let marker = ClipboardDragBridge.internalMarkerType
        suite.expect(admits([UTType.fileURL.identifier]) && admits([UTType.utf8PlainText.identifier])
                     && admits([UTType.png.identifier]) && admits([UTType.url.identifier]),
                     "a Finder file, text, a picture and a link validate before any provider exists")
        suite.expect(!admits([UTType.utf8PlainText.identifier, marker]) && !admits([UTType.fileURL.identifier, marker]),
                     "a drag out of history fails validation, so it never lights the target")
        suite.expect(!admits([]) && !admits(["com.example.opaque"]), "a drag with nothing history keeps fails validation")
        let views = (try? String(contentsOfFile: "Sources/Vorssaint/UI/MenuPanel/ClipboardDragViews.swift",
                                 encoding: .utf8)) ?? ""
        let validate = views.components(separatedBy: "func validateDrop(").last?
            .components(separatedBy: "func dropEntered(").first ?? ""
        suite.expect(validate.contains("admitsDrop(hasItemsConforming:") && !validate.contains("itemProviders"),
                     "validation asks conformance, never for providers SwiftUI only gives in performDrop")
    }

    private static func shelfPrecedence(_ suite: TestSuite) {
        let name = "vorss.tests.clipboard-drag-shelf.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: name) else {
            suite.expect(false, "the shelf precedence defaults suite opens")
            return
        }
        defer { defaults.removePersistentDomain(forName: name) }
        func configure(available: Bool, shelf: Bool) {
            defaults.set(available, forKey: AppFeature.shelf.availabilityKey)
            defaults.set(shelf, forKey: DefaultsKey.shelfEnabled)
        }
        configure(available: true, shelf: true)
        suite.expect(NotchSupport.shelfTakesFileDrops(in: defaults),
                     "the Shelf takes file drops with the Files module, the feature and the Shelf on")
        configure(available: true, shelf: false)
        suite.expect(!NotchSupport.shelfTakesFileDrops(in: defaults),
                     "with the Shelf off the canvas takes no files, so the clipboard page accepts them")
        configure(available: false, shelf: true)
        suite.expect(!NotchSupport.shelfTakesFileDrops(in: defaults),
                     "an unavailable Shelf feature takes no file drops")
        configure(available: true, shelf: true)
        defaults.set(NotchModule.files.rawValue, forKey: DefaultsKey.notchHiddenModules)
        suite.expect(!NotchSupport.shelfTakesFileDrops(in: defaults),
                     "a hidden Files module takes no file drops")
    }

    private static func origin(_ suite: TestSuite) {
        var entry = ClipboardHistoryEntry(text: "dropped")
        entry.origin = .dropped
        let saved = (try? JSONEncoder().encode([entry]))
            .flatMap { try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: $0) }
        suite.expect(saved == [entry] && saved?.first?.origin == .dropped, "the dropped origin survives a save")
        let future = try? JSONDecoder().decode([ClipboardHistoryEntry].self,
                                               from: Data(#"[{"text":"x","origin":"teleported"}]"#.utf8))
        suite.expect(future?.first.map { $0.origin == nil && $0.text == "x" } == true,
                     "an unknown origin still decodes as absent")
        suite.expect(ClipboardClipOrigin.dropped.rawValue == "dropped", "the dropped origin is stored as dropped")
    }

    private static func strings(_ suite: TestSuite) {
        let english = FeatureStrings.clipboardDrag(.enUS)
        for language in AppLanguage.allCases {
            let text = FeatureStrings.clipboardDrag(language)
            let all = [text.dropped, text.dropHint, text.dragHint]
            suite.expect(all.allSatisfy { !$0.isEmpty } && Set(all).count == all.count,
                         "every drag label is filled and its own in \(language)")
            suite.expect(language == .enUS || (text.dropped != english.dropped && text.dropHint != english.dropHint
                                               && text.dragHint != english.dragHint),
                         "drag labels are translated in \(language)")
        }
    }
}
