// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The fixed palette a tag picks from. A closed set keeps every tag legible
/// in light and dark mode and gives VoiceOver a name to read.
enum ClipboardTagColor: String, Codable, CaseIterable {
    case red, orange, yellow, green, teal, blue, purple, pink, gray

    var rgb: (red: Double, green: Double, blue: Double) {
        switch self {
        case .red: return (0.94, 0.27, 0.27)
        case .orange: return (0.97, 0.55, 0.16)
        case .yellow: return (0.95, 0.77, 0.06)
        case .green: return (0.20, 0.72, 0.36)
        case .teal: return (0.08, 0.68, 0.71)
        case .blue: return (0.23, 0.51, 0.96)
        case .purple: return (0.58, 0.36, 0.89)
        case .pink: return (0.93, 0.33, 0.62)
        case .gray: return (0.56, 0.58, 0.61)
        }
    }
}

struct ClipboardTag: Codable, Equatable, Identifiable {
    let id: UUID
    var name: String
    var color: ClipboardTagColor

    init(id: UUID = UUID(), name: String, color: ClipboardTagColor) {
        self.id = id
        self.name = name
        self.color = color
    }

    private enum CodingKeys: String, CodingKey { case id, name, color }

    /// A color a newer version added reads as gray instead of losing the tag.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        color = (try? container.decode(String.self, forKey: .color)).flatMap(ClipboardTagColor.init(rawValue:)) ?? .gray
    }
}

enum ClipboardTagError: Error, Equatable {
    case emptyName
    case nameTaken(String)
    case unknownTag
    /// The library file belongs to a newer version; writing it would lose
    /// whatever that version stored.
    case readOnly
    case saveFailed
}

/// The ordered tag collection and its rules, as a value. Names are unique
/// regardless of case, so "Work" and "work" never sit side by side.
struct ClipboardTagList: Equatable {
    static let maxNameCharacters = 32

    private(set) var tags: [ClipboardTag]

    init(_ tags: [ClipboardTag] = []) {
        self.tags = tags
    }

    func tag(_ id: UUID) -> ClipboardTag? {
        tags.first { $0.id == id }
    }

    var ids: Set<UUID> { Set(tags.map(\.id)) }

    /// One trimmed line capped at `maxNameCharacters`; nil when nothing is left.
    static func normalizedName(_ raw: String) -> String? {
        let line = raw.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let capped = String(line.prefix(maxNameCharacters)).trimmingCharacters(in: .whitespaces)
        return capped.isEmpty ? nil : capped
    }

    /// The first palette color no tag uses yet, so new tags start apart.
    var nextColor: ClipboardTagColor {
        let used = Set(tags.map(\.color))
        let palette = ClipboardTagColor.allCases
        return palette.first { !used.contains($0) } ?? palette[tags.count % palette.count]
    }

    func creating(named raw: String, color: ClipboardTagColor? = nil,
                  id: UUID = UUID()) throws -> (list: ClipboardTagList, tag: ClipboardTag) {
        let name = try availableName(raw, excluding: nil)
        let tag = ClipboardTag(id: id, name: name, color: color ?? nextColor)
        return (ClipboardTagList(tags + [tag]), tag)
    }

    func renaming(_ id: UUID, to raw: String) throws -> ClipboardTagList {
        let name = try availableName(raw, excluding: id)
        return try updating(id) { $0.name = name }
    }

    func recoloring(_ id: UUID, to color: ClipboardTagColor) throws -> ClipboardTagList {
        try updating(id) { $0.color = color }
    }

    /// Moves a tag up (negative) or down the order; past either end it stops there.
    func moving(_ id: UUID, by offset: Int) throws -> ClipboardTagList {
        guard let from = tags.firstIndex(where: { $0.id == id }) else { throw ClipboardTagError.unknownTag }
        let to = min(max(from + offset, 0), tags.count - 1)
        var reordered = tags
        reordered.insert(reordered.remove(at: from), at: to)
        return ClipboardTagList(reordered)
    }

    func deleting(_ id: UUID) throws -> ClipboardTagList {
        guard tag(id) != nil else { throw ClipboardTagError.unknownTag }
        return ClipboardTagList(tags.filter { $0.id != id })
    }

    private func updating(_ id: UUID, _ change: (inout ClipboardTag) -> Void) throws -> ClipboardTagList {
        guard let index = tags.firstIndex(where: { $0.id == id }) else { throw ClipboardTagError.unknownTag }
        var updated = tags
        change(&updated[index])
        return ClipboardTagList(updated)
    }

    private func availableName(_ raw: String, excluding id: UUID?) throws -> String {
        guard let name = Self.normalizedName(raw) else { throw ClipboardTagError.emptyName }
        let folded = Self.folded(name)
        if tags.contains(where: { $0.id != id && Self.folded($0.name) == folded }) {
            throw ClipboardTagError.nameTaken(name)
        }
        return name
    }

    private static func folded(_ name: String) -> String {
        name.folding(options: [.caseInsensitive, .widthInsensitive], locale: nil)
    }
}

/// What `ClipboardLibrary.json` holds. The history file stays a plain array
/// so an older Vorssaint still reads it; the schema version lives here.
struct ClipboardLibraryDocument: Codable, Equatable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var tags: [ClipboardTag]

    init(tags: [ClipboardTag]) {
        schemaVersion = Self.currentSchemaVersion
        self.tags = tags
    }

    private struct VersionProbe: Decodable { let schemaVersion: Int }

    /// The schema version alone, readable even when the rest of a newer
    /// document is not.
    static func schemaVersion(of data: Data) -> Int? {
        (try? JSONDecoder().decode(VersionProbe.self, from: data))?.schemaVersion
    }
}
