// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Carbon.HIToolbox

/// The list window's library: its remembered choices, the listing and
/// keyboard order they produce, the grid's arrow keys and the room the
/// sidebar takes.
enum ClipboardQuickLibraryTests {
    static func run(_ suite: TestSuite) {
        preferences(suite)
        listing(suite)
        vanishedFilters(suite)
        quickSelection(suite)
        batchLeavingFilter(suite)
        choicesResetSelection(suite)
        draftHoldsSelection(suite)
        refusedEditKeepsBatch(suite)
        grid(suite)
        tilePictures(suite)
        sizing(suite)
        strings(suite)
    }

    private static func entry(_ text: String, minutesAgo: Double = 0, pinned: Bool = false,
                              tags: [UUID] = [], source: String? = nil, uses: Int = 0) -> ClipboardHistoryEntry {
        var entry = ClipboardHistoryEntry(text: text, copiedAt: Date().addingTimeInterval(-minutesAgo * 60),
                                          pinnedAt: pinned ? Date() : nil)
        entry.tagIDs = tags
        entry.sourceBundleID = source
        entry.useCount = uses
        return entry
    }

    private static func isolatedDefaults() -> (UserDefaults, String) {
        let name = "vorss.tests.quick-library.\(UUID().uuidString)"
        return (UserDefaults(suiteName: name) ?? .standard, name)
    }

    private static func preferences(_ suite: TestSuite) {
        let registered = Defaults.registeredDefaults
        suite.expect(registered[DefaultsKey.clipboardLibrarySidebar] as? Bool == true
                     && registered[DefaultsKey.clipboardLibraryDensity] as? String == "rows"
                     && registered[DefaultsKey.clipboardLibrarySort] as? String == "recent",
                     "the library starts with the sidebar shown, rows and the recent order")
        let backup = SettingsBackupSupport.exportKeys()
        suite.expect([DefaultsKey.clipboardLibrarySidebar, DefaultsKey.clipboardLibraryDensity,
                      DefaultsKey.clipboardLibrarySort].allSatisfy(backup.contains),
                     "the library's sidebar, density and sort travel with the settings backup")

        let (defaults, name) = isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let fresh = ClipboardQuickLibrary(defaults: defaults)
        suite.expect(fresh.showsSidebar && fresh.density == .rows && fresh.sort == .recent && fresh.filter == .all,
                     "with nothing saved the window opens as the defaults say")
        fresh.showsSidebar = false
        fresh.density = .grid
        fresh.sort = .mostUsed
        fresh.filter = .category(.image)
        let relaunched = ClipboardQuickLibrary(defaults: defaults)
        suite.expect(!relaunched.showsSidebar && relaunched.density == .grid && relaunched.sort == .mostUsed,
                     "the sidebar, density and sort are remembered across launches")
        suite.expect(relaunched.filter == .all, "the filter is not remembered, so no copy stays hidden by it")
        relaunched.showsSidebar = true
        relaunched.filter = .category(.link)
        relaunched.showsSidebar = false
        suite.expect(relaunched.filter == .all, "hiding the sidebar clears its filter, so nothing narrows the list unseen")

        defaults.set("mosaic", forKey: DefaultsKey.clipboardLibraryDensity)
        defaults.set("random", forKey: DefaultsKey.clipboardLibrarySort)
        let newer = ClipboardQuickLibrary(defaults: defaults)
        suite.expect(newer.density == .rows && newer.sort == .recent,
                     "a density or sort from a newer version reads as the default")
    }

