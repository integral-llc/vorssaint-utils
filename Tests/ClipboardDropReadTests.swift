// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import UniformTypeIdentifiers

/// What a drop adds, end to end: real item providers through the loader, then
/// the production copy reader and the history's keep step. A drop must add
/// exactly what a copy of the same items would, and nothing when part of it
/// could not be read.
enum ClipboardDropReadTests {
    typealias Service = ClipboardCaptureRestoreTests.Service
    typealias Item = ClipboardDropLoader.Item

    static func run(_ suite: TestSuite) {
        defer {
            ClipboardCaptureRestoreTests.Fixture.UserDefaults.standard.includeImages = false
            ClipboardCaptureRestoreTests.Fixture.UserDefaults.standard.skipSensitive = false
        }
        marks(suite)
        text(suite)
        files(suite)
        cells(suite)
        links(suite)
        pictures(suite)
    }

    // MARK: Fixtures

    /// Records every representation a drop's providers were asked for, and
    /// when a delayed one answered.
    private final class LoadLog {
        private let lock = NSLock()
        private var asked: [String] = []
        func record(_ type: String) { lock.lock(); asked.append(type); lock.unlock() }
        var types: [String] { lock.lock(); defer { lock.unlock() }; return asked }
    }

    /// One representation: nil data fails its load, `delay` answers late.
    private struct Offer {
        let type: String
        let data: Data?
        var delay: TimeInterval = 0
    }

    private static func provider(_ offers: [Offer], log: LoadLog? = nil) -> NSItemProvider {
        let provider = NSItemProvider()
        for offer in offers {
            provider.registerDataRepresentation(forTypeIdentifier: offer.type, visibility: .all) { completion in
                log?.record(offer.type)
                let answer = {
                    if offer.delay > 0 { log?.record("\(offer.type) answered") }
                    if let data = offer.data { completion(data, nil) } else { completion(nil, CocoaError(.fileReadUnknown)) }
                }
                if offer.delay > 0 {
                    DispatchQueue.global().asyncAfter(deadline: .now() + offer.delay, execute: answer)
                } else {
                    answer()
                }
                return nil
            }
        }
        return provider
    }

    private static func text(_ type: UTType, _ value: String, delay: TimeInterval = 0) -> Offer {
        Offer(type: type.identifier, data: Data(value.utf8), delay: delay)
    }

    private static func file(_ url: URL, delay: TimeInterval = 0) -> Offer {
        Offer(type: UTType.fileURL.identifier, data: Data(url.absoluteString.utf8), delay: delay)
    }

    private static func picture(_ width: Int, as type: NSBitmapImageRep.FileType = .png) -> Data {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: width, bitsPerSample: 8,
                                   samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        return rep?.representation(using: type, properties: [:]) ?? Data()
    }

