// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint
import Foundation

enum ClipboardAccessibilityTests {
    static func run(_ suite: TestSuite) {
        labels(suite)
        plurals(suite)
        strings(suite)
        translations(suite)
        wiring(suite)
    }

    private static func labels(_ suite: TestSuite) {
        let en = AppLanguage.enUS
        suite.expect(ClipboardLibraryAccessibility.sidebarRow(name: "Images", count: 12, language: en)
                     == "Images, 12 clips", "a sidebar row reads its name and count")
        suite.expect(ClipboardLibraryAccessibility.sidebarRow(name: "Work", count: 1, language: en)
                     == "Work, 1 clip", "a sidebar row with one clip is singular")
        suite.expect(ClipboardLibraryAccessibility.sidebarRow(name: "Text", count: 0, language: en)
                     == "Text, 0 clips", "an empty sidebar row reads zero clips")
        suite.expect(ClipboardLibraryAccessibility.tags(names: ["Work", "Invoices"], language: en)
                     == "Tags: Work, Invoices", "tags are listed by name")
        suite.expect(ClipboardLibraryAccessibility.tags(names: [], language: en) == nil,
                     "no tags means no tags label")
        suite.expect(ClipboardLibraryAccessibility.sort(current: .mostUsed, language: en)
                     == "Sort: \(FeatureStrings.clipboardLibraryView(en).sortMostUsed)",
                     "the sort menu reads the current order")
        let view = FeatureStrings.clipboardLibraryView(en)
        suite.expect(ClipboardLibraryAccessibility.densityValue(current: .rows, language: en) == view.rows
                     && ClipboardLibraryAccessibility.densityValue(current: .grid, language: en) == view.grid,
                     "the density toggle's value is the view in use")
        suite.expect(ClipboardLibraryAccessibility.densityHint(current: .rows, language: en)
                     == "Switch to \(view.grid)", "the rows state offers the grid")
        suite.expect(ClipboardLibraryAccessibility.densityHint(current: .grid, language: en)
                     == "Switch to \(view.rows)", "the grid state offers rows")
        suite.expect(ClipboardLibraryAccessibility.queueProgress(position: 2, total: 5, language: en)
                     == "Paste queue, 2 of 5", "the queue announcement names the queue and progress")
        suite.expect(ClipboardLibraryAccessibility.queueEnded(language: en) == "Paste queue ended",
                     "the queue end is announced")
        suite.expect(ClipboardLibraryAccessibility.tile(kind: "Image", detail: "Invoice", pinned: true,
                                                        tagNames: ["Work"], language: en)
                     == "Image, Invoice, Pinned, Tags: Work", "a tile is one combined label")
        suite.expect(ClipboardLibraryAccessibility.tile(kind: "Image", detail: "Image", pinned: false,
                                                        tagNames: [], language: en) == "Image",
                     "a tile does not repeat its kind or invent pinned and tags")
        suite.expect(ClipboardLibraryAccessibility.tile(kind: "Text", detail: nil, pinned: false,
                                                        tagNames: ["A", "B"], language: en)
                     == "Text, Tags: A, B", "a tile without detail lists tags")
        suite.expect(ClipboardLibraryAccessibility.tile(kind: "Image", detail: nil, pinned: true,
                                                        tagNames: ["Work"], shortcut: "⌘3", language: en)
                     == "Image, Pinned, Tags: Work, ⌘3", "a tile reads its shortcut last")
    }

    private static func plurals(_ suite: TestSuite) {
        let expected: [(AppLanguage, [Int: String])] = [
            (.enUS, [1: "1 clip", 2: "2 clips", 5: "5 clips", 21: "21 clips"]),
            (.ru, [1: "1 клип", 2: "2 клипа", 5: "5 клипов", 21: "21 клип", 11: "11 клипов", 22: "22 клипа"]),
            (.uk, [1: "1 кліп", 2: "2 кліпи", 5: "5 кліпів", 21: "21 кліп", 12: "12 кліпів"]),
            (.sk, [1: "1 položka", 2: "2 položky", 5: "5 položiek", 21: "21 položiek"]),
            (.fr, [0: "0 clip", 1: "1 clip", 2: "2 clips"]),
        ]
        for (language, cases) in expected {
            let text = FeatureStrings.clipboardAccessibility(language)
            for (count, phrase) in cases.sorted(by: { $0.key < $1.key }) {
                suite.expect(text.clips(count) == phrase, "\(count) clips reads \"\(phrase)\" in \(language)")
            }
        }
    }