    private static func listing(_ suite: TestSuite) {
        let (defaults, name) = isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let library = ClipboardQuickLibrary(defaults: defaults)
        let pinned = entry("https://pinned.example", minutesAgo: 30, pinned: true)
        let history = [pinned, entry("plain", minutesAgo: 1, uses: 1), entry("https://example.com", minutesAgo: 2, uses: 5),
                       entry("note", minutesAgo: 3)]

        let plain = library.listing(searched: history, isSearching: false)
        suite.expect(plain == ClipboardLibraryQuery.result(searched: history, isSearching: false)
                     && plain.entries == history && library.keepsHistoryOrder,
                     "with All and the recent order the window lists the history as before")
        library.filter = .category(.link)
        let links = library.listing(searched: history, isSearching: false)
        suite.expect(links.pinned == [pinned] && links.others.map(\.text) == ["https://example.com"]
                     && !library.keepsHistoryOrder,
                     "a type filter narrows the listing and keeps pinned clips on top")
        suite.expect(library.listing(searched: Array(history.reversed()), isSearching: true).entries.map(\.text)
                        == ["https://pinned.example", "https://example.com"],
                     "a filter combines with search")
        library.filter = .all
        library.sort = .mostUsed
        suite.expect(library.listing(searched: history, isSearching: false).others.map(\.text)
                        == ["https://example.com", "plain", "note"],
                     "the sort applies under the pinned section")
        let changed = history + [entry("newest", minutesAgo: 0, uses: 9)]
        suite.expect(library.listing(searched: changed, isSearching: false).others.first?.text == "newest",
                     "a changed history is listed again, not served from the last listing")

        let counts = library.counts(for: history)
        suite.expect(counts.total == 4 && counts.categories[.link] == 2 && library.counts(for: changed).total == 5,
                     "sidebar counts follow the history")
    }

    private static func vanishedFilters(_ suite: TestSuite) {
        let (defaults, name) = isolatedDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let library = ClipboardQuickLibrary(defaults: defaults)
        let kept = UUID()
        let counts = ClipboardLibraryCounts([entry("a", tags: [kept], source: "com.apple.Safari")])

        library.filter = .tag(UUID())
        library.dropVanishedFilter(tags: [kept], counts: counts)
        suite.expect(library.filter == .all, "a deleted tag's filter falls back to All")
        library.filter = .app("com.apple.dt.Xcode")
        library.dropVanishedFilter(tags: [kept], counts: counts)
        suite.expect(library.filter == .all, "an app whose last clip left falls back to All")
        for filter in [ClipboardLibraryFilter.tag(kept), .app("com.apple.Safari"), .category(.color)] {
            library.filter = filter
            library.dropVanishedFilter(tags: [kept], counts: counts)
            suite.expect(library.filter == filter, "a filter whose row is still there stays: \(filter)")
        }
    }

    /// The real selection code, through the preview fixture: the arrow keys,
    /// the highlight and ⌘1 to ⌘9 walk the listing on screen.
    private static func quickSelection(_ suite: TestSuite) {
        let library = ClipboardQuickLibrary.shared
        let saved = (library.filter, library.sort)
        defer { (library.filter, library.sort) = saved }
        let service = ClipboardPreviewContract.Service()
        let image = ClipboardHistoryEntry(text: "", kind: .files, filePaths: ["/tmp/shot.png"])
        let history = [entry("first text"), image, entry("https://example.com"), entry("second text", uses: 3)]
        service.setEntries(history)

        library.filter = .all
        library.sort = .recent
        suite.expect(service.filteredQuickEntries == history, "the default listing is the history")
        library.filter = .category(.text)
        suite.expect(service.filteredQuickEntries.map(\.text) == ["first text", "second text"],
                     "the keyboard's list is the filtered one")
        library.sort = .mostUsed
        suite.expect(service.selectedQuickEntry?.text == "second text",
                     "the highlight starts on the first clip of the sorted listing")
        service.moveQuickSelection(1)
        service.moveQuickSelection(1)
        service.moveQuickSelection(1)
        suite.expect(service.selectedQuickEntry?.text == "first text",
                     "the arrow keys walk the listing in its shown order and stop at its end")
        let byUse = service.filteredQuickEntries
        service.quickBatchEntryIDs = Set(byUse.map(\.id))
        suite.expect(service.quickBatchEntries.map(\.id) == byUse.map(\.id),
                     "several selected clips paste in the order the sort shows them")
        library.filter = .all
        library.sort = .recent
        suite.expect(service.quickBatchEntries.map(\.id) == history.filter { service.quickBatchEntryIDs.contains($0.id) }
                        .map(\.id),
                     "in the recent order they paste in the history's order, as before")
        service.quickBatchEntryIDs = []
        library.sort = .mostUsed
        service.quickLayout = .cards
        suite.expect(service.filteredQuickEntries == history, "the shelf of cards keeps the history's own order")
    }

