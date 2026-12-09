// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Combine
import Foundation

/// Why a paste queue stopped. The glue decides which of these deserve a
/// notice; the machine only reports.
enum ClipboardPasteQueueEnd: Equatable {
    case finished
    case escape
    case replaced
    case frontAppIsVorssaint
    case screenLocked
    case entriesGone
    case historyOff
    /// macOS or another app already holds the Paste Next combination.
    case shortcutUnavailable
}

/// What became of one paste attempt, as the paste path reports it.
enum ClipboardPasteOutcome: Equatable {
    /// The clip was written and the paste keystroke went out.
    case pasted
    /// The clip's content could no longer be written (purged image, missing file).
    case writeFailed
    /// The clip may be on the pasteboard but nothing was pasted (no target,
    /// the user switched apps). The clip stays waiting.
    case notPasted
}

/// A queue of clips pasted one per press of a global shortcut. Pure state: it
/// knows nothing of the pasteboard, the windows or the hotkey itself, which it
/// reaches only through `setHotkeyRegistered`. That callback is asked for true
/// exactly while a queue is active, so the shortcut never blocks other apps
/// when idle; it answers whether the key is held. Main thread only, like the
/// service that drives it.
final class ClipboardPasteQueue {
    /// One paste: the clip to put on the pasteboard and the counter to show.
    /// `total` counts clips still pasteable at that moment, so a clip deleted
    /// from history meanwhile shrinks it instead of leaving a gap.
    struct Step: Equatable {
        let entry: ClipboardHistoryEntry
        let position: Int
        let total: Int
    }

    private let setHotkeyRegistered: (Bool) -> Bool
    private let didEnd: (ClipboardPasteQueueEnd) -> Void
    private var ids: [UUID] = []
    private var cursor = 0
    private var pasted = 0

    private(set) var isActive = false

    init(setHotkeyRegistered: @escaping (Bool) -> Bool,
         didEnd: @escaping (ClipboardPasteQueueEnd) -> Void = { _ in }) {
        self.setHotkeyRegistered = setHotkeyRegistered
        self.didEnd = didEnd
    }

    /// Esc ends a queue only while the counter is on screen, so a stray Esc
    /// long after the last paste is left to the app it was meant for.
    static func escapeEnds(at now: Date, visibleUntil: Date) -> Bool {
        now < visibleUntil
    }

    /// Begins a queue in the given order. A queue needs two clips to mean
    /// anything; fewer leaves everything as it was. Starting while one runs
    /// replaces it. A shortcut that cannot be held ends the queue at once.
    @discardableResult
    func start(_ clipIDs: [UUID]) -> Bool {
        var seen = Set<UUID>()
        let ordered = clipIDs.filter { seen.insert($0).inserted }
        guard ordered.count >= 2 else { return false }
        end(.replaced)
        ids = ordered
        cursor = 0
        pasted = 0
        isActive = true
        guard setHotkeyRegistered(true) else {
            end(.shortcutUnavailable)
            return false
        }
        return true
    }

    /// Takes the shortcut again after it was released or changed. If it can no
    /// longer be held the queue ends, since nothing could advance it.
    func reregisterHotkey() {
        guard isActive else { return }
        if !setHotkeyRegistered(true) { end(.shortcutUnavailable) }
    }

