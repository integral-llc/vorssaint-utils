// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine

/// Connects `ClipboardPasteQueue` to the app: the batch selection it starts
/// from, the Paste Next hotkey, the paste path ⌘1-9 uses, the counter, and the
/// events that end a queue. Main thread only.
final class ClipboardPasteQueueService {
    private unowned let history: ClipboardHistoryService
    private let hotkey = QuickToolHotkey(id: 2100)
    private var selectionOrder = ClipboardSelectionOrder()
    private var selectionObservation: AnyCancellable?
    private var entriesObservation: AnyCancellable?
    private var activationObserver: NSObjectProtocol?
    private var lockObserver: NSObjectProtocol?
    private var escapeMonitor: Any?
    /// See `ClipboardPasteQueue.escapeEnds`.
    private var counterVisibleUntil = Date.distantPast
    /// Set from the press until the paste path reports back, so a second press
    /// inside the paste delay cannot replace the first paste or be refused.
    private var pasteInFlight: UUID?

    private static let lockNotification = Notification.Name("com.apple.screenIsLocked")
    private static let hudSeconds: TimeInterval = 1.5
    private static let escapeKeyCode: UInt16 = 53
    /// Safety net: a paste path that never reports must not freeze the queue.
    /// It must outlast the pasteboard lane and the paste delay, or a press could
    /// start while the lane still holds the previous write. The paste path uses
    /// the lane twice (the write and the change-count read), so two timeouts.
    private static let inFlightLimit: TimeInterval = 2 * ClipboardHistoryService.pasteboardTimeout + 1

    private(set) lazy var queue = ClipboardPasteQueue(
        setHotkeyRegistered: { [weak self] in self?.setHotkey($0) ?? false },
        didEnd: { [weak self] in self?.queueEnded($0) })

    var isActive: Bool { queue.isActive }

    init(history: ClipboardHistoryService) {
        self.history = history
        hotkey.onPress = { [weak self] in self?.pasteNext() }
    }

    /// Keeps click order beside the batch selection, which is a set. Always
    /// on, since the clicks come before any queue exists.
    func recordSelectionOrder() {
        selectionObservation = history.$quickBatchEntryIDs.sink { [weak self] selection in
            self?.selectionChanged(selection)
        }
    }

    private func selectionChanged(_ selection: Set<UUID>) {
        let known = Set(selectionOrder.ids)
        // The list is only needed to place ids that joined together.
        let shown = selection.isSubset(of: known) ? [] : history.filteredQuickEntries.map(\.id)
        selectionOrder.update(selection: selection, shownOrder: shown)
    }

    // MARK: - Start and end

    /// The window closes as it does for a normal paste, and nothing is pasted
    /// until the shortcut is pressed.
    func startFromSelection() {
        let present = Set(history.entries.map(\.id))
        let ids = selectionOrder.ids.filter {
            history.quickBatchEntryIDs.contains($0) && present.contains($0)
        }
        guard ids.count >= 2 else { return }
        history.hideHistoryWindow()
        guard queue.start(ids) else { return }
        installObservers()
    }

    func end(_ reason: ClipboardPasteQueueEnd) {
        queue.end(reason)
    }

    /// Takes the key back after a shortcut field released it, or after the
    /// combination was changed, while a queue is running.
    func syncHotkey() {
        queue.reregisterHotkey()
    }

    private func setHotkey(_ registered: Bool) -> Bool {
        guard registered else {
            hotkey.unregister()
            return false
        }
        let role = GlobalShortcutRole.clipboardPasteNext
        return hotkey.sync(enabled: true, shortcut: role.savedShortcut, storageKey: role.storageKey)
    }

    private func queueEnded(_ reason: ClipboardPasteQueueEnd) {
        removeObservers()
        counterVisibleUntil = .distantPast
        pasteInFlight = nil
        let text = FeatureStrings.clipboardPasteQueue(L10n.shared.language)
        switch reason {
        case .escape, .entriesGone:
            QuickToolHUD.show(icon: "xmark.circle", message: text.queueEnded)
            announce(text.queueEnded)
        case .shortcutUnavailable:
            QuickToolHUD.show(icon: "exclamationmark.triangle", message: L10n.shared.s.shortcutUnavailable,
                              showsFullMessage: true)
            announce(L10n.shared.s.shortcutUnavailable)
        case .finished, .replaced, .frontAppIsVorssaint, .screenLocked, .historyOff:
            break
        }
    }