    /// `quickEntriesForPrimaryAction` is the list Return pastes and Delete
    /// Selected removes, so these check the exact clips each would touch.
    private static func batchLeavingFilter(_ suite: TestSuite) {
        let library = ClipboardQuickLibrary.shared
        let saved = (library.filter, library.sort)
        defer { (library.filter, library.sort) = saved }
        let work = UUID()
        let alpha = entry("alpha report", tags: [work]), beta = entry("beta notes", tags: [work])
        let gamma = entry("gamma", tags: [work]), other = entry("untagged")
        let service = ClipboardPreviewContract.Service()
        service.setEntries([alpha, beta, gamma, other])
        library.sort = .recent
        library.filter = .tag(work)
        service.quickBatchEntryIDs = [alpha.id, beta.id]

        var untagged = beta
        untagged.tagIDs = []
        service.setEntries([alpha, untagged, gamma, other])
        suite.expect(service.quickBatchEntryIDs == [alpha.id],
                     "a batch clip whose tag is removed under that tag's filter leaves the batch")
        suite.expect(service.quickEntriesForPrimaryAction().map(\.id) == [alpha.id],
                     "Return pastes only the batch clips the filter still shows")
        service.removeSelectedQuickEntries()
        suite.expect(service.entries.map(\.id) == [beta.id, gamma.id, other.id],
                     "Delete Selected removes only the clip still shown, not the one that left the filter")

        service.quickQuery = "gamma"
        service.quickBatchEntryIDs = [beta.id, gamma.id]
        service.setEntries(service.entries + [entry("newest copy", tags: [work])])
        suite.expect(service.quickBatchEntryIDs == [gamma.id],
                     "only the filter drops batch clips; one hidden by the search alone stays")
        let retagged = service.entries.map { clip -> ClipboardHistoryEntry in
            var clip = clip
            if clip.id == beta.id { clip.tagIDs = [work] }
            return clip
        }
        service.quickBatchEntryIDs = [beta.id, gamma.id]
        service.quickQuery = "beta"
        service.setEntries(retagged)
        suite.expect(service.quickBatchEntryIDs == [beta.id, gamma.id],
                     "a batch clip the search hides but the filter still includes keeps its place")

        library.filter = .all
        service.quickQuery = ""
        service.quickLayout = .cards
        library.filter = .tag(work)
        service.setEntries(service.entries.map { clip in
            var clip = clip
            if clip.id == beta.id { clip.tagIDs = [] }
            return clip
        })
        suite.expect(service.quickBatchEntryIDs == [beta.id, gamma.id],
                     "the shelf ignores the sidebar filter, so its batch is untouched")
    }

