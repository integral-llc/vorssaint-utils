// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Vorssaint screenshots saved to a file, which never pass through the
/// pasteboard, joining the history as Screenshot clips. Copied captures are
/// left to the pasteboard watcher, so nothing lands twice.
enum ClipboardScreenshotCapture {
    private static let readQueue = DispatchQueue(label: "com.vorssaint.clipboard.screenshots", qos: .utility)
    /// Main thread only. The clip each saved capture became, so trashing the
    /// capture from its preview takes the clip back out.
    private static var clips: [URL: UUID] = [:]
    /// Captures whose file is still being read, and those of them trashed
    /// meanwhile, which must not be added. Both empty out as reads finish.
    private static var reading: Set<URL> = []
    private static var trashedWhileReading: Set<URL> = []
    private static let pngSignature = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])

    /// Main thread.
    static var isEnabled: Bool {
        let defaults = UserDefaults.standard
        return ClipboardHistoryService.shared.isRunning
            && defaults.bool(forKey: DefaultsKey.clipboardHistoryIncludeImagesFiles)
            && defaults.bool(forKey: DefaultsKey.clipboardHistoryAddsScreenshots)
    }

    /// The file is read off the main thread: a capture can run to tens of
    /// megabytes, and the editor may have saved it as JPEG or HEIC.
    /// Main thread.
    static func saved(_ url: URL) {
        guard isEnabled else { return }
        reading.insert(url)
        readQueue.async {
            let image = (try? Data(contentsOf: url)).flatMap(storableImage(from:))
            DispatchQueue.main.async {
                reading.remove(url)
                guard trashedWhileReading.remove(url) == nil, isEnabled, let image,
                      let id = ClipboardHistoryService.shared.addScreenshot(image) else { return }
                clips[url] = id
            }
        }
    }

    /// Main thread. Leaves a clip the person has since pinned or tagged.
    static func trashed(_ url: URL) {
        guard let id = clips.removeValue(forKey: url) else {
            if reading.contains(url) { trashedWhileReading.insert(url) }
            return
        }
        let history = ClipboardHistoryService.shared
        guard let entry = history.entries.first(where: { $0.id == id }),
              entry.origin == .screenshot, !entry.isKept else { return }
        history.remove(entry)
    }

    static func storableImage(from data: Data) -> (data: Data, width: Int, height: Int)? {
        let isPNG = data.starts(with: pngSignature)
        return ClipboardHistoryService.storableImage(png: isPNG ? data : nil, other: isPNG ? nil : data)
    }
}
