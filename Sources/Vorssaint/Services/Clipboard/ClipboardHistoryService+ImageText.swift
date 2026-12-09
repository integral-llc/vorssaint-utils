// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Combine
import ImageIO
import Foundation

/// Words and codes inside picture clips: read on this Mac with Vision, one
/// picture at a time, and never sent anywhere.
extension ClipboardHistoryService {
    private static let imageTextQueue = DispatchQueue(label: "com.vorssaint.clipboard.image-text", qos: .utility)

    func makeImageTextIndex() -> ClipboardImageTextIndex {
        ClipboardImageTextIndex(
            makeRecognizer: {
                let languages = MediaSupport.recognitionLanguages(for: L10n.shared.language.rawValue)
                let skipsSensitive = UserDefaults.standard.bool(
                    forKey: DefaultsKey.clipboardHistoryFilterSensitiveText)
                return {
                    Self.readImageText(in: $0, languages: languages)?.filtered(skippingSensitive: skipsSensitive)
                }
            },
            entries: { [weak self] in self?.entries ?? [] },
            isEnabled: { [weak self] in
                let defaults = UserDefaults.standard
                return self?.isRunning == true
                    && defaults.bool(forKey: DefaultsKey.clipboardHistoryIncludeImagesFiles)
                    && defaults.bool(forKey: DefaultsKey.clipboardHistoryReadsImageText)
            },
            store: { [weak self] record, id in self?.storeImageText(record, for: id) },
            runInBackground: { Self.imageTextQueue.async(execute: $0) },
            runOnMain: { DispatchQueue.main.async(execute: $0) })
    }

    /// Settles before reading, so loading, a burst of copies or a typed edit
    /// starts one pass rather than one per change.
    func observeEntriesForImageText() -> AnyCancellable {
        $entries
            .debounce(for: .seconds(1), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in self?.imageTextIndex.resume() }
    }

    private static func readImageText(in picture: ClipboardLibraryGrid.Picture,
                                       languages: [String]) -> ClipboardImageText? {
        let url: URL?
        switch picture {
        case .stored(let name): url = ClipboardImageStore.directory?.appendingPathComponent(name)
        case .file(let path): url = URL(fileURLWithPath: path)
        }
        guard let url, let image = ClipboardImageRecognition.decodedImage(at: url) else { return nil }
        let code = BarcodeDetector.read(image)
        let outcome = ScreenTextService.outcome(for: image, detectQRCodes: false, removeLineBreaks: false,
                                                fallbackLanguages: languages)
        let text: String
        if case .text(let recognized) = outcome { text = recognized } else { text = "" }
        return ClipboardImageText(text: text, code: code?.payload, link: code?.url?.absoluteString)
    }
}

extension ClipboardImageRecognition {
    /// The picture at `url` as Vision should read it: full size, as Screen
    /// OCR reads its capture, so small text survives; only a picture past
    /// the area bound is scaled down.
    static func decodedImage(at url: URL) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = (properties[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue,
              let height = (properties[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue
        else { return nil }
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                       kCGImageSourceCreateThumbnailWithTransform: true,
                       kCGImageSourceThumbnailMaxPixelSize: decodeMaxPixelSize(width: width, height: height)]
            as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
    }
}
