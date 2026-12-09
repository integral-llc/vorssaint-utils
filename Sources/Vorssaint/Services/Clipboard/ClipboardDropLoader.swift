// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import UniformTypeIdentifiers

/// Reads a drop's providers into the representations a copy is read from.
/// History then puts them on a private pasteboard and reads that exactly as it
/// reads a copy, so the drop path keeps no capture rules of its own.
enum ClipboardDropLoader {
    /// One dragged item: what it offered of the kinds history reads, in the
    /// order its app registered them.
    struct Item: Equatable {
        struct Representation: Equatable {
            let type: String
            let data: Data
        }

        var representations: [Representation]
    }

    /// The kinds a copy is read from. Everything else an item offers is left
    /// unread.
    private static let readTypes: [UTType] = [.url, .text, .image]

    /// True when the drop is taken up. `deliver` gets the items on the main
    /// queue once every load is in, or nil when any representation history
    /// reads could not be loaded: a drop judged on part of what it carries
    /// could keep what its missing part would have refused. The advertised
    /// identifiers decide first, so nothing of a drop marked secret or
    /// throwaway is ever read.
    static func accept(_ providers: [NSItemProvider], deliver: @escaping ([Item]?) -> Void) -> Bool {
        let types = providers.flatMap(\.registeredTypeIdentifiers)
        guard !providers.isEmpty, ClipboardDragBridge.admitsDrop(types) else { return false }
        let readable = providers.map(readableTypes(of:))
        let collector = Collector(readable)
        let group = DispatchGroup()
        // Every load starts here, while performDrop runs: another app's drop
        // can only be read until it returns.
        for (index, provider) in providers.enumerated() {
            for (slot, type) in readable[index].enumerated() {
                collector.load(type, from: provider, into: (index, slot), in: group)
            }
        }
        group.notify(queue: .main) { deliver(collector.items) }
        return true
    }

    private static func readableTypes(of provider: NSItemProvider) -> [String] {
        provider.registeredTypeIdentifiers.filter { identifier in
            guard let type = UTType(identifier) else { return false }
            return readTypes.contains { type.conforms(to: $0) }
        }
    }

    /// Whether any item is a file, as a copy's reader would see it.
    static func carriesFiles(_ items: [Item]) -> Bool {
        items.contains { normalized($0, convertedPNG: { _ in nil }).representations
            .contains { $0.type == UTType.fileURL.identifier } }
    }

    /// A private pasteboard holding `items`, one pasteboard item each, for the
    /// caller to read and release. `convertedPNG` turns a picture offered in
    /// neither PNG nor TIFF, which a copy's reader skips, into PNG.
    static func pasteboard(holding items: [Item], convertedPNG: (Data) -> Data?) -> NSPasteboard {
        let pasteboard = NSPasteboard.withUniqueName()
        pasteboard.clearContents()
        pasteboard.writeObjects(items.map { pasteboardItem(normalized($0, convertedPNG: convertedPNG)) })
        return pasteboard
    }

    private static func pasteboardItem(_ item: Item) -> NSPasteboardItem {
        let pasteboardItem = NSPasteboardItem()
        for representation in item.representations {
            pasteboardItem.setData(representation.data, forType: NSPasteboard.PasteboardType(representation.type))
        }
        return pasteboardItem
    }

    /// Fills in what a copy's reader looks for but the item offered under
    /// another name: a file given only as a plain link, a picture in a format
    /// other than PNG or TIFF.
    static func normalized(_ item: Item, convertedPNG: (Data) -> Data?) -> Item {
        var result = item
        let types = Set(item.representations.map(\.type))
        if !types.contains(UTType.fileURL.identifier),
           let link = item.representations.first(where: { $0.type == UTType.url.identifier }),
           URL(dataRepresentation: link.data, relativeTo: nil)?.isFileURL == true {
            result.representations.append(.init(type: UTType.fileURL.identifier, data: link.data))
        }
        let bitmaps = [UTType.png.identifier, UTType.tiff.identifier]
        if bitmaps.allSatisfy({ !types.contains($0) }),
           let picture = item.representations.first(where: { UTType($0.type)?.conforms(to: .image) == true }),
           let png = convertedPNG(picture.data) {
            result.representations.append(.init(type: UTType.png.identifier, data: png))
        }
        return result
    }

    private final class Collector {
        private let lock = NSLock()
        /// One slot per representation, by item and then registration order:
        /// the loads finish in any order and the items keep the drag's.
        private var slots: [[Item.Representation?]]
        private var failed = false

        init(_ types: [[String]]) {
            slots = types.map { Array(repeating: nil, count: $0.count) }
        }

        var items: [Item]? {
            lock.lock(); defer { lock.unlock() }
            guard !failed else { return nil }
            return slots.map { Item(representations: $0.compactMap { $0 }) }
        }

        func load(_ type: String, from provider: NSItemProvider, into place: (item: Int, slot: Int),
                  in group: DispatchGroup) {
            group.enter()
            let store: (Data?) -> Void = { [self] data in
                defer { group.leave() }
                lock.lock(); defer { lock.unlock() }
                if let data { slots[place.item][place.slot] = .init(type: type, data: data) } else { failed = true }
            }
            // A file URL can come back as the URL object rather than its
            // bytes, so it is asked for as an item.
            if type == UTType.fileURL.identifier {
                provider.loadItem(forTypeIdentifier: type) { item, _ in
                    store(Self.fileURL(from: item).map { Data($0.absoluteString.utf8) })
                }
            } else {
                _ = provider.loadDataRepresentation(forTypeIdentifier: type) { data, _ in store(data) }
            }
        }

        private static func fileURL(from item: NSSecureCoding?) -> URL? {
            if let url = item as? URL { return url }
            if let data = item as? Data { return URL(dataRepresentation: data, relativeTo: nil) }
            return nil
        }
    }
}