    // MARK: - Paste Next

    private func pasteNext() {
        guard queue.isActive, pasteInFlight == nil else { return }
        if Self.vorssaintIsFront {
            queue.end(.frontAppIsVorssaint)
            return
        }
        // The window's own key handling would race the paste.
        guard history.historyWindow?.isVisible != true else {
            NSSound.beep()
            return
        }
        guard let step = queue.peek(in: history.entries) else { return }
        history.rememberPasteTarget()
        let token = UUID()
        pasteInFlight = token
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.inFlightLimit) { [weak self] in
            if self?.pasteInFlight == token { self?.pasteInFlight = nil }
        }
        // A queue that ends during the paste delay (Esc, a lock) clears the
        // token, and a clip deleted meanwhile leaves history; either way the
        // clip already written stays on the clipboard unpasted.
        history.copyQuickEntries([step.entry], didFinish: { [weak self] outcome in
            self?.pasteFinished(step, outcome: outcome, token: token)
        }, stillWanted: { [weak self] in
            guard let self, self.pasteInFlight == token else { return false }
            return self.queue.stillWants(step, in: self.history.entries)
        })
    }

    private func pasteFinished(_ step: ClipboardPasteQueue.Step, outcome: ClipboardPasteOutcome, token: UUID) {
        if pasteInFlight == token { pasteInFlight = nil }
        switch outcome {
        case .pasted:
            // A queue ended or replaced meanwhile no longer holds the clip.
            if queue.commit(step, in: history.entries) {
                showCounter(position: step.position, total: step.total)
            }
        case .writeFailed:
            queue.skip(step, in: history.entries)
        case .notPasted:
            break
        }
    }

    private static var vorssaintIsFront: Bool {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Bundle.main.bundleIdentifier
    }

    /// The island and the HUD are both silent to VoiceOver, so progress is
    /// spoken as well. Main thread, like every caller here.
    private func announce(_ message: String) {
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: message,
                                        .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }

    private func showCounter(position: Int, total: Int) {
        announce(ClipboardLibraryAccessibility.queueProgress(position: position, total: total,
                                                             language: L10n.shared.language))
        let text = FeatureStrings.clipboardPasteQueue(L10n.shared.language)
        let counter = text.counter(position: position, total: total)
        if NotchService.shared.showPasteQueueProgress(counter, queue: text.queueTitle) {
            counterVisibleUntil = Date().addingTimeInterval(NotchEvent.clipboard.duration)
        } else {
            QuickToolHUD.show(icon: "list.number", message: counter)
            counterVisibleUntil = Date().addingTimeInterval(Self.hudSeconds)
        }
    }

    // MARK: - Ending events

    private func installObservers() {
        removeObservers()
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            if app?.bundleIdentifier == Bundle.main.bundleIdentifier { self?.queue.end(.frontAppIsVorssaint) }
        }
        lockObserver = DistributedNotificationCenter.default().addObserver(
            forName: Self.lockNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.queue.end(.screenLocked) }
        entriesObservation = queue.reconcileAfterChanges(to: history.$entries) { [weak self] in
            self?.history.entries ?? []
        }
        // Listen-only: the key still reaches the app in front.
        escapeMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.keyCode == Self.escapeKeyCode,
                  event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty,
                  ClipboardPasteQueue.escapeEnds(at: Date(), visibleUntil: self.counterVisibleUntil) else { return }
            self.queue.end(.escape)
        }
    }

    private func removeObservers() {
        if let activationObserver { NSWorkspace.shared.notificationCenter.removeObserver(activationObserver) }
        if let lockObserver { DistributedNotificationCenter.default().removeObserver(lockObserver) }
        if let escapeMonitor { NSEvent.removeMonitor(escapeMonitor) }
        activationObserver = nil
        lockObserver = nil
        escapeMonitor = nil
        entriesObservation = nil
    }
}