    /// Runs the main queue until the loader delivers, or two seconds pass.
    /// The outer nil is no delivery; the inner nil a refused load.
    private static func loaded(_ providers: [NSItemProvider]) -> (accepted: Bool, items: [Item]??) {
        var items: [Item]??
        let accepted = ClipboardDropLoader.accept(providers) { items = .some($0) }
        let deadline = Date().addingTimeInterval(2)
        while accepted, items == nil, Date() < deadline {
            RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.01))
        }
        return (accepted, items)
    }

    private struct Outcome {
        let kept: Bool
        let service: Service
        var texts: [String] { service.entries.map(\.text) }
    }

    /// Drops `providers` on a fresh history with the given toggles.
    private static func drop(_ providers: [NSItemProvider], images: Bool = true, filter: Bool = false) -> Outcome {
        ClipboardCaptureRestoreTests.Fixture.UserDefaults.standard.includeImages = images
        ClipboardCaptureRestoreTests.Fixture.UserDefaults.standard.skipSensitive = filter
        let service = Service()
        guard case let (true, .some(.some(items))) = loaded(providers) else { return Outcome(kept: false, service: service) }
        return Outcome(kept: service.keepDropped(Service.readDropped(items)), service: service)
    }

    private static func nothingKept(_ outcome: Outcome) -> Bool {
        !outcome.kept && outcome.service.entries.isEmpty && outcome.service.capturedImageSizes.isEmpty
            && outcome.service.capturedFilePaths.isEmpty
    }

    // MARK: Checks

    private static func marks(_ suite: TestSuite) {
        for mark in ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType",
                     "org.nspasteboard.AutoGeneratedType"] {
            let log = LoadLog()
            let result = loaded([provider([text(.utf8PlainText, "hunter2"), Offer(type: mark, data: Data())], log: log)])
            suite.expect(!result.accepted && log.types.isEmpty,
                         "a drop marked \(mark) is refused before anything is loaded")
        }
        let log = LoadLog()
        let split = loaded([provider([text(.utf8PlainText, "hello")], log: log),
                            provider([text(.utf8PlainText, "hunter2"),
                                      Offer(type: "org.nspasteboard.ConcealedType", data: Data())], log: log)])
        suite.expect(!split.accepted && log.types.isEmpty, "a mark on any item of a drop refuses the whole drop unread")
    }

    private static func text(_ suite: TestSuite) {
        let plain = drop([provider([text(.utf8PlainText, "  hello  ")])])
        suite.expect(plain.kept && plain.texts == ["hello"] && plain.service.entries.first?.origin == .dropped,
                     "dropped text is kept as a copy keeps it, marked as dropped")
        let secret = "password: hunter2hunter2"
        suite.expect(nothingKept(drop([provider([text(.utf8PlainText, secret)])], filter: true)),
                     "sensitive text is refused with the filter on")
        suite.expect(drop([provider([text(.utf8PlainText, secret)])]).texts == [secret], "and kept with it off")
        suite.expect(nothingKept(drop([provider([text(.utf8PlainText, String(repeating: "a", count: 1_000_001))])])),
                     "overlong text is refused")
        suite.expect(nothingKept(drop([provider([text(.utf8PlainText, " \n ")])])), "blank text adds nothing")
    }

    private static func files(_ suite: TestSuite) {
        let urls = (0..<3).map { URL(fileURLWithPath: "/tmp/drop-\($0).txt") }
        let paths = urls.map(\.standardizedFileURL.path)
        // The first file answers last and the last first.
        let ordered = drop(urls.enumerated().map { provider([file($1, delay: 0.06 - Double($0) * 0.03)]) })
        suite.expect(ordered.kept && ordered.service.capturedFilePaths == paths,
                     "dropped files keep the order they were dragged in, however their loads finish")
        let partial = drop([provider([file(urls[0])]), provider([Offer(type: UTType.fileURL.identifier, data: nil)]),
                            provider([file(urls[2])])])
        suite.expect(nothingKept(partial), "a drop that lost one of its files is refused rather than kept short")
        let asLink = drop([provider([file(urls[0])]),
                           provider([text(.url, urls[1].absoluteString), Offer(type: UTType.png.identifier, data: picture(2))]),
                           provider([file(urls[2])])])
        suite.expect(asLink.kept && asLink.service.capturedFilePaths == paths && asLink.service.capturedImageSizes.isEmpty,
                     "a file offered only as a link, even beside a picture, stays one of the drop's files in its place")
        let lostLink = drop([provider([file(urls[0])]), provider([Offer(type: UTType.url.identifier, data: nil)])])
        suite.expect(nothingKept(lostLink), "a link that cannot be read refuses the drop, as it may have been a file")
        let named = [provider([file(urls[0]), text(.utf8PlainText, "drop-0.txt")])]
        suite.expect(nothingKept(drop(named, images: false)),
                     "with images and files off a dropped file is refused, not kept as its name")
        let many = (0..<101).map { provider([file(URL(fileURLWithPath: "/tmp/many-\($0).txt")),
                                             text(.utf8PlainText, "many-\($0).txt")]) }
        suite.expect(nothingKept(drop(many)), "more files than a copy may hold are refused, not kept as a name")
    }

    /// Cells decide as a copy's do, whatever picture of them came along.
    private static func cells(_ suite: TestSuite) {
        let secret = "password: hunter2hunter2"
        let preview = Offer(type: UTType.png.identifier, data: picture(2))
        let tabular = drop([provider([text(.utf8TabSeparatedText, secret), text(.utf8PlainText, secret), preview])],
                           filter: true)
        suite.expect(nothingKept(tabular), "a dropped cell range holding a credential saves neither its cells nor its preview")
        let html = "<table><tr><td>password:</td><td>hunter2hunter2</td></tr></table>"
        let htmlSheet = [provider([text(.html, html), text(.utf8PlainText, secret), preview])]
        suite.expect(nothingKept(drop(htmlSheet, filter: true)),
                     "a cell range offered as an HTML table is judged by its cells too")
        suite.expect(drop(htmlSheet).texts == [secret], "and kept as its cells with the filter off")
        let unreadable = [provider([Offer(type: UTType.utf8TabSeparatedText.identifier, data: nil),
                                    text(.utf8PlainText, secret), preview])]
        suite.expect(nothingKept(drop(unreadable, filter: true)),
                     "cells that cannot be read refuse the drop rather than let their preview through")
        let grid = "\tB1\r\nA2\t"
        let edges = drop([provider([text(.utf8TabSeparatedText, grid), text(.utf8PlainText, "B1\r\nA2"), preview])])
        suite.expect(edges.texts == [grid] && edges.service.capturedImageSizes.isEmpty,
                     "a dropped grid keeps its blank edge cells, as a copy of it does")
        // Two cell ranges whose loads finish in reverse: the first item's
        // picture, as a copy of the same two items would give.
        let first = provider([text(.utf8TabSeparatedText, "a\tb", delay: 0.06), Offer(type: UTType.png.identifier,
                                                                                 data: picture(2), delay: 0.06)])
        let second = provider([text(.utf8TabSeparatedText, secret), Offer(type: UTType.png.identifier, data: picture(3))])
        let pair = drop([first, second])
        suite.expect(pair.service.capturedImageSizes == [CGSize(width: 2, height: 2)],
                     "of two dropped cell ranges the first item's picture is kept, whichever loads last")
    }

    private static func links(_ suite: TestSuite) {
        let log = LoadLog()
        let slow = drop([provider([text(.url, "ftp://host/x", delay: 0.1), text(.utf8PlainText, "the label")], log: log)])
        let asked = log.types
        let textAsked = asked.firstIndex(of: UTType.utf8PlainText.identifier)
        let urlAnswered = asked.firstIndex(of: "\(UTType.url.identifier) answered")
        suite.expect(textAsked != nil && urlAnswered != nil && textAsked! < urlAnswered!,
                     "every representation is asked for at once, while the drop can still be read")
        suite.expect(slow.texts == ["the label"], "a non-web link keeps the text its app gave")
        let web = drop([provider([text(.url, "https://example.com/a"), text(.utf8PlainText, "https://example.com/a")])])
        suite.expect(web.texts == ["https://example.com/a"], "a dropped web link becomes a link clip")
    }

    private static func pictures(_ suite: TestSuite) {
        let png = drop([provider([Offer(type: UTType.png.identifier, data: picture(2))])])
        suite.expect(png.kept && png.service.capturedImageSizes == [CGSize(width: 2, height: 2)],
                     "a dropped image becomes an image clip")
        let jpeg = drop([provider([Offer(type: UTType.jpeg.identifier, data: picture(2, as: .jpeg))])])
        suite.expect(jpeg.kept && jpeg.service.capturedImageSizes == [CGSize(width: 2, height: 2)],
                     "a picture offered in neither PNG nor TIFF is converted, not lost")
        let off = drop([provider([Offer(type: UTType.png.identifier, data: picture(2)),
                                  text(.url, "https://example.com/p.png")])], images: false)
        suite.expect(nothingKept(off), "with images off a dropped picture is refused, not kept as its link")
    }
}
