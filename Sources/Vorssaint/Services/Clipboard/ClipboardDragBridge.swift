// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import UniformTypeIdentifiers

/// The pure half of dragging clips out of history and dropping things in.
/// Out: the drag is built from the same `ClipboardHistoryWrite` a paste
/// writes, so a drag and a paste never disagree. In: which drags may land;
/// what they add is read as a copy is, through `ClipboardDropLoader`.
enum ClipboardDragBridge {
    /// Marks a drag that started in a history surface, so dropping a clip back
    /// onto the history does not add it a second time.
    static let internalMarkerType = "com.vorssaint.clipboard-history-clip"

    // MARK: Out

    /// What a drag carries, by format. Absent formats are not offered.
    struct Payload: Equatable {
        var plain: String?
        var rtf: Data?
        var rtfd: Data?
        var html: Data?
        var png: Data?
        var tiff: Data?
        var fileURLs: [URL] = []

        var isEmpty: Bool {
            plain == nil && rtf == nil && rtfd == nil && html == nil && png == nil && tiff == nil
                && fileURLs.isEmpty
        }
    }

    static func payload(for write: ClipboardHistoryWrite) -> Payload {
        switch write {
        case let .text(text):
            return Payload(plain: text)
        case let .image(png, tiff):
            return Payload(png: png, tiff: tiff)
        case let .files(urls):
            return Payload(fileURLs: urls.map { $0 as URL })
        case let .rich(rich, plain):
            let range = NSRange(location: 0, length: rich.length)
            let rtfd = try? rich.data(from: range,
                                      documentAttributes: [.documentType: NSAttributedString.DocumentType.rtfd])
            return Payload(plain: plain.isEmpty ? nil : plain, rtfd: rtfd)
        case let .formatted(plain, rtf, html):
            return Payload(plain: plain, rtf: rtf, html: html)
        }
    }

    /// One pasteboard item per file, for an AppKit drag session: several files
    /// cannot ride one item provider, so a files clip is dragged that way. The
    /// URL itself, not the file, so Finder copies the original; the marker
    /// keeps history from taking its own clip back.
    static func fileItems(for urls: [URL]) -> [NSPasteboardItem] {
        urls.map { url in
            let item = NSPasteboardItem()
            item.setData(Data(url.absoluteString.utf8), forType: NSPasteboard.PasteboardType(UTType.fileURL.identifier))
            item.setData(Data(), forType: NSPasteboard.PasteboardType(internalMarkerType))
            return item
        }
    }

    /// Nil when there is nothing to carry. Formats are registered richest
    /// first, since a receiver takes the first one it understands. File
    /// clips never come through here: they drag as `fileItems`.
    static func itemProvider(for payload: Payload) -> NSItemProvider? {
        guard !payload.isEmpty, payload.fileURLs.isEmpty else { return nil }
        let provider = NSItemProvider()
        register(payload.rtfd, as: UTType.rtfd.identifier, in: provider)
        register(payload.rtf, as: UTType.rtf.identifier, in: provider)
        register(payload.html, as: UTType.html.identifier, in: provider)
        register(payload.png, as: UTType.png.identifier, in: provider)
        register(payload.tiff, as: UTType.tiff.identifier, in: provider)
        register(payload.plain?.data(using: .utf8), as: UTType.utf8PlainText.identifier, in: provider)
        register(Data(), as: internalMarkerType, in: provider)
        return provider
    }

    private static func register(_ data: Data?, as identifier: String, in provider: NSItemProvider) {
        guard let data else { return }
        provider.registerDataRepresentation(forTypeIdentifier: identifier, visibility: .all) { completion in
            completion(data, nil)
            return nil
        }
    }

    // MARK: In

    /// Marks that refuse a drop before any of it is read: history's own clips,
    /// and what the source app marked secret, throwaway or made up, which a
    /// copy is never kept for either.
    static let refusingTypeIdentifiers: [String] =
        [internalMarkerType, ClipboardHistorySensitiveText.concealedPasteboardType]
            + ClipboardHistorySensitiveText.transientPasteboardTypes.sorted()

    /// Whether a drag carrying `typeIdentifiers` may land on a history surface.
    static func admitsDrop(_ typeIdentifiers: [String]) -> Bool {
        guard !typeIdentifiers.contains(where: refusingTypeIdentifiers.contains) else { return false }
        let types = typeIdentifiers.compactMap { UTType($0) }
        return types.contains { type in dropTypes.contains { type.conforms(to: $0) } }
    }

    /// The same answer while the drag is still over the target. SwiftUI hands
    /// out a drop's providers in `performDrop` alone, so validation can only
    /// ask whether any item conforms; `performDrop` then checks the
    /// identifiers themselves before anything loads.
    static func admitsDrop(hasItemsConforming: ([UTType]) -> Bool) -> Bool {
        !hasItemsConforming(refusingTypeIdentifiers.map { UTType(importedAs: $0) }) && hasItemsConforming(dropTypes)
    }

    static let dropTypes: [UTType] = [.fileURL, .image, .url, .plainText]
}