    private static func strings(_ suite: TestSuite) {
        for language in AppLanguage.allCases {
            let text = FeatureStrings.clipboardAccessibility(language)
            let formats = [text.clipsOne, text.clipsFew, text.clipsMany]
            suite.expect(formats.allSatisfy { $0.contains("%d") }, "count phrases keep their number in \(language)")
            suite.expect(text.sidebarRowFormat.components(separatedBy: "%@").count == 3,
                         "the sidebar row format keeps both arguments in \(language)")
            suite.expect([text.sortFormat, text.densitySwitchFormat]
                            .allSatisfy { $0.components(separatedBy: "%@").count == 2 },
                         "sort and density formats keep their argument in \(language)")
            suite.expect(!text.pinned.isEmpty && !text.separator.isEmpty, "pinned and separator are filled in \(language)")
            let drag = FeatureStrings.clipboardDrag(language)
            suite.expect(!drag.dragHint.isEmpty && !drag.dropHint.isEmpty && drag.dragHint != drag.dropHint,
                         "drag and drop hints exist and differ in \(language)")
        }
        for language in [AppLanguage.ru, .uk, .sk] {
            let text = FeatureStrings.clipboardAccessibility(language)
            suite.expect(Set([text.clipsOne, text.clipsFew, text.clipsMany]).count == 3,
                         "\(language) has three distinct count forms")
        }
        let fr = ClipboardAccessibilityStrings.fr
        suite.expect(fr.sortFormat.contains("\u{00A0}:"),
                     "French puts a no-break space before the colon")
    }

    private static func translations(_ suite: TestSuite) {
        let fields: [(String, KeyPath<ClipboardAccessibilityStrings, String>)] = [
            ("clipsMany", \.clipsMany), ("sortFormat", \.sortFormat),
            ("densitySwitchFormat", \.densitySwitchFormat), ("pinned", \.pinned),
        ]
        // French uses the English word "clips" for clipboard items.
        let sameAsEnglish: [AppLanguage: Set<String>] = [.fr: ["clipsMany"]]
        let english = ClipboardAccessibilityStrings.enUS
        for language in AppLanguage.allCases where language != .enUS {
            let text = FeatureStrings.clipboardAccessibility(language)
            for (name, field) in fields where sameAsEnglish[language]?.contains(name) != true {
                suite.expect(text[keyPath: field] != english[keyPath: field],
                             "\(name) is translated, not copied from English, in \(language)")
            }
        }
    }

    /// The views are outside the test build, so what they hand VoiceOver is
    /// checked in their source.
    private static func wiring(_ suite: TestSuite) {
        func source(_ path: String) -> String {
            (try? String(contentsOfFile: "Sources/Vorssaint/\(path)", encoding: .utf8)) ?? ""
        }
        let drag = source("UI/MenuPanel/ClipboardDragViews.swift")
        let target = drag.components(separatedBy: "struct ClipboardDropTarget").last?
            .components(separatedBy: "struct ClipboardDropDelegate").first ?? ""
        suite.expect(target.contains(".accessibilityElement(children: .contain)")
                     && target.contains(".accessibilityHint(enabled ? hint : \"\")"),
                     "an enabled drop target tells VoiceOver what a drop does and keeps its rows")
        let tile = source("UI/MenuPanel/ClipboardLibraryGridTile.swift")
        suite.expect(tile.contains("@ObservedObject private var store = ClipboardTagStore.shared")
                     && tile.contains("compactMap(store.list.tag)"),
                     "a renamed tag reaches the grid tile's spoken label")
        suite.expect(tile.contains("shortcut: shortcutLabel"), "the grid tile speaks its shortcut")
        suite.expect(tile.contains(".accessibilityAddTraits(isBatchSelected ? .isSelected : [])"),
                     "a grid tile in the paste batch reads as selected, apart from keyboard focus")
        let toolbar = source("UI/MenuPanel/ClipboardLibraryToolbar.swift")
        suite.expect(toolbar.contains(".accessibilityValue(ClipboardLibraryAccessibility.densityValue(")
                     && toolbar.contains(".accessibilityHint(ClipboardLibraryAccessibility.densityHint("),
                     "the density state is a value, so it is read with hints off")
        let queue = source("Services/Clipboard/ClipboardHistoryService+PasteQueue.swift")
        suite.expect(queue.contains("announce(L10n.shared.s.shortcutUnavailable)"),
                     "a queue that ends without its shortcut is announced")
    }
}