    private static func choicesResetSelection(_ suite: TestSuite) {
        let library = ClipboardQuickLibrary.shared
        let saved = (library.filter, library.sort)
        library.filter = .all
        library.sort = .recent
        let service = ClipboardPreviewContract.Service()
        let observation = service.observeLibraryChoices()
        defer {
            observation.cancel()
            (library.filter, library.sort) = saved
        }
        let rare = entry("rare", uses: 0), daily = entry("daily", uses: 9)
        let weekly = entry("https://weekly.example", uses: 4), once = entry("once", uses: 1)
        service.setEntries([rare, daily, weekly, once])

        // The first press only shows the highlight; the next one moves it.
        service.moveQuickSelection(1)
        service.moveQuickSelection(1)
        suite.expect(service.selectedQuickEntry?.id == daily.id, "the keyboard highlight sits on the second clip")
        service.quickBatchEntryIDs = [once.id]
        library.sort = .mostUsed
        suite.expect(service.quickSelectionID == nil && service.selectedQuickEntry?.id == daily.id
                     && service.quickBatchEntryIDs == [once.id],
                     "a new sort moves the highlight to the first clip shown and keeps the batch")
        service.quickBatchEntryIDs = []
        service.moveQuickSelection(1)
        service.moveQuickSelection(2)
        suite.expect(service.selectedQuickEntry?.id == once.id, "the highlight moved down the sorted list")
        library.sort = .title
        suite.expect(service.quickEntriesForPrimaryAction().map(\.id) == [daily.id],
                     "after a re-sort Return pastes the first clip shown, not the old highlight now out of view")
        service.removeSelectedQuickEntries()
        suite.expect(service.entries.map(\.id) == [rare.id, weekly.id, once.id],
                     "and Option-Delete removes that same first clip")

        service.moveQuickSelection(1)
        service.quickBatchEntryIDs = [rare.id, once.id]
        library.filter = .category(.link)
        suite.expect(service.quickBatchEntryIDs.isEmpty && service.quickEntriesForPrimaryAction().map(\.id) == [weekly.id],
                     "a new filter clears the batch and Return pastes its first clip")
        service.moveQuickSelection(0)
        library.filter = .category(.link)
        suite.expect(service.selectedQuickEntry?.id == weekly.id, "choosing the same filter again changes nothing")

        library.filter = .all
        service.quickLayout = .cards
        service.moveQuickSelection(1)
        service.moveQuickSelection(2)
        let shelfPick = service.selectedQuickEntry?.id
        service.quickBatchEntryIDs = [rare.id]
        library.sort = .recent
        library.filter = .category(.text)
        suite.expect(shelfPick != service.filteredQuickEntries.first?.id
                     && service.selectedQuickEntry?.id == shelfPick && service.quickBatchEntryIDs == [rare.id],
                     "the shelf keeps its highlight and batch, since it ignores sort and filter")
    }

    /// The preview edits the highlighted clip and drops its draft when the
    /// highlight moves, so a new order or filter must leave it in place.
    private static func draftHoldsSelection(_ suite: TestSuite) {
        let library = ClipboardQuickLibrary.shared
        let saved = (library.filter, library.sort)
        library.filter = .all
        library.sort = .recent
        let service = ClipboardPreviewContract.Service()
        let observation = service.observeLibraryChoices()
        defer {
            observation.cancel()
            (library.filter, library.sort) = saved
        }
        let rare = entry("rare", uses: 0), daily = entry("daily", uses: 9)
        let weekly = entry("https://weekly.example", uses: 4), once = entry("once", uses: 1)
        service.setEntries([rare, daily, weekly, once])

        service.moveQuickSelection(1)
        service.moveQuickSelection(3)
        service.editingEntryID = once.id
        library.sort = .mostUsed
        suite.expect(service.selectedQuickEntry?.id == once.id && service.quickSelectionID == once.id,
                     "a re-sort while a clip's draft is open keeps the highlight, and the preview, on that clip")

        service.editingEntryID = nil
        library.sort = .recent
        suite.expect(service.selectedQuickEntry?.id == rare.id, "with no draft open a re-sort starts from the top")
        service.editingEntryID = rare.id
        library.sort = .mostUsed
        suite.expect(service.selectedQuickEntry?.id == rare.id,
                     "a draft on the first clip, never reached by the arrow keys, stays put when the sort moves it down")

        service.quickBatchEntryIDs = [daily.id]
        library.filter = .category(.text)
        suite.expect(service.selectedQuickEntry?.id == rare.id && service.quickBatchEntryIDs.isEmpty,
                     "a new filter that still lists the draft's clip keeps it highlighted and still clears the batch")

        service.editingEntryID = nil
        library.sort = .title
        suite.expect(service.quickSelectionID == nil && service.selectedQuickEntry?.id == daily.id,
                     "once the draft is saved or cancelled, choices reset the highlight again")
    }

