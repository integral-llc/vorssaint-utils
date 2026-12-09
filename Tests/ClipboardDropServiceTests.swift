// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Combine
import Foundation

/// The history hooks a drop goes through, on the same copy of the promote
/// functions the other clipboard fixtures use.
enum ClipboardDropServiceTests {
    static func run(_ suite: TestSuite) {
        let service = ClipboardPreviewContract.Service()
        let pasted = ClipboardHistoryEntry(text: "Actual clipboard text")
        service.setEntries([pasted])
        service.latestPasteboardEntry = pasted
        var notices = 0
        let subscription = service.capturedEntry.sink { _ in notices += 1 }
        defer { subscription.cancel() }

        service.promote("dropped words", source: nil, keepsSource: true, origin: .dropped)
        service.promoteImage((data: Data([7, 8, 9]), width: 2, height: 2), source: nil, keepsSource: true,
                             origin: .dropped)
        service.promoteFiles(["/tmp/dropped-a.txt", "/tmp/dropped-b.txt"], source: nil, keepsSource: true,
                             origin: .dropped)
        suite.expect(service.latestPasteboardEntry == pasted && notices == 0,
                     "a dropped clip is not a pasteboard copy: no latest copy, no capture notice")
        suite.expect(service.entries.count == 4 && service.entries.filter { $0.origin == .dropped }.count == 3,
                     "a new dropped text, image and files clip each carry the dropped origin")

        service.promote("copied words", source: "com.example.app", keepsSource: false)
        suite.expect(notices == 1 && service.latestPasteboardEntry?.text == "copied words"
                     && service.latestPasteboardEntry?.origin == nil,
                     "a real copy still announces itself and sets the latest copy")

        var saved = ClipboardHistoryEntry(text: "formatted words")
        saved.richTextFile = "rich.json"
        saved.sourceBundleID = "com.example.writer"
        saved.origin = .screenshot
        service.setEntries([saved])
        service.promote("formatted words", source: nil, keepsSource: true, origin: .dropped)
        let again = service.entries.first
        suite.expect(service.entries.count == 1 && again?.richTextFile == "rich.json"
                     && again?.sourceBundleID == "com.example.writer" && again?.origin == .screenshot,
                     "dropping a saved text clip again keeps its formatting, source app and origin")

        service.setEntries([])
        service.promote("twice", source: nil, keepsSource: true, origin: .dropped)
        service.promote("twice", source: nil, keepsSource: true, origin: .dropped)
        service.promoteImage((data: Data([1, 1]), width: 1, height: 1), source: nil, keepsSource: true, origin: .dropped)
        service.promoteImage((data: Data([1, 1]), width: 1, height: 1), source: nil, keepsSource: true, origin: .dropped)
        service.promoteFiles(["/tmp/twice.txt"], source: nil, keepsSource: true, origin: .dropped)
        service.promoteFiles(["/tmp/twice.txt"], source: nil, keepsSource: true, origin: .dropped)
        suite.expect(service.entries.count == 3 && service.entries.allSatisfy { $0.origin == .dropped },
                     "the same text, image or files dropped twice is one clip")
    }
}
