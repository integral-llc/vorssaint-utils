// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import UniformTypeIdentifiers

/// Reads a drop's providers off the main thread, then hands what they held
/// back on the main thread.
enum ClipboardDropLoader {
    /// True when the drop is taken up; `deliver` gets what loaded on the main
    /// queue once every item has. The advertised identifiers decide first, so
    /// nothing of a drop marked secret or throwaway is ever read.
    static func accept(_ providers: [NSItemProvider],
                       deliver: @escaping (ClipboardDragBridge.Dropped) -> Void) -> Bool {
        let types = providers.flatMap(\.registeredTypeIdentifiers)
        guard !providers.isEmpty, ClipboardDragBridge.admitsDrop(types) else { return false }
        let collector = Collector(typeIdentifiers: types)
        let group = DispatchGroup()
        for (index, provider) in providers.enumerated() { collector.load(provider, at: index, in: group) }
        group.notify(queue: .main) { deliver(collector.dropped) }
        return true
    }

    private final class Collector {
        private let lock = NSLock()
        private var value: ClipboardDragBridge.Dropped
        /// Keyed by the item's place in the drop: the loads finish in any
        /// order, and the clip keeps the order things were dragged in.
        private var files: [Int: URL] = [:]
        private var links: [Int: URL] = [:]
        private var texts: [Int: String] = [:]

        init(typeIdentifiers: [String]) {
            value = ClipboardDragBridge.Dropped(typeIdentifiers: typeIdentifiers)
        }

        var dropped: ClipboardDragBridge.Dropped {
            lock.lock(); defer { lock.unlock() }
            var result = value
            result.fileURLs = files.sorted { $0.key < $1.key }.map(\.value)
            for index in Set(links.keys).union(texts.keys).sorted() where files[index] == nil {
                guard let link = links[index] else {
                    if let text = texts[index] { result.texts.append(text) }
                    continue
                }
                result.webURLs.append(link)
                // A link that is not a web link is kept as text, as a copy of
                // it is: its item's own string when it has one, else the URL's.
                if !ClipboardDragBridge.isWebURL(link) { result.texts.append(texts[index] ?? link.absoluteString) }
            }
            return result
        }

        private func update(_ change: (inout ClipboardDragBridge.Dropped) -> Void) {
            lock.lock(); defer { lock.unlock() }
            change(&value)
        }

        func load(_ provider: NSItemProvider, at index: Int, in group: DispatchGroup) {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                group.enter()
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) { [self] item, _ in
                    defer { group.leave() }
                    guard let url = Self.fileURL(from: item) else {
                        update { $0.unreadableFiles += 1 }
                        return
                    }
                    lock.lock(); files[index] = url; lock.unlock()
                }
                return
            }
            // A spreadsheet's cells carry a picture of themselves; read both,
            // so the cells decide as they do for a copy.
            if provider.hasItemConformingToTypeIdentifier(UTType.tabSeparatedText.identifier) {
                loadCells(provider, in: group)
            }
            if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                loadImage(provider, in: group)
            } else if provider.canLoadObject(ofClass: URL.self) {
                loadLink(provider, at: index, in: group)
            } else if provider.canLoadObject(ofClass: String.self) {
                loadText(provider, at: index, in: group)
            }
        }

        private func loadCells(_ provider: NSItemProvider, in group: DispatchGroup) {
            let utf8 = provider.hasItemConformingToTypeIdentifier(UTType.utf8TabSeparatedText.identifier)
            let identifier = (utf8 ? UTType.utf8TabSeparatedText : UTType.tabSeparatedText).identifier
            group.enter()
            _ = provider.loadDataRepresentation(forTypeIdentifier: identifier) { [self] data, _ in
                defer { group.leave() }
                guard let cells = data.flatMap({ String(data: $0, encoding: .utf8) }),
                      cells.rangeOfCharacter(from: .whitespacesAndNewlines.inverted) != nil else { return }
                update { $0.cellText = cells }
            }
        }

        private func loadText(_ provider: NSItemProvider, at index: Int, in group: DispatchGroup) {
            group.enter()
            _ = provider.loadObject(ofClass: String.self) { [self] text, _ in
                defer { group.leave() }
                guard let text else { return }
                lock.lock(); texts[index] = text; lock.unlock()
            }
        }

        /// The item's text is asked for beside its URL, not once the URL is
        /// in: another app's drop can only be read while `performDrop` runs.
        private func loadLink(_ provider: NSItemProvider, at index: Int, in group: DispatchGroup) {
            group.enter()
            _ = provider.loadObject(ofClass: URL.self) { [self] url, _ in
                defer { group.leave() }
                guard let url else { return }
                lock.lock(); defer { lock.unlock() }
                // A file can come as a plain link; it is still one of the
                // drop's files, in its place, as a copy reads it.
                if url.isFileURL { files[index] = url } else { links[index] = url }
            }
            if provider.canLoadObject(ofClass: String.self) { loadText(provider, at: index, in: group) }
        }

        private func loadImage(_ provider: NSItemProvider, in group: DispatchGroup) {
            let isPNG = provider.hasItemConformingToTypeIdentifier(UTType.png.identifier)
            let identifier = isPNG ? UTType.png.identifier : UTType.image.identifier
            group.enter()
            _ = provider.loadDataRepresentation(forTypeIdentifier: identifier) { [self] data, _ in
                defer { group.leave() }
                guard let data else { return }
                update { if isPNG { $0.pngData = data } else { $0.otherImageData = data } }
            }
        }

        private static func fileURL(from item: NSSecureCoding?) -> URL? {
            if let url = item as? URL { return url }
            if let data = item as? Data { return URL(dataRepresentation: data, relativeTo: nil) }
            return nil
        }
    }
}
