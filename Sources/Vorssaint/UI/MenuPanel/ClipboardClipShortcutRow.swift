// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// The preview's shortcut recorder for a pinned clip: the same field and the
/// same conflict sentence as every shortcut row in Settings.
struct ClipboardClipShortcutRow: View {
    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var service = ClipboardClipShortcutService.shared
    let entry: ClipboardHistoryEntry
    @State private var errorText: String?
    @State private var isRecording = false

    private var strings: ClipboardClipShortcutStrings { FeatureStrings.clipboardClipShortcuts(l10n.language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(strings.rowLabel)
                    .font(.system(size: 11.5))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 4)
                ShortcutRecorderButton(shortcut: entry.clipShortcut ?? .clipboardDefault,
                                       isEnabled: true,
                                       waitingTitle: l10n.s.shortcutPressKeys,
                                       emptyTitle: entry.clipShortcut == nil ? l10n.s.shortcutNone : nil,
                                       clearAction: clear,
                                       notCapturedAction: { errorText = l10n.s.shortcutNotCaptured },
                                       recordingChanged: { recording in
                                           isRecording = recording
                                           if recording { errorText = nil }
                                       },
                                       invalidAction: { errorText = l10n.s.shortcutInvalid },
                                       captureAction: save)
                    .frame(width: 108)
                Button(action: clear) {
                    Image(systemName: "xmark.circle.fill")
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .disabled(entry.clipShortcut == nil)
                .help(l10n.s.shortcutClear)
                .accessibilityLabel(l10n.s.shortcutClear)
            }
            if let warning = errorText ?? savedConflictText {
                Text(warning)
                    .font(.caption)
                    .foregroundStyle(.orange)
            } else if isRecording {
                Text(ShortcutRecordingCaption.text(l10n.s, canClear: true))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .help(strings.rowHelp)
        .onChange(of: entry.id) { _, _ in errorText = nil }
        .onChange(of: l10n.language) { _, _ in errorText = nil }
    }

    /// The saved combination was taken by a Vorssaint shortcut after the clip
    /// got it, or another app holds it; the clip is not registered until the
    /// user picks another or the other app lets go.
    private var savedConflictText: String? {
        service.conflicts[entry.id].flatMap(message)
    }

    private func clear() {
        errorText = nil
        ClipboardClipShortcutService.shared.assign(nil, to: entry.id)
    }

    private func save(_ shortcut: GlobalShortcut) {
        let rejection = ClipboardClipShortcutService.shared.assign(shortcut, to: entry.id)
        errorText = rejection.flatMap(message)
    }

    /// Nil for a refusal that only beeps: the clip is not pinned any more or
    /// the history is full, neither of which a sentence about keys explains.
    private func message(for rejection: ClipboardClipShortcuts.Rejection) -> String? {
        switch rejection {
        case .invalid:
            return l10n.s.shortcutInvalid
        case .vorssaint(let role):
            return String(format: l10n.s.shortcutConflictFormat, role.title(l10n.s))
        case .vorssaintTitle(let title):
            return String(format: l10n.s.shortcutConflictFormat, title)
        case .system:
            return String(format: l10n.s.shortcutConflictFormat, "macOS")
        case .otherClip(let id):
            let other = ClipboardHistoryService.shared.entries.first { $0.id == id }
            return String(format: l10n.s.shortcutConflictFormat, other.map(Self.label) ?? "")
        case .refused:
            return l10n.s.shortcutUnavailable
        case .notPinned, .notSaved:
            NSSound.beep()
            return nil
        }
    }

    private static func label(of clip: ClipboardHistoryEntry) -> String {
        String((clip.title ?? clip.preview).prefix(30))
    }
}