    /// An edit that turns a link into plain text takes it out of the Links
    /// filter, and so out of the batch; a refused edit must undo both.
    private static func refusedEditKeepsBatch(_ suite: TestSuite) {
        let library = ClipboardQuickLibrary.shared
        let saved = (library.filter, library.sort)
        defer { (library.filter, library.sort) = saved }
        let first = entry("https://example.com/first", pinned: true)
        let second = entry("https://example.com/second", minutesAgo: 1, pinned: true)
        let note = entry("note")
        let service = ClipboardPreviewContract.Service()
        service.encodedHistoryByteLimit = ClipboardLibraryTests.nearlyFullLimit(for: [first, second])
        service.setEntries([first, second, note])
        library.sort = .recent
        library.filter = .category(.link)
        service.quickBatchEntryIDs = [first.id, second.id]

        let refused = service.updateText(first, to: String(repeating: "plain words ", count: 40))
        suite.expect(!refused && service.entries == [first, second, note],
                     "an edit that would push a pinned clip out of the saved file is refused")
        suite.expect(service.quickBatchEntryIDs == [first.id, second.id]
                     && service.quickEntriesForPrimaryAction().map(\.id) == [first.id, second.id],
                     "and the batch is back as it was, so Return still pastes both links")

        service.encodedHistoryByteLimit = ClipboardHistoryEditing.maxEncodedHistoryBytes
        suite.expect(service.updateText(first, to: "plain words"), "the same edit with room to spare is kept")
        suite.expect(service.quickEntriesForPrimaryAction().map(\.id) == [second.id],
                     "a kept edit that takes a clip out of the filter takes it out of the batch")
    }

    private static func grid(_ suite: TestSuite) {
        let side = ClipboardLibraryGrid.tileSide, gap = ClipboardLibraryGrid.spacing
        suite.expect(ClipboardLibraryGrid.columns(fitting: 0) == 1
                     && ClipboardLibraryGrid.columns(fitting: side) == 1
                     && ClipboardLibraryGrid.columns(fitting: side * 3 + gap * 2) == 3
                     && ClipboardLibraryGrid.columns(fitting: side * 3 + gap * 2 - 1) == 2,
                     "as many tiles fit a row as their minimum width allows, never none")

        // Pinned [0, 1] on one row; the rest [2 3 4] [5 6 7] [8] below.
        func below(_ index: Int, _ delta: Int) -> Int {
            ClipboardLibraryGrid.verticalTarget(from: index, rowDelta: delta, sectionSizes: [2, 7], columns: 3)
        }
        suite.expect(below(1, 1) == 3 && below(3, -1) == 1 && below(4, -1) == 1,
                     "moving between sections keeps the column, or takes the short row's last tile")
        suite.expect(below(7, 1) == 8 && below(8, 1) == 8 && below(0, -1) == 0,
                     "the last and first rows hold the highlight at the edge")
        suite.expect(ClipboardLibraryGrid.verticalTarget(from: 2, rowDelta: 1, sectionSizes: [0, 5],
                                                         columns: 2) == 4,
                     "an empty pinned section adds no row")

        func step(_ keyCode: Int, _ modifiers: NSEvent.ModifierFlags = [], key: String? = nil,
                  queryIsEmpty: Bool = true, from index: Int = 4) -> Int? {
            ClipboardLibraryGrid.step(keyCode: UInt16(keyCode), modifiers: modifiers, key: key,
                                      queryIsEmpty: queryIsEmpty, from: index, sectionSizes: [2, 7], columns: 3)
        }
        suite.expect(step(kVK_DownArrow) == 3 && step(kVK_UpArrow) == -3,
                     "up and down move a whole row of tiles")
        suite.expect(step(kVK_RightArrow) == 1 && step(kVK_LeftArrow) == -1,
                     "the side arrows walk the tiles while the search field is empty")
        suite.expect(step(kVK_RightArrow, queryIsEmpty: false) == nil && step(kVK_LeftArrow, queryIsEmpty: false) == nil,
                     "with a search typed the side arrows stay with its caret")
        suite.expect(step(kVK_ANSI_N, [.control], key: "n") == 1 && step(kVK_ANSI_P, [.control], key: "p") == -1,
                     "Control-N and Control-P step one tile, as in the rows")
        suite.expect(step(kVK_DownArrow, [.shift]) == nil && step(kVK_ANSI_A, key: "a") == nil,
                     "other keys are left alone")
    }

