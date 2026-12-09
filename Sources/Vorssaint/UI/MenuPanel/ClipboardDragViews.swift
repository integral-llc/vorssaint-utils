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

    private func providers(_ info: DropInfo) -> [NSItemProvider] { info.itemProviders(for: [.item]) }

    func validateDrop(info: DropInfo) -> Bool {
        let types = providers(info).flatMap(\.registeredTypeIdentifiers)
        return ClipboardDragBridge.admitsDrop(types)
    }

    func dropEntered(info: DropInfo) { isTargeted = true }
    func dropExited(info: DropInfo) { isTargeted = false }
    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .copy) }

    func performDrop(info: DropInfo) -> Bool {
        isTargeted = false
        return ClipboardDropLoader.accept(providers(info))
    }
}

/// Reads a drop's providers off the main thread, then hands the result to the
/// history on the main thread.
enum ClipboardDropLoader {
    /// True when the drop is taken up; the clip itself lands once the items
    /// have loaded. A refusal sounds the system beep.
    static func accept(_ providers: [NSItemProvider]) -> Bool {
        let types = providers.flatMap(\.registeredTypeIdentifiers)
        guard !providers.isEmpty, ClipboardDragBridge.admitsDrop(types) else { return false }
        let collector = Collector(typeIdentifiers: types)
        let group = DispatchGroup()
        for provider in providers { collector.load(provider, in: group) }
        group.notify(queue: .main) {
            if !ClipboardHistoryService.shared.addDropped(collector.dropped) { NSSound.beep() }
        }
        return true
    }

    private final class Collector {
        private let lock = NSLock()
        private var value: ClipboardDragBridge.Dropped

        init(typeIdentifiers: [String]) {
            value = ClipboardDragBridge.Dropped(typeIdentifiers: typeIdentifiers)
        }

        var dropped: ClipboardDragBridge.Dropped {
            lock.lock(); defer { lock.unlock() }
            return value
        }

        private func update(_ change: (inout ClipboardDragBridge.Dropped) -> Void) {
            lock.lock(); defer { lock.unlock() }
            change(&value)
        }

        func load(_ provider: NSItemProvider, in group: DispatchGroup) {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                group.enter()
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) { [self] item, _ in
                    defer { group.leave() }
                    if let url = Self.fileURL(from: item) { update { $0.fileURLs.append(url) } }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                loadImage(provider, in: group)
            } else if provider.canLoadObject(ofClass: URL.self) {
                loadLink(provider, in: group)
            } else if provider.canLoadObject(ofClass: String.self) {
                loadText(provider, in: group)
            }
        }

        private func loadText(_ provider: NSItemProvider, in group: DispatchGroup) {
            group.enter()
            _ = provider.loadObject(ofClass: String.self) { [self] text, _ in
                defer { group.leave() }
                if let text { update { $0.texts.append(text) } }
            }
        }

        /// A link that is not a web link is kept as text, as a copy of it is:
        /// its own string when the provider has one, else the URL's.
        private func loadLink(_ provider: NSItemProvider, in group: DispatchGroup) {
            group.enter()
            _ = provider.loadObject(ofClass: URL.self) { [self] url, _ in
                defer { group.leave() }
                guard let url else { return }
                update { $0.webURLs.append(url) }
                guard !ClipboardDragBridge.isWebURL(url) else { return }
                if provider.canLoadObject(ofClass: String.self) {
                    loadText(provider, in: group)
                } else {
                    update { $0.texts.append(url.absoluteString) }
                }
            }
        }

        private func loadImage(_ provider: NSItemProvider, in group: DispatchGroup) {
            let isPNG = provider.hasItemConformingToTypeIdentifier(UTType.png.identifier)
            let identifier = isPNG ? UTType.png.identifier : UTType.image.identifier
            group.enter()
            _ = provider.loadDataRepresentation(forTypeIdentifier: identifier) { [self] data, _ in
                defer { group.leave() }
                guard let data else { return }
                update { if isPNG { $0.pngData = data } else { $0.otherImageData = data } }
            }
        }

        private static func fileURL(from item: NSSecureCoding?) -> URL? {
            if let url = item as? URL { return url }
            if let data = item as? Data { return URL(dataRepresentation: data, relativeTo: nil) }
            return nil
        }
    }
}
