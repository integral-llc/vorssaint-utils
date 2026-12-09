// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

/// Formatted copies: what is kept, where, and what pasting puts down.
enum ClipboardRichTextTests {
    static func run(_ suite: TestSuite) {
        payloads(suite)
        pasteboardRoundTrip(suite)
        sidecars(suite)
        model(suite)
        recopies(suite)
        edits(suite)
        privacyOrder(suite)
        settings(suite)
    }

    private static let rtf = Data(#"{\rtf1\ansi {\b Bold} plain}"#.utf8)
    private static let html = Data("<p><b>Bold</b> plain</p>".utf8)

    private static func payloads(_ suite: TestSuite) {
        suite.expect(ClipboardRichText.payload(rtf: nil, html: nil) == nil
                     && ClipboardRichText.payload(rtf: Data(), html: Data()) == nil,
                     "a copy with no formatting keeps none")
        suite.expect(ClipboardRichText.payload(rtf: rtf, html: nil) == ClipboardRichTextPayload(rtf: rtf, html: nil)
                     && ClipboardRichText.payload(rtf: nil, html: html) == ClipboardRichTextPayload(rtf: nil, html: html),
                     "RTF or HTML alone is kept")
        let half = Data(count: ClipboardRichText.maxBytes / 2)
        suite.expect(ClipboardRichText.payload(rtf: half, html: half)?.byteCount == ClipboardRichText.maxBytes,
                     "formatting up to the cap is kept")
        suite.expect(ClipboardRichText.payload(rtf: half, html: half + Data(count: 1)) == nil,
                     "formatting past the cap leaves the clip plain text")
        suite.expect(ClipboardRichText.attributedString(ClipboardRichTextPayload(rtf: rtf, html: html))?.string
                        == "Bold plain",
                     "the preview shows RTF formatting")
        let tracked = Data(#"<p>Hi<img src="https://tracker.example/pixel.gif"></p>"#.utf8)
        suite.expect(ClipboardRichText.attributedString(ClipboardRichTextPayload(rtf: nil, html: tracked)) == nil,
                     "HTML-only formatting is never imported for the preview, so nothing it names is fetched")

        suite.expect(ClipboardRichText.write(text: "Bold plain", payload: nil).isPlain("Bold plain"),
                     "a clip without formatting pastes its text")
        let formatted = ClipboardRichText.write(text: "Bold plain", payload: ClipboardRichTextPayload(rtf: rtf, html: html))
        if case let .formatted(plain, writtenRTF, writtenHTML) = formatted {
            suite.expect(plain == "Bold plain" && writtenRTF == rtf && writtenHTML == html,
                         "a formatted clip pastes its RTF and HTML with its plain text")
        } else {
            suite.expect(false, "a formatted clip pastes its RTF and HTML with its plain text")
        }
    }

    private static func pasteboardRoundTrip(_ suite: TestSuite) {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let write = ClipboardHistoryWrite.formatted(plain: "Bold plain", rtf: rtf, html: html)
        let result = write.write(to: pasteboard, isExpired: { false })
        suite.expect(result?.succeeded == true && pasteboard.string(forType: .string) == "Bold plain",
                     "a formatted paste always puts the plain text down, for apps that take only text")
        suite.expect(pasteboard.data(forType: .rtf) == rtf && pasteboard.data(forType: .html) == html,
                     "and its RTF and HTML for apps that take formatting")
        suite.expect(ClipboardRichText.payload(from: pasteboard, types: pasteboard.types ?? [])
                        == ClipboardRichTextPayload(rtf: rtf, html: html),
                     "capture reads back the same RTF and HTML")

        _ = ClipboardHistoryWrite.text("plain only").write(to: pasteboard, isExpired: { false })
        suite.expect(ClipboardRichText.payload(from: pasteboard, types: pasteboard.types ?? []) == nil,
                     "a plain copy carries no formatting")

        _ = ClipboardHistoryWrite.formatted(plain: "late", rtf: rtf, html: nil).write(to: pasteboard, isExpired: { true })
        suite.expect(pasteboard.data(forType: .rtf) == nil, "an expired write puts no formatting down")
    }

    private static func sidecars(_ suite: TestSuite) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("vorss-rich-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let payload = ClipboardRichTextPayload(rtf: rtf, html: html)
        guard let name = ClipboardRichText.store(payload, in: directory),
              let other = ClipboardRichText.store(ClipboardRichTextPayload(rtf: rtf, html: nil), in: directory) else {
            suite.expect(false, "a formatted copy's sidecar is written")
            return
        }
        suite.expect(ClipboardRichText.payload(named: name, in: directory) == payload,
                     "a sidecar reads back the formatting it stored")
        for unsafe in ["../\(name)", "/etc/hosts", ".hidden", ""] {
            suite.expect(ClipboardRichText.payload(named: unsafe, in: directory) == nil,
                         "a sidecar name from the history file is only ever a file name: \(unsafe)")
        }
        ClipboardRichText.cleanup(keeping: [name], in: directory)
        suite.expect(ClipboardRichText.payload(named: name, in: directory) == payload
                     && ClipboardRichText.payload(named: other, in: directory) == nil,
                     "cleanup removes sidecars no clip refers to and keeps the rest")
    }

    private static func model(_ suite: TestSuite) {
        var formatted = ClipboardHistoryEntry(text: "Quarterly report")
        formatted.richTextFile = "A.plist"
        let saved = (try? JSONEncoder().encode([formatted]))
            .flatMap { try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: $0) }
        suite.expect(saved == [formatted], "a formatted clip keeps its sidecar across a save")
        let plain = (try? JSONEncoder().encode([ClipboardHistoryEntry(text: "plain")]))
            .map { String(decoding: $0, as: UTF8.self) } ?? ""
        suite.expect(!plain.contains("richText"), "a plain clip saves without the key, as older versions wrote it")
        let imageWithKey = try? JSONDecoder().decode([ClipboardHistoryEntry].self, from: Data(#"""
            [{"text":"","kind":"image","imageFile":"x.png","richText":"A.plist"}]
            """#.utf8))
        suite.expect(imageWithKey?.first.map { $0.richTextFile == nil } == true,
                     "only text clips carry formatting, whatever the file says")

        suite.expect(ClipboardLibraryCategory(formatted) == .richText
                     && ClipboardLibraryCategory(ClipboardHistoryEntry(text: "plain")) == .text,
                     "formatted text is its own type in the sidebar")
        var link = ClipboardHistoryEntry(text: "https://example.com")
        link.richTextFile = "B.plist"
        suite.expect(ClipboardLibraryCategory(link) == .link, "a formatted link is still a link")
        suite.expect(formatted.withoutFormatting.richTextFile == nil && formatted.withoutFormatting.id == formatted.id,
                     "the plain paste variant is the same clip without its formatting")
        suite.expect(ClipboardRichText.write(text: formatted.text, payload: nil).isPlain(formatted.text),
                     "so a plain paste writes only the text")
    }

    private static func recopies(_ suite: TestSuite) {
        let payload = ClipboardRichTextPayload(rtf: rtf, html: nil)
        var stored = 0
        let store: (ClipboardRichTextPayload) -> String? = { _ in
            stored += 1
            return "S\(stored).plist"
        }
        let fresh = ClipboardRichText.recopied(nil, text: "new", rich: payload, among: [],
                                               byteLimit: .max, store: store)
        suite.expect(fresh.text == "new" && fresh.richTextFile == "S1.plist", "a new formatted copy keeps its formatting")

        var existing = ClipboardHistoryEntry(text: "same", copiedAt: Date().addingTimeInterval(-60))
        existing.richTextFile = "old.plist"
        let plainAgain = ClipboardRichText.recopied(existing, text: "same", rich: nil, among: [],
                                                    byteLimit: .max, store: store)
        suite.expect(plainAgain.id == existing.id && plainAgain.richTextFile == nil,
                     "copied again without formatting, the clip pastes plain from then on")
        let formattedAgain = ClipboardRichText.recopied(existing, text: "same", rich: payload, among: [],
                                                        byteLimit: .max, store: store)
        suite.expect(formattedAgain.richTextFile == "S2.plist", "the latest copy's formatting replaces the old one")

        let pinnedAt = Date().addingTimeInterval(-60)
        let kept = (0..<3).map { ClipboardHistoryEntry(text: String(repeating: "pinned \($0) ", count: 30),
                                                       copiedAt: pinnedAt, pinnedAt: pinnedAt) }
        let byteLimit = ClipboardLibraryTests.nearlyFullLimit(for: kept)
        let tight = ClipboardRichText.recopied(kept[0], text: kept[0].text, rich: payload, among: Array(kept.dropFirst()),
                                               byteLimit: byteLimit, store: store)
        suite.expect(tight.richTextFile == nil && tight.copiedAt > pinnedAt,
                     "a pinned clip whose new formatting would not fit the history file keeps its old state")
    }

    private static func edits(_ suite: TestSuite) {
        var formatted = ClipboardHistoryEntry(text: "Quarterly report")
        formatted.richTextFile = "A.plist"
        let service = ClipboardPreviewContract.Service()
        service.setEntries([formatted])
        suite.expect(service.updateText(formatted, to: "Yearly report")
                     && service.entries.first.map { $0.text == "Yearly report" && $0.richTextFile == nil } == true,
                     "editing a formatted clip's text drops its formatting, which belonged to the old words")
        var tagged = formatted
        tagged.pinnedAt = Date()
        service.setEntries([tagged])
        service.encodedHistoryByteLimit = 2
        suite.expect(!service.updateText(tagged, to: String(repeating: "longer ", count: 50))
                     && service.entries == [tagged],
                     "a refused edit keeps the clip's formatting with its old words")
    }

    /// Concealed and transient content is never read at all, formatting
    /// included: the formatting read comes after both checks.
    private static func privacyOrder(_ suite: TestSuite) {
        let source = (try? String(contentsOfFile: "Sources/Vorssaint/Services/Clipboard/ClipboardHistoryService.swift",
                                  encoding: .utf8)) ?? ""
        let concealed = source.range(of: "if ClipboardHistorySensitiveText.isConcealed(names) { return nil }")
        let transient = source.range(of: "if ClipboardHistorySensitiveText.isTransient(names) { return .transient }")
        let formatting = source.range(of: "ClipboardRichText.payload(from: pasteboard, types: types)")
        if let concealed, let transient, let formatting {
            suite.expect(concealed.upperBound < formatting.lowerBound && transient.upperBound < formatting.lowerBound,
                         "formatting is read only after the concealed and transient checks")
        } else {
            suite.expect(false, "formatting is read only after the concealed and transient checks")
        }
    }

    private static func settings(_ suite: TestSuite) {
        let keys = [DefaultsKey.clipboardHistoryKeepsFormatting, DefaultsKey.clipboardHistoryReadsImageText,
                    DefaultsKey.clipboardHistoryAddsScreenshots]
        suite.expect(keys.allSatisfy { Defaults.registeredDefaults[$0] as? Bool == true },
                     "formatting, image text and screenshot capture start on")
        let backup = SettingsBackupSupport.exportKeys()
        suite.expect(keys.allSatisfy(backup.contains), "the capture preferences travel with the settings backup")
        let directory = (try? String(contentsOfFile: "Sources/Vorssaint/UI/Settings/SettingsDirectory.swift",
                                     encoding: .utf8)) ?? ""
        suite.expect(["settingsKeepFormatting", "settingsReadImageText", "settingsAddScreenshots"]
                        .allSatisfy { directory.contains(".\($0),") },
                     "Settings search finds each capture row")

        let english = FeatureStrings.clipboardCapture(.enUS)
        for language in AppLanguage.allCases {
            let text = FeatureStrings.clipboardCapture(language)
            let all = [text.pasteAsPlainText, text.showPlainText, text.showFormatted, text.openLink, text.screenshot,
                       text.settingsKeepFormatting, text.settingsReadImageText, text.settingsAddScreenshots]
            suite.expect(all.allSatisfy { !$0.isEmpty } && Set(all).count == all.count,
                         "every capture label is its own in \(language)")
            suite.expect(language == .enUS || text.settingsKeepFormatting != english.settingsKeepFormatting,
                         "capture settings are translated in \(language)")
            suite.expect(!FeatureStrings.clipboardLibraryView(language).richText.isEmpty,
                         "the Rich Text type is named in \(language)")
        }
    }
}

private extension ClipboardHistoryWrite {
    func isPlain(_ expected: String) -> Bool {
        if case let .text(text) = self { return text == expected }
        return false
    }
}
