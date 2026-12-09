// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import SwiftUI

/// Drags a files clip out as one pasteboard item per file, so Finder or Mail
/// receives every file a paste would write. SwiftUI's `onDrag` carries one
/// provider, hence the AppKit session, started the way the command bar's file
/// rows start theirs. A click, double-click and hover still reach the row:
/// the drag only begins once the pointer has moved.
struct ClipboardFileDragModifier: ViewModifier {
    let entry: ClipboardHistoryEntry
    @State private var source = ClipboardFileDragSource()

    func body(content: Content) -> some View {
        content
            .background(ClipboardFileDragAnchor(source: source))
            .simultaneousGesture(
                DragGesture(minimumDistance: 4)
                    .onChanged { _ in source.begin(entry) }
            )
    }
}

final class ClipboardFileDragSource: NSObject, NSDraggingSource {
    weak var view: NSView?
    private var isDragging = false

    /// Main thread: runs from the gesture. The files are read when the drag
    /// starts, so one deleted since the clip was copied is left out.
    func begin(_ entry: ClipboardHistoryEntry) {
        // The gesture keeps reporting while the pointer moves; only the first
        // report starts a session, and only from a real drag event.
        guard !isDragging, let view, let event = NSApp.currentEvent,
              event.type == .leftMouseDragged,
              let write = ClipboardHistoryService.plannedWrite(for: [entry]) else { return }
        let urls = ClipboardDragBridge.payload(for: write).fileURLs
        guard !urls.isEmpty else { return }
        isDragging = true
        let point = view.convert(event.locationInWindow, from: nil)
        let items = zip(urls, ClipboardDragBridge.fileItems(for: urls)).enumerated().map { index, pair in
            let item = NSDraggingItem(pasteboardWriter: pair.1)
            let offset = CGFloat(min(index, 3)) * 4
            item.setDraggingFrame(NSRect(x: point.x - 16 + offset, y: point.y - 16 - offset, width: 32, height: 32),
                                  contents: NSWorkspace.shared.icon(forFile: pair.0.path))
            return item
        }
        view.beginDraggingSession(with: items, event: event, source: self)
    }

    func draggingSession(_ session: NSDraggingSession,
                         sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        .copy
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint,
                         operation: NSDragOperation) {
        isDragging = false
    }
}

/// The row's own AppKit view, which the drag session starts from. It never
/// takes the mouse, so clicks and hovers still land on the SwiftUI row.
private struct ClipboardFileDragAnchor: NSViewRepresentable {
    let source: ClipboardFileDragSource

    func makeNSView(context: Context) -> NSView {
        let view = PassthroughView()
        source.view = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        source.view = view
    }

    private final class PassthroughView: NSView {
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}
