// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import UniformTypeIdentifiers

/// Dragging clips out and dropping items in: the drag carries what a paste
/// writes, and a drop passes the rules a copy does.
enum ClipboardDragBridgeTests {
    static func run(_ suite: TestSuite) {
        dragEqualsPaste(suite)
        providers(suite)
        admission(suite)
        droppedContent(suite)
        captureRules(suite)
        cells(suite)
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
        loading(suite)
        shelfPrecedence(suite)
    }

    /// Records every representation a drop's providers were asked for.
    private final class LoadLog {
        private let lock = NSLock()
        private var asked: [String] = []
        func record(_ type: String) { lock.lock(); asked.append(type); lock.unlock() }
        var types: [String] { lock.lock(); defer { lock.unlock() }; return asked }
    }

    private static func provider(_ text: String, marks: [String] = [], log: LoadLog) -> NSItemProvider {
        let provider = NSItemProvider()
        for type in [UTType.utf8PlainText.identifier] + marks {
            provider.registerDataRepresentation(forTypeIdentifier: type, visibility: .all) { completion in
                log.record(type)
                completion(Data(text.utf8), nil)
                return nil
            }
        }
        return provider
    }

    /// Runs the main queue until `deliver` has been called, or a second passes.
    private static func delivered(_ providers: [NSItemProvider]) -> (accepted: Bool, dropped: ClipboardDragBridge.Dropped?) {
        var dropped: ClipboardDragBridge.Dropped?
        let accepted = ClipboardDropLoader.accept(providers) { dropped = $0 }
        let deadline = Date().addingTimeInterval(1)
        while accepted, dropped == nil, Date() < deadline {
            RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.01))
        }
        return (accepted, dropped)
    }

    /// The loader against real item providers: a marked drop is refused
    /// before any representation is read, a plain one loads.
    private static func loading(_ suite: TestSuite) {
        for mark in ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType",
                     "org.nspasteboard.AutoGeneratedType"] {
            let log = LoadLog()
            let result = delivered([provider("hunter2", marks: [mark], log: log)])
            suite.expect(!result.accepted && result.dropped == nil && log.types.isEmpty,
                         "a drop marked \(mark) is refused before anything is loaded")
        }
        let marked = LoadLog()
        let split = delivered([provider("hello", log: marked),
                               provider("hunter2", marks: ["org.nspasteboard.ConcealedType"], log: marked)])
        suite.expect(!split.accepted && marked.types.isEmpty,
                     "a mark on any item of a drop refuses the whole drop unread")
        let log = LoadLog()
        let plain = delivered([provider("hello", log: log)])
        suite.expect(plain.accepted && plain.dropped?.texts == ["hello"]
                     && plain.dropped?.typeIdentifiers == [UTType.utf8PlainText.identifier],
                     "an unmarked text drop loads and is delivered on the main queue")
        fileLoading(suite)
        cellLoading(suite)
        linkLoading(suite)
    }

    /// A non-web link whose URL arrives late, beside its own text.
    private static func slowLinkProvider(_ link: String, text: String, log: LoadLog) -> NSItemProvider {
        let provider = NSItemProvider()
        provider.registerDataRepresentation(forTypeIdentifier: UTType.url.identifier, visibility: .all) { completion in
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.1) {
                log.record("url")
                completion(Data(link.utf8), nil)
            }
            return nil
        }
        provider.registerDataRepresentation(forTypeIdentifier: UTType.utf8PlainText.identifier,
                                            visibility: .all) { completion in
            log.record("text")
            completion(Data(text.utf8), nil)
            return nil
        }
        return provider
    }

    private static func linkLoading(_ suite: TestSuite) {
        let log = LoadLog()
        let dropped = delivered([slowLinkProvider("ftp://host/x", text: "the label", log: log)]).dropped
        suite.expect(log.types == ["text", "url"],
                     "a link's text is asked for beside its URL, while the drop can still be read")
        suite.expect(dropped?.texts == ["the label"] && dropped?.webURLs == [URL(string: "ftp://host/x")!],
                     "a non-web link keeps the text its app gave")
        let web = delivered([slowLinkProvider("https://example.com/a", text: "Example", log: LoadLog())]).dropped
        suite.expect(web?.texts == [] && web?.webURLs == [URL(string: "https://example.com/a")!],
                     "a web link is kept as its URL, its title text set aside")
    }

    /// A spreadsheet drag: tabular text and plain text beside a PNG preview.
    private static func cellProvider(_ cells: String) -> NSItemProvider {
        let provider = NSItemProvider()
        let formats: [(String, Data)] = [(UTType.utf8TabSeparatedText.identifier, Data(cells.utf8)),
                                         (UTType.utf8PlainText.identifier, Data(cells.utf8)),
                                         (UTType.png.identifier, png)]
        for (type, data) in formats {
            provider.registerDataRepresentation(forTypeIdentifier: type, visibility: .all) { completion in
                completion(data, nil)
                return nil
            }
        }
        return provider
    }

    private static func cellLoading(_ suite: TestSuite) {
        let secret = "password: hunter2hunter2"
        let dropped = delivered([cellProvider(secret)]).dropped
        suite.expect(dropped?.cellText == secret && dropped?.pngData == png,
                     "a dropped cell range reads its cells as well as its preview")
        suite.expect(dropped.flatMap { ClipboardDragBridge.content(from: $0, rules: rules(filter: true)) } == nil,
                     "a dropped cell range holding a credential saves neither its cells nor its preview")
    }

    /// A file item whose load finishes after `delay`, or fails when `url` is nil.
    private static func fileProvider(_ url: URL?, delay: TimeInterval) -> NSItemProvider {
        let provider = NSItemProvider()
        provider.registerItem(forTypeIdentifier: UTType.fileURL.identifier) { completion, _, _ in
            DispatchQueue.global().asyncAfter(deadline: .now() + delay) {
                if let url {
                    completion?(url as NSURL, nil)
                } else {
                    completion?(nil, CocoaError(.fileReadNoSuchFile))
                }
            }
        }
        return provider
    }

    /// An item offering `url` as a plain link alone, never as a file URL.
    private static func linkProvider(_ url: URL) -> NSItemProvider {
        let provider = NSItemProvider()
        provider.registerDataRepresentation(forTypeIdentifier: UTType.url.identifier, visibility: .all) { completion in
            completion(Data(url.absoluteString.utf8), nil)
            return nil
        }
        return provider
    }

    private static func fileLoading(_ suite: TestSuite) {
        let urls = (0..<3).map { URL(fileURLWithPath: "/tmp/drop-\($0).txt") }
        // The first file finishes last and the last first.
        let ordered = delivered(urls.enumerated().map { fileProvider($1, delay: 0.06 - Double($0) * 0.03) })
        suite.expect(ordered.dropped?.fileURLs == urls && ordered.dropped?.unreadableFiles == 0,
                     "dropped files keep the order they were dragged in, however their loads finish")
        let again = delivered(urls.enumerated().map { fileProvider($1, delay: Double($0) * 0.03) })
        suite.expect(again.dropped?.fileURLs == ordered.dropped?.fileURLs,
                     "the same files dropped twice give the same list, so the second is a recopy")
        let partial = delivered([fileProvider(urls[0], delay: 0), fileProvider(nil, delay: 0.01),
                                 fileProvider(urls[2], delay: 0)])
        suite.expect(partial.dropped?.unreadableFiles == 1 && partial.dropped?.fileURLs == [urls[0], urls[2]],
                     "a file that cannot be resolved is counted, not skipped")
        suite.expect(partial.dropped.flatMap { ClipboardDragBridge.content(from: $0, rules: rules()) } == nil,
                     "a drop that lost one of its files is refused rather than kept short")
        let mixed = delivered([fileProvider(urls[0], delay: 0.03), linkProvider(urls[1]), fileProvider(urls[2], delay: 0)])
        suite.expect(mixed.dropped?.fileURLs == urls && mixed.dropped?.webURLs == [],
                     "a file offered only as a link stays one of the drop's files, in its place")
        suite.expect(mixed.dropped.flatMap { ClipboardDragBridge.content(from: $0, rules: rules()) }
                        == .files(urls.map(\.standardizedFileURL.path)),
                     "so the clip holds every file dragged")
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

    private static func rules(historyEnabled: Bool = true, images: Bool = true, filter: Bool = false,
                              maxCharacters: Int = 100, maxFiles: Int = 3, imageLimit: Int = 100)
        -> ClipboardDragBridge.Rules {
        ClipboardDragBridge.Rules(historyEnabled: historyEnabled, keepsImagesFiles: images,
                                  filtersSensitiveText: filter, maxCharacters: maxCharacters, maxFiles: maxFiles,
                                  storableImage: { png, other in
            guard let data = png ?? other, data.count <= imageLimit else { return nil }
            return ClipboardDragBridge.DroppedImage(data: data, width: 4, height: 2)
        })
    }

    private static func droppedContent(_ suite: TestSuite) {
        let text = ClipboardDragBridge.content(from: .init(texts: ["  hello  "]), rules: rules())
        suite.expect(text == .text("hello"), "dropped text becomes a text clip")
        let link = ClipboardDragBridge.content(
            from: .init(webURLs: [URL(string: "https://example.com/a")!], texts: ["https://example.com/a"]),
            rules: rules())
        suite.expect(link == .text("https://example.com/a"), "a dropped link becomes a link clip")
        let linkOnly = ClipboardDragBridge.content(from: .init(webURLs: [URL(string: "https://example.com")!]),
                                                   rules: rules())
        suite.expect(linkOnly == .text("https://example.com"), "a dropped link with no text still becomes a clip")
        let image = ClipboardDragBridge.content(from: .init(pngData: png), rules: rules())
        suite.expect(image == .image(.init(data: png, width: 4, height: 2)), "a dropped image becomes an image clip")
        let converted = ClipboardDragBridge.content(from: .init(otherImageData: tiff), rules: rules())
        suite.expect(converted == .image(.init(data: tiff, width: 4, height: 2)),
                     "a dropped non-PNG image goes through the same conversion")
        let urls = [URL(fileURLWithPath: "/tmp/a.txt"), URL(fileURLWithPath: "/tmp/b.txt")]
        suite.expect(ClipboardDragBridge.content(from: .init(fileURLs: urls), rules: rules())
                        == .files(urls.map { $0.standardizedFileURL.path }),
                     "dropped files become a file clip")
        let both = ClipboardDragBridge.content(from: .init(fileURLs: [urls[0]], texts: ["a.txt"]), rules: rules())
        suite.expect(both == .files([urls[0].standardizedFileURL.path]),
                     "a dropped file's name does not also become a text clip")
        suite.expect(ClipboardDragBridge.content(from: .init(), rules: rules()) == nil, "an empty drop adds nothing")
        suite.expect(ClipboardDragBridge.content(from: .init(fileURLs: urls, unreadableFiles: 1), rules: rules()) == nil
                     && ClipboardDragBridge.content(from: .init(unreadableFiles: 1, texts: ["a.txt"]), rules: rules()) == nil,
                     "a drop missing a file adds nothing, not the rest and not its name as text")
        suite.expect(ClipboardDragBridge.content(from: .init(texts: ["  \n "]), rules: rules()) == nil,
                     "blank text adds nothing")
    }

    private static func captureRules(_ suite: TestSuite) {
        let urls = (0..<4).map { URL(fileURLWithPath: "/tmp/f\($0)") }
        let everything = ClipboardDragBridge.Dropped(fileURLs: [urls[0]], pngData: png, texts: ["hello"])
        suite.expect(ClipboardDragBridge.content(from: everything, rules: rules(historyEnabled: false)) == nil
                     && ClipboardDragBridge.content(from: .init(texts: ["hello"]), rules: rules(historyEnabled: false)) == nil,
                     "nothing is stored while history is off")
        suite.expect(ClipboardDragBridge.content(from: .init(pngData: png), rules: rules(images: false)) == nil
                     && ClipboardDragBridge.content(from: .init(fileURLs: [urls[0]], texts: ["a"]),
                                                    rules: rules(images: false)) == nil,
                     "images and files are refused with the save toggle off, not stored as text")
        suite.expect(ClipboardDragBridge.content(from: .init(texts: ["hello"]), rules: rules(images: false)) == .text("hello"),
                     "text still passes with the image and file toggle off")
        suite.expect(ClipboardDragBridge.content(from: .init(pngData: Data(count: 101)), rules: rules()) == nil,
                     "an oversize image is refused")
        suite.expect(ClipboardDragBridge.content(from: .init(fileURLs: urls), rules: rules(maxFiles: 3)) == nil
                     && ClipboardDragBridge.content(from: .init(fileURLs: Array(urls.prefix(3))), rules: rules(maxFiles: 3)) != nil,
                     "more files than a copy may hold are refused")
        suite.expect(ClipboardDragBridge.content(from: .init(fileURLs: [URL(string: "https://example.com/x")!]),
                                                 rules: rules()) == nil,
                     "a non-file URL is not a file clip")
        let secret = "password: hunter2hunter2"
        let sensitive = ClipboardHistorySensitiveText.looksSensitive(secret)
        suite.expect(sensitive, "the sample secret is classified sensitive")
        suite.expect(ClipboardDragBridge.content(from: .init(texts: [secret]), rules: rules(filter: true)) == nil,
                     "sensitive text is refused with the filter on")
        let concealed = ClipboardDragBridge.Dropped(
            texts: ["hunter2"], typeIdentifiers: ["public.utf8-plain-text", ClipboardHistorySensitiveText.concealedPasteboardType])
        suite.expect(ClipboardHistorySensitiveText.isConcealed(concealed.typeIdentifiers),
                     "the concealed mark is recognized among a drop's types")
        suite.expect(ClipboardDragBridge.content(from: concealed, rules: rules(filter: false)) == nil
                     && ClipboardDragBridge.content(from: concealed, rules: rules(filter: true)) == nil,
                     "a concealed drop is refused whatever the sensitive filter says")
        suite.expect(ClipboardDragBridge.content(from: .init(texts: ["hunter2"], typeIdentifiers: ["public.utf8-plain-text"]),
                                                 rules: rules()) == .text("hunter2"),
                     "a drop without the mark is not refused as concealed")
        let mail = URL(string: "mailto:someone@example.com")!
        suite.expect(ClipboardDragBridge.content(from: .init(webURLs: [mail], texts: [mail.absoluteString]), rules: rules())
                     == .text("mailto:someone@example.com"),
                     "a dropped mailto link is kept as its text")
        suite.expect(ClipboardDragBridge.content(from: .init(texts: [secret]), rules: rules(filter: false)) == .text(secret),
                     "and kept with it off")
        suite.expect(ClipboardDragBridge.content(from: .init(texts: [String(repeating: "a", count: 101)]),
                                                 rules: rules()) == nil
                     && ClipboardDragBridge.content(from: .init(texts: [String(repeating: "a", count: 100)]),
                                                    rules: rules()) != nil,
                     "overlong text is refused")
    }

    /// Cells decide as a copy's do, whatever picture of them came along.
    private static func cells(_ suite: TestSuite) {
        let secret = "password: hunter2hunter2"
        let sheet = ClipboardDragBridge.Dropped(pngData: png, texts: ["a\tb"], cellText: "a\tb")
        suite.expect(ClipboardDragBridge.content(from: sheet, rules: rules()) == .text("a\tb"),
                     "dropped cells that fit become a text clip, not their preview")
        suite.expect(ClipboardDragBridge.content(from: .init(pngData: png, cellText: secret), rules: rules(filter: true)) == nil,
                     "sensitive cells refuse the drop rather than fall back to their preview")
        let long = String(repeating: "a", count: 101)
        suite.expect(ClipboardDragBridge.content(from: .init(pngData: png, cellText: long), rules: rules())
                        == .image(.init(data: png, width: 4, height: 2)),
                     "cells too long to keep leave the preview as the clip")
        let longSecret = secret + String(repeating: " x", count: 50)
        suite.expect(ClipboardHistorySensitiveText.looksSensitive(longSecret)
                     && ClipboardDragBridge.content(from: .init(pngData: png, cellText: longSecret),
                                                    rules: rules(filter: true)) == nil,
                     "the preview of overlong sensitive cells is refused with the filter on")
        suite.expect(ClipboardDragBridge.content(from: .init(pngData: png, cellText: longSecret), rules: rules())
                        == .image(.init(data: png, width: 4, height: 2)),
                     "and kept with it off")
        suite.expect(ClipboardDragBridge.content(from: .init(cellText: long), rules: rules()) == nil,
                     "overlong cells with no preview add nothing")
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