    private static func tilePictures(_ suite: TestSuite) {
        let stored = ClipboardHistoryEntry(text: "", kind: .image, imageFile: "B1A7.png")
        suite.expect(ClipboardLibraryGrid.picture(for: stored) == .stored(name: "B1A7.png"),
                     "a copied image shows its stored picture")
        let absent = "/Volumes/Unplugged-\(UUID().uuidString)/shot.PNG"
        suite.expect(ClipboardLibraryGrid.picture(for: ClipboardHistoryEntry(text: "", kind: .files, filePaths: [absent]))
                        == .file(path: absent),
                     "a picture file is judged by its name, without looking for it on disk")
        for paths in [["/tmp/notes.txt"], ["/tmp/a.png", "/tmp/b.png"]] {
            suite.expect(ClipboardLibraryGrid.picture(for: ClipboardHistoryEntry(text: "", kind: .files,
                                                                                 filePaths: paths)) == nil,
                         "\(paths) shows as a file, not a picture")
        }
        suite.expect(ClipboardLibraryGrid.picture(for: entry("plain")) == nil, "text shows as text")

        // The thumbnail view already loads in the background; the tile body
        // itself runs on every redraw and must not open files.
        let tile = (try? String(contentsOfFile: "Sources/Vorssaint/UI/MenuPanel/ClipboardLibraryGridTile.swift",
                                encoding: .utf8)) ?? ""
        suite.expect(tile.contains("ClipboardLibraryGrid.picture(for: entry)")
                     && !tile.contains("atPath") && !tile.contains("FileManager"),
                     "the grid tile picks its picture without touching the disk")
    }

    private static func sizing(_ suite: TestSuite) {
        let extra = ClipboardHistoryWindowSizing.sidebarExtraWidth
        let plain = ClipboardHistoryWindowSizing.minimumSize(preview: false)
        let withSidebar = ClipboardHistoryWindowSizing.minimumSize(preview: false, sidebar: true)
        let both = ClipboardHistoryWindowSizing.minimumSize(preview: true, sidebar: true)
        suite.expect(withSidebar.width == plain.width + extra && withSidebar.height == plain.height
                     && both.width == ClipboardHistoryWindowSizing.minimumSize(preview: true).width + extra,
                     "the sidebar widens the window instead of narrowing the list")
        let screen = NSRect(x: 0, y: 0, width: 3_000, height: 2_000)
        let opened = ClipboardHistoryWindowSizing.contentSize(preview: true, sidebar: true, savedWidth: 700,
                                                              savedHeight: 500, visibleFrame: screen)
        let saved = ClipboardHistoryWindowSizing.savedCompactSize(from: opened, preview: true, sidebar: true)
        suite.expect(saved == NSSize(width: 700, height: 500),
                     "the list's own size is saved without the sidebar, so closing it gives the room back")
    }

    private static func strings(_ suite: TestSuite) {
        for language in AppLanguage.allCases {
            let text = FeatureStrings.clipboardLibraryView(language)
            let sorts = ClipboardLibrarySort.allCases.map(text.sortName)
            let categories = ClipboardLibraryCategory.allCases.map(text.categoryName)
            suite.expect(Set(sorts).count == sorts.count && Set(categories).count == categories.count
                         && text.densityName(.rows) != text.densityName(.grid)
                         && text.showSidebar != text.hideSidebar,
                         "every sort, type and density has its own name in \(language)")
        }
    }
}