    /// The next clip to paste, skipping any no longer in `entries`, without
    /// using it up: the queue only moves on through `commit` or `skip`, so a
    /// paste that never happened costs no clip. Ends the queue at once when
    /// nothing is left.
    func peek(in entries: [ClipboardHistoryEntry]) -> Step? {
        guard isActive else { return nil }
        let byID = Dictionary(entries.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        guard let index = ids[cursor...].firstIndex(where: { byID[$0] != nil }),
              let entry = byID[ids[index]] else {
            end(.entriesGone)
            return nil
        }
        let remaining = ids[(index + 1)...].filter { byID[$0] != nil }.count
        return Step(entry: entry, position: pasted + 1, total: pasted + 1 + remaining)
    }

    /// The step was pasted: count it and move past it. Ends the queue when it
    /// was the last one. False when the queue no longer holds that clip next
    /// (it ended or was replaced meanwhile), which counts nothing.
    @discardableResult
    func commit(_ step: Step, in entries: [ClipboardHistoryEntry]) -> Bool {
        guard advance(past: step) else { return false }
        pasted += 1
        finishIfExhausted(entries, reason: .finished)
        return true
    }

    /// The step's clip could not be written: leave it behind as if deleted,
    /// without counting it as pasted.
    func skip(_ step: Step, in entries: [ClipboardHistoryEntry]) {
        guard advance(past: step) else { return }
        finishIfExhausted(entries, reason: .entriesGone)
    }

    /// Whether `step` is still worth pasting: the queue still has it ahead
    /// and history still holds it. Asked again just before the keystroke, as
    /// the clip can be deleted while the paste waits.
    func stillWants(_ step: Step, in entries: [ClipboardHistoryEntry]) -> Bool {
        guard isActive, ids[cursor...].contains(step.entry.id) else { return false }
        return entries.contains { $0.id == step.entry.id }
    }

    /// Hands out and uses up the next clip in one go, for callers that need no
    /// confirmation.
    func next(in entries: [ClipboardHistoryEntry]) -> Step? {
        guard let step = peek(in: entries) else { return nil }
        commit(step, in: entries)
        return step
    }

    private func advance(past step: Step) -> Bool {
        guard isActive, let index = ids[cursor...].firstIndex(of: step.entry.id) else { return false }
        cursor = index + 1
        return true
    }

    private func finishIfExhausted(_ entries: [ClipboardHistoryEntry], reason: ClipboardPasteQueueEnd) {
        let present = Set(entries.map(\.id))
        if !ids[cursor...].contains(where: present.contains) { end(reason) }
    }

    /// Called when history changes: a queue whose remaining clips are all gone
    /// has nothing left to wait for.
    func reconcile(with entries: [ClipboardHistoryEntry]) {
        guard isActive else { return }
        let present = Set(entries.map(\.id))
        if !ids[cursor...].contains(where: present.contains) { end(.entriesGone) }
    }

    func end(_ reason: ClipboardPasteQueueEnd) {
        guard isActive else { return }
        isActive = false
        ids = []
        cursor = 0
        pasted = 0
        _ = setHotkeyRegistered(false)
        didEnd(reason)
    }
}

extension ClipboardPasteQueue {
    /// Reconciles once a history change has settled. A recopy takes a clip
    /// out and puts it back under the same id in two writes, and the history
    /// publishes each one, before the property even changes; reconciling
    /// there would see the last waiting clip gone halfway and end the queue.
    /// On the next main-queue turn `current` reads the finished list.
    func reconcileAfterChanges<P: Publisher>(to changes: P, current: @escaping () -> [ClipboardHistoryEntry])
        -> AnyCancellable where P.Failure == Never {
        changes.receive(on: DispatchQueue.main).sink { [weak self] _ in self?.reconcile(with: current()) }
    }
}

/// The order a batch selection was clicked in. The selection itself is a set,
/// so the order is kept beside it: ids that join together (select all, a
/// shift-click range) enter in the order the list shows them.
struct ClipboardSelectionOrder: Equatable {
    private(set) var ids: [UUID] = []

    mutating func update(selection: Set<UUID>, shownOrder: [UUID]) {
        var kept = ids.filter(selection.contains)
        var known = Set(kept)
        for id in shownOrder where selection.contains(id) && known.insert(id).inserted {
            kept.append(id)
        }
        // A selected clip the list no longer shows still belongs to the batch.
        for id in selection.subtracting(known).sorted(by: { $0.uuidString < $1.uuidString }) {
            kept.append(id)
        }
        ids = kept
    }
}
