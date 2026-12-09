// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The clipboard library: clip titles and tags, the kept rule they share with
/// pins, the listing every surface takes from the query, and a history saved
/// by an earlier version loading unchanged.
enum ClipboardLibraryTests {
    static func run(_ suite: TestSuite) {
        migration(suite)
        keptRule(suite)
        query(suite)
        counts(suite)
        tagList(suite)
        editing(suite)
        store(suite)
        strings(suite)
    }

    private static let now = Date(timeIntervalSince1970: 1_800_000_000)

    private static func entry(_ text: String, minutesAgo: Double = 0, pinned: Bool = false,
                              tags: [UUID] = [], source: String? = nil) -> ClipboardHistoryEntry {
        var entry = ClipboardHistoryEntry(text: text, copiedAt: now.addingTimeInterval(-minutesAgo * 60),
                                          pinnedAt: pinned ? now : nil)
        entry.tagIDs = tags
        entry.sourceBundleID = source
        return entry
    }

    // MARK: - Migration

    private static func migration(_ suite: TestSuite) {
        let legacy = """
        [{"id":"7B0E6D46-2C11-4C55-9A57-3D4AB0F6B001","text":"pinned","copiedAt":800000000,\
        "pinnedAt":800000100,"kind":"text","filePaths":[],"note":"signature","sourceBundleID":"com.apple.mail"},
        {"id":"7B0E6D46-2C11-4C55-9A57-3D4AB0F6B002","text":"","copiedAt":800000200,"kind":"files",\
        "filePaths":["/tmp/a.txt"]},
        {"text":"oldest format, no id"}]
        """
        guard let decoded = try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: Data(legacy.utf8)) else {
            suite.expect(false, "a history in today's format decodes")
            return
        }
        suite.expect(decoded.count == 3, "every clip of an old history loads")
        suite.expect(decoded[0].isPinned && decoded[0].note == "signature"
                     && decoded[0].sourceBundleID == "com.apple.mail" && decoded[0].text == "pinned",
                     "pins, notes and source apps survive the upgrade")
        suite.expect(decoded[1].kind == .files && decoded[1].filePaths == ["/tmp/a.txt"], "file clips survive")
        suite.expect(decoded.allSatisfy { $0.title == nil && $0.tagIDs.isEmpty && $0.useCount == 0 },
                     "library fields read as absent from an old file")
        suite.expect(decoded.allSatisfy { $0.firstCopiedAt == $0.copiedAt },
                     "a clip from an old file takes its copy date as its first copy date when read")

