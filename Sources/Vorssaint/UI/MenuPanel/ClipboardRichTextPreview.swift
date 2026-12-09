// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// A formatted clip as it will paste. The plain text shows until the
/// formatting is read, and stays if the sidecar is gone, which is also what
/// a paste would then put down.
struct ClipboardRichTextPreview: View {
    let entry: ClipboardHistoryEntry

    @State private var rendered: (file: String, text: NSAttributedString)?

    var body: some View {
        Group {
            if let rendered, rendered.file == entry.richTextFile {
                ClipboardAttributedTextView(text: rendered.text)
                    .background(
                        // Formatting carries its own colors, mostly dark text
                        // made for a light page, so it gets one in Dark Mode too.
                        RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white)
                    )
                    .padding(8)
            } else {
                ClipboardTextPreview(text: entry.text)
            }
        }
        .task(id: entry.richTextFile) {
            guard let name = entry.richTextFile else { return }
            // The file read leaves the main thread; RTF import is cheap and
            // NSAttributedString cannot cross back.
            let payload = await Task.detached(priority: .userInitiated) {
                ClipboardRichText.payload(named: name)
            }.value
            guard !Task.isCancelled, let payload,
                  let text = ClipboardRichText.attributedString(payload) else { return }
            rendered = (name, text)
        }
    }
}

/// Read-only, selectable formatted text, scrolling like the plain preview.
private struct ClipboardAttributedTextView: NSViewRepresentable {
    let text: NSAttributedString

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        guard let textView = scroll.documentView as? NSTextView else { return scroll }
        textView.drawsBackground = false
        textView.isEditable = false
        textView.isSelectable = true
        textView.isRichText = true
        textView.textContainerInset = NSSize(width: 8, height: 10)
        textView.textContainer?.widthTracksTextView = true
        textView.textStorage?.setAttributedString(text)
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let textView = scroll.documentView as? NSTextView,
              textView.textStorage?.isEqual(to: text) == false else { return }
        textView.textStorage?.setAttributedString(text)
        textView.scroll(.zero)
    }
}
