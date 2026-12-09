// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Combine
import Foundation

/// The clipboard tags, kept in `ClipboardLibrary.json` beside the history.
/// The file is small and changes only on a tag edit, so it is written at
/// once, atomically, on the main thread.
final class ClipboardTagStore: ObservableObject {
    static let shared = ClipboardTagStore(
        url: PrivateFileStore.containerURL?.appendingPathComponent(fileName))

    static let fileName = "ClipboardLibrary.json"
    /// Prefix of the name an undecodable library is set aside under, one file
    /// per occurrence, instead of being overwritten.
    static let unreadableFilePrefix = "ClipboardLibrary.unreadable-"

    enum Authority: Equatable {
        /// Tag edits are written to the library file.
        case authoritative
        /// A newer version wrote the file, or it could not be read this
        /// launch. Its tags show; nothing here writes over it.
        case readOnly
    }

    @Published private(set) var list: ClipboardTagList
    private(set) var authority: Authority
    private let url: URL?

    var tags: [ClipboardTag] { list.tags }
    func tag(_ id: UUID) -> ClipboardTag? { list.tag(id) }

    init(url: URL?) {
        self.url = url
        let loaded = Self.load(from: url)
        list = loaded.list
        authority = loaded.authority
    }

    // MARK: - Reading

    private static func load(from url: URL?) -> (list: ClipboardTagList, authority: Authority) {
        guard let url, FileManager.default.fileExists(atPath: url.path) else { return (ClipboardTagList(), .authoritative) }
        // There but unreadable (permissions, I/O): writing now would replace
        // tags this launch simply cannot see.
        guard let data = try? Data(contentsOf: url) else { return (ClipboardTagList(), .readOnly) }
        let version = ClipboardLibraryDocument.schemaVersion(of: data)
        let document = try? JSONDecoder().decode(ClipboardLibraryDocument.self, from: data)
        if let version, version > ClipboardLibraryDocument.currentSchemaVersion {
            return (ClipboardTagList(document?.tags ?? []), .readOnly)
        }
        guard let document else {
            // Atomic writes make this a damaged or foreign file. Keep it for
            // recovery and start over, so tagging keeps working.
            let stamp = Int(Date().timeIntervalSince1970)
            let aside = url.deletingLastPathComponent()
                .appendingPathComponent("\(unreadableFilePrefix)\(stamp)-\(UUID().uuidString.prefix(8)).json")
            guard (try? FileManager.default.moveItem(at: url, to: aside)) != nil else {
                return (ClipboardTagList(), .readOnly)
            }
            return (ClipboardTagList(), .authoritative)
        }
        return (ClipboardTagList(uniqueTags(document.tags)), .authoritative)
    }

    /// A hand-edited file could repeat an id or a name; the first one wins.
    private static func uniqueTags(_ tags: [ClipboardTag]) -> [ClipboardTag] {
        var list = ClipboardTagList()
        for tag in tags where list.tag(tag.id) == nil {
            if let created = try? list.creating(named: tag.name, color: tag.color, id: tag.id) {
                list = created.list
            }
        }
        return list.tags
    }

    /// Gives every tag id the history uses but the library lacks a visible
    /// tag of its own, named by `name` from 1 up. Taking the ids off instead
    /// would release every clip they keep to the item limit at launch, and a
    /// lost or damaged library file would then delete clips. The tags are
    /// written only where the store may write; otherwise they live for this
    /// launch, which is enough to see and untag what they keep.
    func adoptUnknownTags(in entries: [ClipboardHistoryEntry], name: (Int) -> String) {
        var known = list.ids
        var adopted = list
        var number = 1
        for id in entries.lazy.flatMap(\.tagIDs) where !known.contains(id) {
            adopted = Self.adopting(id, into: adopted, number: &number, name: name)
            known.insert(id)
        }
        guard adopted != list else { return }
        if authority != .authoritative || (try? commit(adopted)) == nil {
            list = adopted
        }
    }

    /// The first free numbered name; a name that cannot be a tag at all
    /// leaves the id unadopted rather than looping.
    private static func adopting(_ id: UUID, into list: ClipboardTagList, number: inout Int,
                                 name: (Int) -> String) -> ClipboardTagList {
        while true {
            defer { number += 1 }
            do {
                return try list.creating(named: name(number), color: .gray, id: id).list
            } catch ClipboardTagError.nameTaken {
                continue
            } catch {
                return list
            }
        }
    }

    // MARK: - Writing

    @discardableResult
    func create(named name: String) throws -> ClipboardTag {
        let created = try list.creating(named: name)
        try commit(created.list)
        return created.tag
    }

    func rename(_ id: UUID, to name: String) throws {
        try commit(try list.renaming(id, to: name))
    }

    func recolor(_ id: UUID, to color: ClipboardTagColor) throws {
        try commit(try list.recoloring(id, to: color))
    }

    func move(_ id: UUID, by offset: Int) throws {
        try commit(try list.moving(id, by: offset))
    }

    func delete(_ id: UUID) throws {
        try commit(try list.deleting(id))
    }

    /// Publishes `next` only once it is on disk, so a failed write never
    /// shows a tag that the next launch would not have.
    private func commit(_ next: ClipboardTagList) throws {
        guard authority == .authoritative else { throw ClipboardTagError.readOnly }
        guard next != list else { return }
        if let url {
            guard let data = try? JSONEncoder().encode(ClipboardLibraryDocument(tags: next.tags)),
                  PrivateFileStore.createDirectory(at: url.deletingLastPathComponent()),
                  PrivateFileStore.write(data, to: url)
            else { throw ClipboardTagError.saveFailed }
        }
        list = next
    }
}