        let reencoded = (try? JSONEncoder().encode(decoded)).map { String(decoding: $0, as: UTF8.self) } ?? ""
        suite.expect(!reencoded.contains("tagIDs") && !reencoded.contains("useCount") && !reencoded.contains("title"),
                     "an untouched clip saves without library keys, as an older version wrote it")
        let roundTrip = (try? JSONEncoder().encode(decoded))
            .flatMap { try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: $0) }
        suite.expect(roundTrip == decoded, "an old history saves back and reloads identical")

        var library = decoded[0]
        library.title = "Mail signature"
        library.tagIDs = [UUID(), UUID()]
        library.useCount = 3
        library.firstCopiedAt = now
        let saved = (try? JSONEncoder().encode([library]))
            .flatMap { try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: $0) }
        suite.expect(saved == [library], "titles, tags, use counts and first copy dates round-trip")
        let emptied = (try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: Data("""
            [{"text":"x","tagIDs":[],"useCount":-4}]
            """.utf8)))?.first
        suite.expect(emptied?.tagIDs.isEmpty == true && emptied?.useCount == 0 && emptied?.isKept == false,
                     "an empty tag list or a bogus count does not make a clip kept")
        let malformed = try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: Data(#"""
            [{"text":"a","tagIDs":"oops","title":7,"useCount":"many","firstCopiedAt":"soon"},{"text":"b"}]
            """#.utf8))
        suite.expect(malformed?.map(\.text) == ["a", "b"] && malformed?.first?.isKept == false,
                     "a malformed library field reads as absent instead of emptying the whole history")
        partlyDamagedTags(suite)
        firstCopiedSurvivesReuse(suite)
        reuseNearByteLimit(suite)
        firstUseNearByteLimit(suite)
    }

    /// One bad id among a clip's tags: the valid ones still keep an expired
    /// clip through the launch trim and the save after it.
    /// Reusing, unpinning or untagging a clip moves its copy date; First
    /// Copied must not move with it, for clips from before the field existed
    /// as much as for new ones.
    private static func firstCopiedSurvivesReuse(_ suite: TestSuite) {
        let legacy = #"[{"id":"6F0C1B7A-1C2D-4E5F-8A9B-000000000003","text":"newest","copiedAt":3000},{"id":"6F0C1B7A-1C2D-4E5F-8A9B-000000000002","text":"middle","copiedAt":2000},{"id":"6F0C1B7A-1C2D-4E5F-8A9B-000000000001","text":"oldest","copiedAt":1000}]"#
        guard let decoded = try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: Data(legacy.utf8)) else {
            suite.expect(false, "an old history without first copy dates decodes")
            return
        }
        let firstCopied = { (entries: [ClipboardHistoryEntry]) in
            ClipboardLibraryQuery.sorted(entries, by: .firstCopied).map(\.text)
        }
        suite.expect(firstCopied(decoded) == ["oldest", "middle", "newest"], "First Copied orders an old history")

        let service = ClipboardPreviewContract.Service()
        service.setEntries(decoded)
        service.copy(decoded[2]) { _ in }
        service.pendingWrite?(true)
        let reused = service.entries.first { $0.text == "oldest" }
        suite.expect(reused.map { $0.copiedAt > Date(timeIntervalSinceReferenceDate: 3000) } == true
                     && reused?.firstCopiedAt == Date(timeIntervalSinceReferenceDate: 1000),
                     "reusing an old clip moves its copy date but not its first copy date")
        suite.expect(firstCopied(service.entries) == ["oldest", "middle", "newest"],
                     "a reused old clip keeps its place in First Copied")
        let reloaded = (try? JSONEncoder().encode(service.entries))
            .flatMap { try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: $0) } ?? []
        suite.expect(firstCopied(reloaded) == ["oldest", "middle", "newest"],
                     "and keeps it after saving and reading the history again")

        let copiedAt = Date(timeIntervalSinceReferenceDate: 5000)
        let fresh = ClipboardHistoryEntry(text: "new", copiedAt: copiedAt, pinnedAt: copiedAt)
        let later = Date(timeIntervalSinceReferenceDate: 9000)
        suite.expect(fresh.firstCopiedAt == copiedAt
                     && ClipboardHistoryEditing.unpinned(fresh, now: later).firstCopiedAt == copiedAt
                     && fresh.recopied(at: later).firstCopiedAt == copiedAt,
                     "a new clip starts with its first copy date, and unpinning or copying it again keeps it")
    }

    /// Kept clips that fill the saved file almost to the byte: recording a
    /// reused clip's first copy date must not push one of them out.
    private static func reuseNearByteLimit(_ suite: TestSuite) {
        let copiedAt = Date().addingTimeInterval(-600)
        let earlier = copiedAt.addingTimeInterval(-86_400)
        // Uses already counted, so the reuse's new count takes no new key and
        // only the first copy record can grow the file.
        let kept = (0..<3).map { index -> ClipboardHistoryEntry in
            var clip = ClipboardHistoryEntry(text: String(repeating: "kept \(index) ", count: 30),
                                             copiedAt: copiedAt, pinnedAt: copiedAt)
            clip.useCount = 5
            if index == 2 { clip.firstCopiedAt = earlier }
            return clip
        }
        let byteLimit = nearlyFullLimit(for: kept)
        let service = ClipboardPreviewContract.Service()
        service.encodedHistoryByteLimit = byteLimit
        service.setEntries(kept + [ClipboardHistoryEntry(text: "recent")])

        service.copy(kept[0]) { _ in }
        service.pendingWrite?(true)
        let reused = service.entries.first { $0.id == kept[0].id }
        suite.expect(ClipboardHistoryEditing.keptEntriesFit(service.entries, byteLimit: byteLimit),
                     "reusing a pinned clip near the file's limit leaves every kept clip room to be saved")
        suite.expect(reused.map { $0.copiedAt > copiedAt && $0.useCount == 6 } == true,
                     "the reuse still counts: the clip moves up and its use is counted")
        suite.expect(reused?.firstCopiedAt == reused?.copiedAt,
                     "only the first copy date goes unrecorded when recording it would not fit")

        service.copy(kept[2]) { _ in }
        service.pendingWrite?(true)
        suite.expect(service.entries.first { $0.id == kept[2].id }?.firstCopiedAt == earlier
                     && ClipboardHistoryEditing.keptEntriesFit(service.entries, byteLimit: byteLimit),
                     "a first copy date already recorded is kept, since keeping it costs no room")

        let roomy = ClipboardPreviewContract.Service()
        roomy.setEntries(kept)
        roomy.copy(kept[1]) { _ in }
        roomy.pendingWrite?(true)
        suite.expect(roomy.entries.first { $0.id == kept[1].id }?.firstCopiedAt == copiedAt,
                     "with room to spare the reuse records the first copy date")
    }

    /// A file limit the kept clips fill to within a few bytes: room for a
    /// copy date a digit or two longer, not for a whole new key.
    static func nearlyFullLimit(for kept: [ClipboardHistoryEntry]) -> Int {
        var low = 2, high = 1_000_000
        while low < high {
            let middle = (low + high) / 2
            if ClipboardHistoryEditing.keptEntriesFit(kept, byteLimit: middle) { high = middle } else { low = middle + 1 }
        }
        return low + 10
    }

    /// A clip's first counted use adds a key to its record, like a first
    /// copy date does; the reuse gives up the count before the date.
    private static func firstUseNearByteLimit(_ suite: TestSuite) {
        let copiedAt = Date().addingTimeInterval(-600)
        let earlier = copiedAt.addingTimeInterval(-86_400)
        func pinnedClips(recordingFirstCopy: Bool) -> [ClipboardHistoryEntry] {
            (0..<3).map { index in
                var clip = ClipboardHistoryEntry(text: String(repeating: "pinned \(index) ", count: 30),
                                                 copiedAt: copiedAt, pinnedAt: copiedAt)
                if recordingFirstCopy { clip.firstCopiedAt = earlier }
                return clip
            }
        }
        func reuseFirst(of kept: [ClipboardHistoryEntry], byteLimit: Int?) -> (ClipboardHistoryEntry?, Bool) {
            let service = ClipboardPreviewContract.Service()
            if let byteLimit { service.encodedHistoryByteLimit = byteLimit }
            service.setEntries(kept)
            service.copy(kept[0]) { _ in }
            service.pendingWrite?(true)
            let fits = ClipboardHistoryEditing.keptEntriesFit(service.entries,
                                                              byteLimit: byteLimit ?? service.encodedHistoryByteLimit)
            return (service.entries.first { $0.id == kept[0].id }, fits)
        }

        let dated = pinnedClips(recordingFirstCopy: true)
        let (counted, countedFits) = reuseFirst(of: dated, byteLimit: nearlyFullLimit(for: dated))
        suite.expect(countedFits, "a first counted use near the file's limit leaves every kept clip room to be saved")
        suite.expect(counted.map { $0.useCount == 0 && $0.firstCopiedAt == earlier && $0.copiedAt > copiedAt } == true,
                     "the use goes uncounted, the recorded first copy date stays, and the clip still moves up")

        let undated = pinnedClips(recordingFirstCopy: false)
        let (bare, bareFits) = reuseFirst(of: undated, byteLimit: nearlyFullLimit(for: undated))
        suite.expect(bareFits && bare.map { $0.useCount == 0 && $0.firstCopiedAt == $0.copiedAt } == true,
                     "when neither the count nor the date fits, the reuse records neither")

        let (roomy, _) = reuseFirst(of: undated, byteLimit: nil)
        suite.expect(roomy.map { $0.useCount == 1 && $0.firstCopiedAt == copiedAt } == true,
                     "with room to spare the reuse records both")
    }

    private static func partlyDamagedTags(_ suite: TestSuite) {
        let valid = UUID()
        let expired = Date().addingTimeInterval(-400 * 86_400).timeIntervalSinceReferenceDate
        let json = #"[{"text":"expired, tagged","copiedAt":\#(expired),"tagIDs":["\#(valid.uuidString)","not-a-uuid",42]},"#
            + #"{"text":"expired, untagged","copiedAt":\#(expired)}]"#
        guard let loaded = try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: Data(json.utf8)) else {
            suite.expect(false, "a clip with a damaged tag id still loads")
            return
        }
        suite.expect(loaded.count == 2 && loaded[0].tagIDs == [valid] && loaded[0].isKept,
                     "a damaged tag id is dropped and the valid ones keep the clip kept")

        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("vorssaint-clipboard-damaged-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = ClipboardTagStore(url: directory.appendingPathComponent(ClipboardTagStore.fileName))
        store.adoptUnknownTags(in: loaded) { "Recovered \($0)" }
        let launched = ClipboardHistoryEditing.retainedEntries(loaded, recentLimit: 50, retentionDays: 30)
        suite.expect(launched.map(\.text) == ["expired, tagged"] && store.tag(valid) != nil,
                     "the launch trim removes the expired untagged clip and keeps the tagged one")

        let saved = ClipboardHistoryEditing.encodedHistory(launched)
        let reloaded = saved.flatMap { try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: $0.data) }
        suite.expect(reloaded?.map(\.id) == [loaded[0].id] && reloaded?.first?.tagIDs == [valid],
                     "after the save the clip comes back with its valid tag")
    }

    // MARK: - Kept rule

    private static func keptRule(_ suite: TestSuite) {
        let tag = UUID()
        var titled = entry("body", minutesAgo: 60, tags: [tag])
        titled.title = "Weekly report"
        titled.note = "reminder"
        titled.useCount = 2
        let again = titled.recopied(at: now)
        suite.expect(again.title == "Weekly report" && again.tagIDs == [tag] && again.note == "reminder"
                     && again.useCount == 2 && again.id == titled.id,
                     "copying a clip again keeps its title, tags, note and use count")
        suite.expect(again.copiedAt == now && again.firstCopiedAt == titled.copiedAt,
                     "a re-copy moves the copy date and fixes the first copy date")
        suite.expect(again.recopied(at: now.addingTimeInterval(60)).firstCopiedAt == titled.copiedAt,
                     "the first copy date never moves again")
        suite.expect(titled.searchableText(imageLabel: "Image").contains("Weekly report"),
                     "search reads the title")

        let tagged = entry("tagged", minutesAgo: 600, tags: [tag])
        let pinned = entry("pinned", minutesAgo: 900, pinned: true)
        let history = [pinned, entry("new", minutesAgo: 1), tagged, entry("old", minutesAgo: 700)]
        let retained = ClipboardHistoryEditing.retainedEntries(history, recentLimit: 1, retentionDays: 0, now: now)
        suite.expect(retained.map(\.text) == ["pinned", "new", "tagged"],
                     "a tagged clip is outside the item limit and keeps its place in the list")
        let aged = ClipboardHistoryEditing.retainedEntries(
            history.map { var old = $0; old.copiedAt = now.addingTimeInterval(-10 * 86_400); return old },
            recentLimit: 0, retentionDays: 1, now: now)
        suite.expect(aged.map(\.text) == ["pinned", "tagged"], "a tagged clip never expires")
        suite.expect(ClipboardHistoryEditing.preservesKeptEntries(from: history, in: retained)
                     && !ClipboardHistoryEditing.preservesKeptEntries(from: history, in: [pinned]),
                     "losing a tagged clip counts as losing a kept one")

        let big = String(repeating: "x", count: 400)
        let crowded = [entry(big + "recent", minutesAgo: 1), entry(big + "tagged", minutesAgo: 2, tags: [tag])]
        let single = (try? JSONEncoder().encode(crowded[1]))?.count ?? 0
        let encoded = ClipboardHistoryEditing.encodedHistory(crowded, byteLimit: single + 2)
        suite.expect(encoded?.entries.map(\.id) == [crowded[1].id],
                     "a full file keeps the tagged clip over a newer recent one")
        let roomy = ClipboardHistoryEditing.encodedHistory(crowded, byteLimit: 10_000)
        let reloaded = roomy.flatMap { try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: $0.data) }
        suite.expect(roomy?.entries == crowded && reloaded == crowded,
                     "the file lists clips in the history's order, so a tagged clip reloads in place")
        suite.expect(!ClipboardHistoryEditing.keptEntriesFit(crowded, byteLimit: single)
                     && ClipboardHistoryEditing.keptEntriesFit(crowded, byteLimit: single + 2),
                     "the room check counts tagged clips as kept")
    }

    // MARK: - Query

    private static func query(_ suite: TestSuite) {
        let work = UUID(), home = UUID()
        var titled = entry("zebra notes", minutesAgo: 5, tags: [work], source: "com.apple.Notes")
        titled.title = "Alpha plan"
        titled.useCount = 7
        titled.firstCopiedAt = now.addingTimeInterval(-9_000)
        var image = ClipboardHistoryEntry(text: "", copiedAt: now.addingTimeInterval(-600), kind: .image,
                                          imageFile: "a.png", imageHash: "h", imageWidth: 4, imageHeight: 3)
        image.sourceBundleID = "com.apple.Safari"
        image.useCount = 2
        let picture = ClipboardHistoryEntry(text: "", copiedAt: now.addingTimeInterval(-700), kind: .files,
                                            filePaths: ["/tmp/shot.PNG"])
        let document = ClipboardHistoryEntry(text: "", copiedAt: now.addingTimeInterval(-800), kind: .files,
                                             filePaths: ["/tmp/report.pdf"])
        let pinned = entry("https://example.com/pinned", minutesAgo: 30, pinned: true, tags: [home],
                           source: "com.apple.Safari")
        let history = [pinned, entry("#ff0000", minutesAgo: 1, source: "com.apple.Safari"),
                       entry("https://example.com", minutesAgo: 2), titled, image, picture, document,
                       entry("beta text", minutesAgo: 20, tags: [work, home])]

        let plain = ClipboardLibraryQuery.result(searched: history, isSearching: false)
        suite.expect(plain.isSectioned && plain.pinned == [pinned] && plain.entries == history,
                     "with no search, filter or sort the listing is the history as it always was")
        let ranked = Array(history.reversed())
        let search = ClipboardLibraryQuery.result(searched: ranked, isSearching: true)
        suite.expect(!search.isSectioned && search.entries == ranked,
                     "a plain search keeps its relevance order with no pinned section")

        func texts(_ filter: ClipboardLibraryFilter) -> [UUID] {
            ClipboardLibraryQuery.result(searched: history, isSearching: false, filter: filter).entries.map(\.id)
        }
        suite.expect(texts(.category(.color)) == [history[1].id], "Colors lists color values only")
        suite.expect(texts(.category(.link)) == [pinned.id, history[2].id], "Links lists web addresses")
        suite.expect(texts(.category(.text)) == [titled.id, history[7].id], "Text excludes links and colors")
        suite.expect(texts(.category(.image)) == [image.id, picture.id],
                     "Images includes a single copied picture file")
        suite.expect(texts(.category(.file)) == [document.id], "Files excludes pictures")
        suite.expect(texts(.tag(work)) == [titled.id, history[7].id], "a tag lists every clip carrying it")
        suite.expect(texts(.tag(home)) == [pinned.id, history[7].id], "a clip with two tags shows under both")
        suite.expect(texts(.app("com.apple.Safari")) == [pinned.id, history[1].id, image.id],
                     "an app lists what was copied from it, pinned first")
        suite.expect(texts(.pinned) == [pinned.id], "the pinned filter lists pinned clips")

        let searchedLinks = ClipboardLibraryQuery.result(searched: ranked, isSearching: true,
                                                         filter: .category(.link))
        suite.expect(searchedLinks.isSectioned && searchedLinks.entries.map(\.id) == [pinned.id, history[2].id],
                     "a filter combines with search, keeping the search order and pinned clips on top")

        func sorted(_ sort: ClipboardLibrarySort) -> ClipboardLibraryResult {
            ClipboardLibraryQuery.result(searched: history, isSearching: false, sort: sort)
        }
        let used = sorted(.mostUsed)
        suite.expect(used.pinned == [pinned] && used.others.prefix(2).map(\.id) == [titled.id, image.id],
                     "Most used orders by use count under the pinned section")
        suite.expect(used.others.dropFirst(2).map(\.id) == history.dropFirst().filter {
                         $0.id != titled.id && $0.id != image.id }.map(\.id),
                     "clips used equally keep the history's order")
        suite.expect(sorted(.firstCopied).others.first?.id == titled.id,
                     "First copied puts the oldest first copy first")
        let byTitle = sorted(.title).others.map(ClipboardLibraryQuery.titleKey(for:))
        suite.expect(ClipboardLibraryQuery.titleKey(for: titled) == "Alpha plan"
                     && (byTitle.firstIndex(of: "Alpha plan") ?? .max) < (byTitle.firstIndex(of: "beta text") ?? 0),
                     "Title A-Z sorts by the title, falling back to the clip's text")
        suite.expect(byTitle == byTitle.sorted { $0.localizedStandardCompare($1) == .orderedAscending },
                     "Title A-Z is ascending")

        let empty = ClipboardLibraryQuery.result(searched: [], isSearching: false, filter: .tag(work), sort: .title)
        suite.expect(empty.entries.isEmpty, "an empty history lists nothing under any filter")
        let many = (0..<10_000).map { entry("clip \($0)", minutesAgo: Double($0), tags: $0 % 3 == 0 ? [work] : []) }
        let started = ProcessInfo.processInfo.systemUptime
        let tagged = ClipboardLibraryQuery.result(searched: many, isSearching: false, filter: .tag(work), sort: .mostUsed)
        suite.expect(tagged.entries.count == 3_334, "a large history filters completely")
        suite.expect(ProcessInfo.processInfo.systemUptime - started < 2, "a 10 000 clip listing stays interactive")
    }

    private static func counts(_ suite: TestSuite) {
        let work = UUID()
        let history = [entry("a", pinned: true, tags: [work], source: "b.app"),
                       entry("https://x.com", source: "a.app"), entry("c", tags: [work, work], source: "a.app"),
                       entry("d", source: "b.app"), entry("e", source: "c.app"), entry("#fff")]
        let counts = ClipboardLibraryCounts(history)
        suite.expect(counts.total == 6 && counts.pinned == 1, "the sidebar counts clips and pins")
        suite.expect(counts.categories[.text] == 4 && counts.categories[.link] == 1 && counts.categories[.color] == 1
                     && counts.categories.values.reduce(0, +) == counts.total,
                     "each clip counts under exactly one type")
        suite.expect(counts.tags[work] == 2, "a tag counts each clip once")
        suite.expect(counts.apps.map(\.bundleID) == ["a.app", "b.app", "c.app"] && counts.apps.first?.count == 2,
                     "apps sort by clip count, ties by name")
        suite.expect(ClipboardLibraryCounts([]).total == 0 && ClipboardLibraryCounts([]).apps.isEmpty,
                     "an empty history counts nothing")
    }

    // MARK: - Tags

    private static func tagList(_ suite: TestSuite) {
        var list = ClipboardTagList()
        do {
            let personal = try list.creating(named: "  Personal \n")
            list = personal.list
            suite.expect(personal.tag.name == "Personal" && personal.tag.color == .red, "a tag trims its name")
            let project = try list.creating(named: "Project")
            list = project.list
            suite.expect(project.tag.color == .orange, "a new tag takes the next unused color")
            do {
                _ = try list.creating(named: "PERSONAL")
                suite.expect(false, "a name taken in another case is rejected")
            } catch {
                suite.expect(error as? ClipboardTagError == .nameTaken("PERSONAL"),
                             "a name taken in another case is rejected")
            }
            suite.expect((try? list.creating(named: " \n ")) == nil, "an empty name is rejected")
            list = try list.renaming(personal.tag.id, to: "personal")
            suite.expect(list.tag(personal.tag.id)?.name == "personal", "a tag can change the case of its own name")
            suite.expect((try? list.renaming(project.tag.id, to: "Personal")) == nil,
                         "renaming onto another tag's name is rejected")
            list = try list.recoloring(project.tag.id, to: .teal)
            suite.expect(list.tag(project.tag.id)?.color == .teal, "a tag changes color in one place")
            list = try list.moving(project.tag.id, by: -5)
            suite.expect(list.tags.map(\.id) == [project.tag.id, personal.tag.id], "moving past the top stops there")
            list = try list.deleting(project.tag.id)
            suite.expect(list.tags.map(\.id) == [personal.tag.id], "a deleted tag leaves the list")
            suite.expect((try? list.deleting(project.tag.id)) == nil, "deleting an unknown tag fails")
            suite.expect(String(repeating: "a", count: 50).count > ClipboardTagList.maxNameCharacters
                         && ClipboardTagList.normalizedName(String(repeating: "a", count: 50))?.count
                            == ClipboardTagList.maxNameCharacters, "names are capped")
        } catch {
            suite.expect(false, "tag list operations succeed: \(error)")
        }
        var full = ClipboardTagList()
        for index in 0..<ClipboardTagColor.allCases.count + 1 {
            full = (try? full.creating(named: "t\(index)").list) ?? full
        }
        suite.expect(full.tags.count == ClipboardTagColor.allCases.count + 1
                     && Set(full.tags.prefix(ClipboardTagColor.allCases.count).map(\.color)).count
                        == ClipboardTagColor.allCases.count,
                     "colors stay distinct until the palette runs out, then repeat")
    }

    private static func editing(_ suite: TestSuite) {
        let work = UUID(), home = UUID()
        let old = entry("old tagged", minutesAgo: 9_000, tags: [work])
        let history = [entry("pinned", pinned: true, tags: [work]), entry("new", minutesAgo: 1), old]

        let both = ClipboardLibraryEditing.settingTag(home, assigned: true, on: [old.id], in: history, now: now)
        suite.expect(both[2].tagIDs == [work, home] && both.map(\.id) == history.map(\.id),
                     "a clip takes a second tag and stays in place")
        let untagged = ClipboardLibraryEditing.settingTag(work, assigned: false, on: [old.id], in: history, now: now)
        suite.expect(untagged.map(\.text) == ["pinned", "old tagged", "new"] && untagged[1].copiedAt == now,
                     "a clip losing its last tag moves to the top of the recent ones, counted as used now")
        let trimmed = ClipboardHistoryEditing.retainedEntries(untagged, recentLimit: 1, retentionDays: 1, now: now)
        suite.expect(trimmed.contains { $0.id == old.id }, "so removing a tag never deletes the clip on the spot")

        let deleted = ClipboardLibraryEditing.removingTag(work, from: history)
        suite.expect(deleted.count == history.count && deleted.allSatisfy { !$0.tagIDs.contains(work) },
                     "deleting a tag takes it off every clip")
        suite.expect(deleted.map(\.id) == history.map(\.id) && zip(deleted, history).allSatisfy { $0.copiedAt == $1.copiedAt },
                     "deleting a tag moves no clip, so it never pushes newer clips past the limit")
        suite.expect(ClipboardLibraryEditing.removingTag(UUID(), from: history) == history,
                     "deleting a tag no clip carries changes nothing")

        let recent = (0..<3).map { entry("recent \($0)", minutesAgo: Double($0)) }
        let crowded = recent + (0..<4).map { entry("archive \($0)", minutesAgo: 9_000, tags: [work]) }
        let limits = { ClipboardHistoryEditing.retainedEntries($0, recentLimit: 3, retentionDays: 0, now: now) }
        var shown: [Int] = []
        let crowdedDeletion = ClipboardLibraryEditing.tagDeletion(work, in: crowded, retained: limits) {
            shown.append($0); return true
        }
        suite.expect(shown == [4], "the delete confirmation counts exactly the clips only the tag kept")
        suite.expect(crowdedDeletion.map { limits($0(crowded)) } == recent,
                     "and those are the only clips that leave, never the newer recent ones")
        _ = ClipboardLibraryEditing.tagDeletion(home, in: crowded, retained: limits) { shown.append($0); return true }
        suite.expect(shown.last == 0, "an unused tag costs nothing to delete")
        expiredLastTag(suite)

        let renamed = ClipboardLibraryEditing.settingTitle("Name", on: old.id, in: history)
        suite.expect(renamed[2].title == "Name" && ClipboardLibraryEditing.changedIDs(from: history, to: renamed)
                        == [old.id], "a title edit touches only its clip")
        suite.expect(ClipboardLibraryEditing.normalizedTitle(" a\nb ") == "a b"
                     && ClipboardLibraryEditing.normalizedTitle("  ") == nil
                     && ClipboardLibraryEditing.normalizedTitle(String(repeating: "t", count: 200))?.count
                        == ClipboardLibraryEditing.maxTitleCharacters, "titles are one trimmed, capped line")

        suite.expect(ClipboardLibraryEditing.keepsEdit([old.id], edited: renamed, in: renamed),
                     "an edit that keeps everything is accepted")
        suite.expect(!ClipboardLibraryEditing.keepsEdit([old.id], edited: renamed, in: Array(renamed.prefix(2))),
                     "an edit whose clip got trimmed away is refused")
        suite.expect(!ClipboardLibraryEditing.keepsEdit([], edited: history, in: Array(history.dropFirst())),
                     "an edit that would lose a kept clip is refused")
        suite.expect(ClipboardLibraryEditing.keepsEdit([], edited: deleted, in: [deleted[0], deleted[1]]),
                     "a confirmed tag deletion may let the limits take clips it no longer keeps")
    }

    /// An expired clip whose only tag is deleted: cancelling keeps it
    /// tagged, confirming removes exactly the clips the confirmation
    /// counted, as a relaunch reads the saved file.
    private static func expiredLastTag(_ suite: TestSuite) {
        let doomed = UUID(), other = UUID()
        let lastTag = entry("expired, only this tag", minutesAgo: 60 * 24 * 40, tags: [doomed])
        let twoTags = entry("expired, another tag too", minutesAgo: 60 * 24 * 40, tags: [doomed, other])
        let pinned = entry("expired, pinned", minutesAgo: 60 * 24 * 40, pinned: true, tags: [doomed])
        let fresh = entry("fresh", minutesAgo: 1)
        let history = [pinned, fresh, lastTag, twoTags]
        let limits = { ClipboardHistoryEditing.retainedEntries($0, recentLimit: 50, retentionDays: 30, now: now) }

        var asked: [Int] = []
        let declined = ClipboardLibraryEditing.tagDeletion(doomed, in: history, retained: limits) {
            asked.append($0); return false
        }
        suite.expect(asked == [1] && declined == nil,
                     "cancelling a tag deletion, after being told one clip would go, yields no edit")
        suite.expect(limits(history) == history && history[2].tagIDs == [doomed],
                     "so the expired clip keeps its tag and stays")

        var shown = -1
        guard let confirmed = ClipboardLibraryEditing.tagDeletion(doomed, in: history, retained: limits,
                                                                  confirm: { shown = $0; return true }) else {
            suite.expect(false, "confirming a tag deletion yields its edit")
            return
        }
        let landed = entry("copied while the confirmation was open")
        let kept = limits(confirmed([landed] + history))
        let relaunched = ClipboardHistoryEditing.encodedHistory(kept)
            .flatMap { try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: $0.data) } ?? []
        let missing = Set(history.map(\.id)).subtracting(relaunched.map(\.id))
        suite.expect(missing == [lastTag.id] && missing.count == shown,
                     "confirming removes exactly the clips the confirmation counted, as a relaunch sees it")
        suite.expect(relaunched.map(\.text) == ["copied while the confirmation was open", "expired, pinned", "fresh",
                                                "expired, another tag too"]
                     && relaunched.allSatisfy { !$0.tagIDs.contains(doomed) },
                     "pinned and otherwise tagged clips and a copy made meanwhile stay, none with the tag")
    }

    private static func store(_ suite: TestSuite) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("vorssaint-clipboard-library-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(ClipboardTagStore.fileName)

        let fresh = ClipboardTagStore(url: url)
        suite.expect(fresh.tags.isEmpty && fresh.authority == .authoritative, "no library file means no tags")
        let created = try? fresh.create(named: "Release 2")
        try? fresh.recolor(created?.id ?? UUID(), to: .blue)
        let reloaded = ClipboardTagStore(url: url)
        suite.expect(reloaded.tags.map(\.name) == ["Release 2"] && reloaded.tags.first?.color == .blue,
                     "tags persist across launches")
        let saved = (try? Data(contentsOf: url)).flatMap { ClipboardLibraryDocument.schemaVersion(of: $0) }
        suite.expect(saved == ClipboardLibraryDocument.currentSchemaVersion, "the library file carries its schema version")

        let known = created?.id ?? UUID()
        let dangling = UUID()
        let history = [entry("kept by a lost tag", minutesAgo: 9_000, tags: [dangling]),
                       entry("tagged", tags: [known, dangling])]
        let recoveredName: (Int) -> String = { "Recovered \($0)" }
        _ = try? reloaded.create(named: "Recovered 1")
        reloaded.adoptUnknownTags(in: history, name: recoveredName)
        let adopted = reloaded.tag(dangling)
        suite.expect(adopted?.name == "Recovered 2" && adopted?.color == .gray
                     && reloaded.tags.filter { $0.id == dangling }.count == 1,
                     "a tag id the library lost comes back once as a visible tag, under a free name")
        suite.expect(ClipboardTagStore(url: url).tag(dangling) != nil, "an adopted tag is saved")
        let lostLibrary = directory.appendingPathComponent("lost.json")
        let lostStore = ClipboardTagStore(url: lostLibrary)
        lostStore.adoptUnknownTags(in: history, name: recoveredName)
        let keptAfterLaunch = ClipboardHistoryEditing.retainedEntries(history, recentLimit: 0, retentionDays: 1, now: now)
        suite.expect(lostStore.tags.count == 2 && keptAfterLaunch == history,
                     "a missing library takes no tag off a clip, so a launch never trims tagged clips")
        let first = reloaded.tags
        reloaded.adoptUnknownTags(in: history, name: recoveredName)
        suite.expect(reloaded.tags == first, "adopting again changes nothing")
        let nameless = ClipboardTagStore(url: directory.appendingPathComponent("nameless.json"))
        nameless.adoptUnknownTags(in: history) { _ in " " }
        suite.expect(nameless.tags.isEmpty, "a name that cannot be a tag stops adoption instead of looping")

        try? Data("{not json".utf8).write(to: url)
        let recovered = ClipboardTagStore(url: url)
        let asideFiles = (try? FileManager.default.contentsOfDirectory(atPath: directory.path))?
            .filter { $0.hasPrefix(ClipboardTagStore.unreadableFilePrefix) } ?? []
        suite.expect(recovered.tags.isEmpty && recovered.authority == .authoritative && asideFiles.count == 1,
                     "an undecodable library is set aside and tagging starts over")
        try? Data("{still not json".utf8).write(to: url)
        _ = ClipboardTagStore(url: url)
        let secondAside = (try? FileManager.default.contentsOfDirectory(atPath: directory.path))?
            .filter { $0.hasPrefix(ClipboardTagStore.unreadableFilePrefix) } ?? []
        suite.expect(secondAside.count == 2, "a second damaged library never replaces the first set-aside copy")

        let blocked = directory.appendingPathComponent("blocked.json", isDirectory: true)
        try? FileManager.default.createDirectory(at: blocked, withIntermediateDirectories: true)
        let unreadable = ClipboardTagStore(url: blocked)
        unreadable.adoptUnknownTags(in: history, name: recoveredName)
        suite.expect(unreadable.authority == .readOnly && unreadable.tags.count == 2
                     && (try? unreadable.create(named: "x")) == nil,
                     "a library that exists but cannot be read is never written over, its clips stay tagged")

        let future = #"{"schemaVersion":99,"tags":[{"id":"\#(known.uuidString)","name":"Kept","color":"mauve"}]}"#
        try? Data(future.utf8).write(to: url)
        let newer = ClipboardTagStore(url: url)
        suite.expect(newer.authority == .readOnly && newer.tags.first?.color == .gray,
                     "a newer version's library shows its tags, unknown colors as gray")
        newer.adoptUnknownTags(in: history, name: recoveredName)
        suite.expect(newer.tag(dangling) != nil, "a newer library shows tags it lacks for this launch only")
        do {
            try newer.create(named: "Mine")
            suite.expect(false, "a newer version's library is never written")
        } catch {
            suite.expect(error as? ClipboardTagError == .readOnly, "a newer version's library is never written")
        }
        suite.expect((try? String(contentsOf: url, encoding: .utf8)) == future, "the newer file is left untouched")
    }

    private static func strings(_ suite: TestSuite) {
        for language in AppLanguage.allCases {
            let text = FeatureStrings.clipboardLibrary(language)
            let names = ClipboardTagColor.allCases.map(text.colorName)
            suite.expect(Set(names).count == names.count && names.allSatisfy { !$0.isEmpty },
                         "every tag color has its own name in \(language)")
            suite.expect(text.tagNameTakenFormat.contains("%@") && text.deleteTagTitleFormat.contains("%@")
                         && text.tagsAccessibilityFormat.contains("%@"),
                         "library formats keep their argument in \(language)")
        }
    }
}
