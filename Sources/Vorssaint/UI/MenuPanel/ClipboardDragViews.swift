// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI
import UniformTypeIdentifiers

extension View {
    /// A clip dragged out as what pasting it would write. Reads the clip's
    /// stored content when the drag starts; it never touches the pasteboard
    /// or records a use. A click, double-click and hover still reach the row,
    /// since a drag only begins once the pointer moves. A files clip drags
    /// through an AppKit session so every file goes along.
    @ViewBuilder
    func clipboardDragSource(_ entry: ClipboardHistoryEntry, hint: String) -> some View {
        if entry.kind == .files {
            modifier(ClipboardFileDragModifier(entry: entry)).accessibilityHint(hint)
        } else {
            onDrag {
                let payload = ClipboardHistoryService.plannedWrite(for: [entry]).map(ClipboardDragBridge.payload(for:))
                return payload.flatMap(ClipboardDragBridge.itemProvider(for:)) ?? NSItemProvider()
            }
            .accessibilityHint(hint)
        }
    }

    /// Files, images, links and text dropped here become history clips. No
    /// target exists while history is off.
    func clipboardDropTarget(enabled: Bool, hint: String) -> some View {
        modifier(ClipboardDropTarget(enabled: enabled, hint: hint))
    }
}

private struct ClipboardDropTarget: ViewModifier {
    let enabled: Bool
    let hint: String
    @State private var isTargeted = false

    func body(content: Content) -> some View {
        content
            .onDrop(of: enabled ? [.item] : [], delegate: ClipboardDropDelegate(isTargeted: $isTargeted))
            .overlay {
                if enabled, isTargeted {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                        .background(Color.accentColor.opacity(0.08))
                        .overlay {
                            Text(hint)
                                .font(.system(size: 12, weight: .semibold))
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(.regularMaterial, in: Capsule())
                        }
                        .padding(4)
                        .allowsHitTesting(false)
                }
            }
            // The overlay only exists during a drag, so VoiceOver gets the hint
            // from the container; `.contain` leaves each row its own. Not an
            // `if enabled` branch, which would rebuild the content on a toggle.
            .accessibilityElement(children: .contain)
            .accessibilityHint(enabled ? hint : "")
    }
}

/// A drag out of the same panel fails validation, so it never lights the
/// highlight; the highlight follows `dropEntered`, which only a valid drop gets.
private struct ClipboardDropDelegate: DropDelegate {
    @Binding var isTargeted: Bool

    func validateDrop(info: DropInfo) -> Bool {
        ClipboardDragBridge.admitsDrop(hasItemsConforming: info.hasItemsConforming(to:))
    }

    func dropEntered(info: DropInfo) { isTargeted = true }
    func dropExited(info: DropInfo) { isTargeted = false }
    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .copy) }

    func performDrop(info: DropInfo) -> Bool {
        isTargeted = false
        return ClipboardDropLoader.accept(info.itemProviders(for: [.item])) { items in
            guard let items else { return NSSound.beep() }
            ClipboardHistoryService.shared.addDropped(items) { kept in
                if !kept { NSSound.beep() }
            }
        }
    }
}
