// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// What history keeps beyond a copy's plain content: its formatting, the
/// words in its pictures, and Vorssaint screenshots saved to files.
struct ClipboardCaptureSettingsRows: View {
    let historyEnabled: Bool
    let includesImagesFiles: Bool

    @AppStorage(DefaultsKey.clipboardHistoryKeepsFormatting) private var keepsFormatting = true
    @AppStorage(DefaultsKey.clipboardHistoryReadsImageText) private var readsImageText = true
    @AppStorage(DefaultsKey.clipboardHistoryAddsScreenshots) private var addsScreenshots = true
    @ObservedObject private var l10n = L10n.shared

    var body: some View {
        let text = FeatureStrings.clipboardCapture(l10n.language)
        Toggle(text.settingsKeepFormatting, isOn: $keepsFormatting)
            .disabled(!historyEnabled)
        // Both act on pictures, which history keeps only with images on.
        Toggle(text.settingsReadImageText, isOn: $readsImageText)
            .disabled(!historyEnabled || !includesImagesFiles)
            .onChange(of: readsImageText) { _, isOn in
                if isOn { ClipboardHistoryService.shared.imageTextIndex.resume() }
            }
        Toggle(text.settingsAddScreenshots, isOn: $addsScreenshots)
            .disabled(!historyEnabled || !includesImagesFiles)
    }
}
