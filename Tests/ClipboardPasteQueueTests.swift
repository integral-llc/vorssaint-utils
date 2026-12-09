// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Carbon.HIToolbox
import Combine
import Foundation

/// The paste queue: the order it pastes in, when it ends, and that its
/// shortcut is held only while it runs.
enum ClipboardPasteQueueTests {
    static func run(_ suite: TestSuite) {
        clickOrder(suite)
        advancing(suite)
        peekAndCommit(suite)
        deletedMidPaste(suite)
        failedWrites(suite)
        keyLoss(suite)
        escapeTiming(suite)
        endings(suite)
        deletedClips(suite)
        recopies(suite)
        replacing(suite)
        hotkey(suite)
        defaults(suite)
        strings(suite)
    }

    private static func clips(_ count: Int) -> [ClipboardHistoryEntry] {
        (0..<count).map { ClipboardHistoryEntry(text: "clip \($0)") }
    }

    private final class Recorder {
        var hotkey: [Bool] = []
        var ends: [ClipboardPasteQueueEnd] = []
        /// What the injected registrar answers when asked to hold the key.
        var accepts = true

        lazy var queue = ClipboardPasteQueue(
            setHotkeyRegistered: { [unowned self] wanted in
                hotkey.append(wanted)
                return wanted && accepts
            },
            didEnd: { [unowned self] in ends.append($0) })
    }

    private static func clickOrder(_ suite: TestSuite) {
        let list = clips(5)
        let ids = list.map(\.id)
        var order = ClipboardSelectionOrder()
        order.update(selection: [ids[3]], shownOrder: ids)
        order.update(selection: [ids[3], ids[1]], shownOrder: ids)
        order.update(selection: [ids[3], ids[1], ids[4]], shownOrder: ids)
        suite.expect(order.ids == [ids[3], ids[1], ids[4]],
                     "the queue order is the order the clips were clicked, not the list order")

        order.update(selection: [ids[3], ids[4]], shownOrder: ids)
        suite.expect(order.ids == [ids[3], ids[4]], "a clip clicked off the selection leaves the order")

        order.update(selection: [ids[3], ids[4], ids[2], ids[0]], shownOrder: ids)
        suite.expect(order.ids == [ids[3], ids[4], ids[0], ids[2]],
                     "clips selected together, as by select all, join in the order the list shows them")

        order.update(selection: [], shownOrder: ids)
        suite.expect(order.ids.isEmpty, "clearing the selection clears the order")

        order.update(selection: [ids[2]], shownOrder: [])
        suite.expect(order.ids == [ids[2]], "a selected clip the list no longer shows is still kept")
    }

    private static func advancing(_ suite: TestSuite) {
        let list = clips(3)
        let recorder = Recorder()
        let queue = recorder.queue
        suite.expect(!queue.isActive && queue.next(in: list) == nil, "an idle queue pastes nothing")
        queue.start([list[2].id, list[0].id, list[1].id])
        let first = queue.next(in: list)
        suite.expect(first?.entry.id == list[2].id && first?.position == 1 && first?.total == 3,
                     "the first press pastes the first clicked clip and reads 1 of 3")
        let second = queue.next(in: list)
        suite.expect(second?.entry.id == list[0].id && second?.position == 2 && second?.total == 3
                     && queue.isActive, "the next press pastes the next clip and the queue goes on")
        let last = queue.next(in: list)
        suite.expect(last?.entry.id == list[1].id && last?.position == 3 && last?.total == 3,
                     "the last clip reads 3 of 3")
        suite.expect(!queue.isActive && recorder.ends == [.finished],
                     "the queue ends after its last clip is pasted")
        suite.expect(queue.next(in: list) == nil, "a finished queue pastes nothing more")
    }

    private static func peekAndCommit(_ suite: TestSuite) {
        let list = clips(3)
        let ids = list.map(\.id)
        let recorder = Recorder()
        let queue = recorder.queue
        queue.start(ids)
        let first = queue.peek(in: list)
        let again = queue.peek(in: list)
        suite.expect(first != nil && first == again,
                     "peeking does not advance: a press ignored mid-paste leaves the same clip next")
        suite.expect(first?.position == 1 && first?.total == 3, "a peeked first clip reads 1 of 3")

        if let first { queue.commit(first, in: list) }
        let second = queue.peek(in: list)
        suite.expect(second?.entry.id == ids[1] && second?.position == 2 && second?.total == 3,
                     "committing moves on to the next clip and counts one pasted")

        if let first {
            suite.expect(!queue.commit(first, in: list) && queue.peek(in: list)?.entry.id == ids[1],
                         "committing a clip twice counts nothing the second time")
        }
        if let second { queue.commit(second, in: list) }
        if let last = queue.peek(in: list) {
            queue.commit(last, in: list)
            suite.expect(!queue.isActive && recorder.ends == [.finished],
                         "committing the last clip finishes the queue")
        } else {
            suite.expect(false, "the third clip is still waiting")
        }

        let stale = Recorder()
        stale.queue.start(ids)
        let step = stale.queue.peek(in: list)
        stale.queue.end(.escape)
        stale.queue.start(ids)
        suite.expect(step.map { stale.queue.commit($0, in: list) } == true
                     && stale.queue.peek(in: list)?.position == 2,
                     "a paste that finishes after a restart only counts for a clip the new queue still holds")
        stale.queue.end(.escape)
        suite.expect(step.map { stale.queue.commit($0, in: list) } == false,
                     "a paste that finishes after the queue ended counts nothing")
    }

    /// The clip being pasted is deleted during the paste delay while another
    /// waits: the keystroke is withdrawn and the next press pastes the other.
    private static func deletedMidPaste(_ suite: TestSuite) {
        let list = clips(3)
        let ids = list.map(\.id)
        let recorder = Recorder()
        let queue = recorder.queue
        queue.start([ids[0], ids[1]])
        guard let step = queue.peek(in: list) else {
            suite.expect(false, "the first clip is next")
            return
        }
        suite.expect(queue.stillWants(step, in: list), "a clip still in history and next is still wanted")
        let afterDelete = list.filter { $0.id != ids[0] }
        queue.reconcile(with: afterDelete)
        suite.expect(queue.isActive && !queue.stillWants(step, in: afterDelete),
                     "a clip deleted mid-paste is no longer wanted, though another keeps the queue going")
        suite.expect(queue.peek(in: afterDelete)?.entry.id == ids[1],
                     "the clip still waiting is next")
        queue.end(.escape)
        suite.expect(!queue.stillWants(step, in: list), "an ended queue wants nothing")
        queue.start([ids[1], ids[2]])
        suite.expect(!queue.stillWants(step, in: list), "a queue started since does not want the old clip")
    }

    private static func failedWrites(_ suite: TestSuite) {
        let list = clips(3)
        let ids = list.map(\.id)
        let recorder = Recorder()
        let queue = recorder.queue
        queue.start(ids)
        guard let failed = queue.peek(in: list) else {
            suite.expect(false, "a started queue has a first clip")
            return
        }
        queue.skip(failed, in: list)
        let next = queue.peek(in: list)
        suite.expect(next?.entry.id == ids[1] && next?.position == 1 && next?.total == 2 && queue.isActive,
                     "a clip that cannot be written is skipped and the counter does not claim it was pasted")

        let tail = Recorder()
        tail.queue.start(ids)
        if let first = tail.queue.peek(in: list) { tail.queue.commit(first, in: list) }
        if let second = tail.queue.peek(in: list) { tail.queue.commit(second, in: list) }
        let startedAt = tail.ends
        suite.expect(startedAt.isEmpty, "two of three pasted leaves the queue running")
        if let last = tail.queue.peek(in: list) { tail.queue.skip(last, in: list) }
        suite.expect(!tail.queue.isActive && tail.ends == [.entriesGone],
                     "skipping the last clip ends the queue as gone, not as finished")
    }

    private static func keyLoss(_ suite: TestSuite) {
        let ids = clips(3).map(\.id)
        let refusing = Recorder()
        refusing.queue.start(ids)
        refusing.accepts = false
        refusing.queue.reregisterHotkey()
        suite.expect(!refusing.queue.isActive && refusing.ends == [.shortcutUnavailable]
                     && refusing.hotkey == [true, true, false],
                     "a failed re-registration ends the queue with the shortcut notice and releases the key")

        let holding = Recorder()
        holding.queue.start(ids)
        holding.queue.reregisterHotkey()
        suite.expect(holding.queue.isActive && holding.ends.isEmpty,
                     "a successful re-registration keeps the queue")

        let idle = Recorder()
        idle.accepts = false
        idle.queue.reregisterHotkey()
        suite.expect(idle.hotkey.isEmpty && idle.ends.isEmpty, "re-registering an idle queue does nothing")

        let blocked = Recorder()
        blocked.accepts = false
        suite.expect(!blocked.queue.start(ids) && !blocked.queue.isActive
                     && blocked.ends == [.shortcutUnavailable],
                     "a queue whose shortcut is refused at the start never runs")
    }

    private static func escapeTiming(_ suite: TestSuite) {
        let now = Date()
        suite.expect(ClipboardPasteQueue.escapeEnds(at: now, visibleUntil: now.addingTimeInterval(0.5)),
                     "Esc ends the queue while the counter is still visible")
        suite.expect(!ClipboardPasteQueue.escapeEnds(at: now, visibleUntil: now),
                     "Esc at the instant the counter goes away is left to the app in front")
        suite.expect(!ClipboardPasteQueue.escapeEnds(at: now, visibleUntil: now.addingTimeInterval(-0.5)),
                     "Esc after the counter went away is left to the app in front")
        suite.expect(!ClipboardPasteQueue.escapeEnds(at: now, visibleUntil: .distantPast),
                     "Esc before any paste is left to the app in front")

        let glue = (try? String(
            contentsOfFile: "Sources/Vorssaint/Services/Clipboard/ClipboardHistoryService+PasteQueue.swift",
            encoding: .utf8)) ?? ""
        suite.expect(glue.contains("queue.isActive, pasteInFlight == nil"),
                     "a Paste Next press while a paste is in flight is ignored")
        suite.expect(glue.contains("queue.peek(in:") && !glue.contains("queue.next(in:"),
                     "the service peeks and commits after the paste instead of using the clip up front")
    }

    private static func endings(_ suite: TestSuite) {
        let list = clips(4)
        let ids = list.map(\.id)
        let reasons: [ClipboardPasteQueueEnd] = [.escape, .frontAppIsVorssaint, .screenLocked, .historyOff,
                                                 .shortcutUnavailable]
        for reason in reasons {
            let recorder = Recorder()
            recorder.queue.start(ids)
            _ = recorder.queue.next(in: list)
            recorder.queue.end(reason)
            suite.expect(!recorder.queue.isActive && recorder.ends == [reason]
                         && recorder.queue.next(in: list) == nil,
                         "\(reason) ends the queue and nothing is pasted after it")
        }
        let recorder = Recorder()
        recorder.queue.end(.escape)
        suite.expect(recorder.ends.isEmpty && recorder.hotkey.isEmpty, "ending an idle queue does nothing")

        recorder.queue.start([ids[0]])
        suite.expect(!recorder.queue.isActive && recorder.hotkey.isEmpty,
                     "one clip is not a queue")
        recorder.queue.start([ids[0], ids[0]])
        suite.expect(!recorder.queue.isActive, "the same clip twice is still one clip")
    }

    private final class History: ObservableObject {
        @Published var entries: [ClipboardHistoryEntry]
        init(_ entries: [ClipboardHistoryEntry]) { self.entries = entries }

        /// What promote does when a saved clip is copied again: out, then back
        /// in at the top under the same id, as two published writes.
        func recopy(_ id: UUID) {
            guard let entry = entries.first(where: { $0.id == id }) else { return }
            entries.removeAll { $0.id == id }
            entries.insert(entry.recopied(), at: 0)
        }
    }

    private static func settle() {
        let until = Date().addingTimeInterval(0.05)
        while Date() < until { RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.01)) }
    }

    /// The service's history observation, driven through a real publisher.
    private static func recopies(_ suite: TestSuite) {
        let list = clips(2)
        let history = History(list)
        let recorder = Recorder()
        recorder.queue.start(list.map(\.id))
        let observation = recorder.queue.reconcileAfterChanges(to: history.$entries) { history.entries }
        _ = recorder.queue.next(in: history.entries)
        history.recopy(list[1].id)
        settle()
        suite.expect(recorder.queue.isActive && recorder.ends.isEmpty
                     && recorder.queue.peek(in: history.entries)?.entry.id == list[1].id,
                     "recopying the last waiting clip keeps the queue, with that clip still next")
        history.entries.removeAll { $0.id == list[1].id }
        settle()
        suite.expect(!recorder.queue.isActive && recorder.ends == [.entriesGone],
                     "deleting the last waiting clip still ends the queue once the change settles")
        observation.cancel()
    }

    private static func deletedClips(_ suite: TestSuite) {
        let list = clips(4)
        let ids = list.map(\.id)
        let recorder = Recorder()
        let queue = recorder.queue
        queue.start(ids)
        _ = queue.next(in: list)
        let withoutSecond = list.filter { $0.id != ids[1] }
        let step = queue.next(in: withoutSecond)
        suite.expect(step?.entry.id == ids[2] && step?.position == 2 && step?.total == 3,
                     "a deleted clip is skipped: the exact next clip is pasted and the total shrinks")

        let alone = Recorder()
        alone.queue.start(ids)
        _ = alone.queue.next(in: list)
        suite.expect(alone.queue.next(in: [list[0]]) == nil && alone.ends == [.entriesGone]
                     && !alone.queue.isActive,
                     "when every remaining clip is gone the queue ends instead of pasting")

        let watching = Recorder()
        watching.queue.start(ids)
        _ = watching.queue.next(in: list)
        watching.queue.reconcile(with: [list[0], list[1]])
        suite.expect(watching.queue.isActive, "a clip still waiting keeps the queue alive")
        watching.queue.reconcile(with: [list[0]])
        suite.expect(!watching.queue.isActive && watching.ends == [.entriesGone],
                     "history losing every remaining clip ends the queue at once")

        let lastGone = Recorder()
        lastGone.queue.start(ids)
        _ = lastGone.queue.next(in: list)
        let tail = lastGone.queue.next(in: list.filter { $0.id != ids[3] && $0.id != ids[1] })
        suite.expect(tail?.entry.id == ids[2] && tail?.total == 2 && lastGone.ends == [.finished],
                     "skipping the deleted tail makes the last live clip the last one")
    }

    private static func replacing(_ suite: TestSuite) {
        let list = clips(5)
        let ids = list.map(\.id)
        let recorder = Recorder()
        let queue = recorder.queue
        queue.start([ids[0], ids[1]])
        _ = queue.next(in: list)
        queue.start([ids[3], ids[4], ids[2]])
        suite.expect(recorder.ends == [.replaced] && queue.isActive, "a new queue replaces the old one")
        let step = queue.next(in: list)
        suite.expect(step?.entry.id == ids[3] && step?.position == 1 && step?.total == 3,
                     "the new queue starts from its own first clip")
    }

    private static func hotkey(_ suite: TestSuite) {
        let list = clips(3)
        let ids = list.map(\.id)
        let idle = Recorder()
        suite.expect(idle.hotkey.isEmpty, "nothing is registered while no queue exists")

        let recorder = Recorder()
        recorder.queue.start(ids)
        suite.expect(recorder.hotkey == [true], "the shortcut is registered when a queue starts")
        recorder.queue.end(.escape)
        suite.expect(recorder.hotkey == [true, false], "the shortcut is released when the queue ends")

        let finishing = Recorder()
        finishing.queue.start(ids)
        for _ in 0..<3 { _ = finishing.queue.next(in: list) }
        suite.expect(finishing.hotkey == [true, false], "finishing the last clip releases the shortcut")

        let replaced = Recorder()
        replaced.queue.start(ids)
        replaced.queue.start(ids)
        suite.expect(replaced.hotkey == [true, false, true],
                     "a replaced queue releases the shortcut before the new one takes it")

        let gone = Recorder()
        gone.queue.start(ids)
        gone.queue.reconcile(with: [])
        suite.expect(gone.hotkey == [true, false], "an emptied history releases the shortcut")

        for reason in [ClipboardPasteQueueEnd.frontAppIsVorssaint, .screenLocked, .historyOff, .shortcutUnavailable] {
            let other = Recorder()
            other.queue.start(ids)
            other.queue.end(reason)
            suite.expect(other.hotkey == [true, false], "\(reason) releases the shortcut")
        }
    }

    private static func defaults(_ suite: TestSuite) {
        let registered = Defaults.registeredDefaults[DefaultsKey.clipboardPasteNextShortcut] as? String
        let expected = GlobalShortcut(keyCode: Int64(kVK_ANSI_G), modifiers: [.control, .option, .command])
        suite.expect(registered.flatMap(GlobalShortcut.init(storageValue:)) == expected,
                     "Paste Next is registered with the default control-option-command G")
        suite.expect(GlobalShortcutRole.clipboardPasteNext.defaultShortcut == expected
                     && GlobalShortcutRole.clipboardPasteNext.storageKey == DefaultsKey.clipboardPasteNextShortcut,
                     "the Paste Next role reads its own key and default")
        suite.expect(SettingsBackupSupport.exportKeys().contains(DefaultsKey.clipboardPasteNextShortcut),
                     "the Paste Next shortcut travels with the settings backup")

        let conflict = GlobalShortcutRole.conflict(for: expected, excluding: .clipboard,
                                                   isOn: { _ in true }, isAvailable: { _ in true },
                                                   storedValue: { _ in nil })
        suite.expect(conflict == .clipboardPasteNext,
                     "another shortcut recorded as control-option-command G is refused with the usual warning")
        let scratchpad = GlobalShortcutRole.conflict(for: GlobalShortcut.scratchpadDefault,
                                                     excluding: .scratchpad,
                                                     isOn: { _ in true }, isAvailable: { _ in true },
                                                     storedValue: { _ in nil })
        suite.expect(scratchpad != .clipboardPasteNext, "the scratchpad's control-option-command N stays free of it")

        let directory = (try? String(contentsOfFile: "Sources/Vorssaint/UI/Settings/SettingsDirectory.swift",
                                     encoding: .utf8)) ?? ""
        suite.expect(directory.contains(".settingsPasteNext,"), "Settings search finds the Paste Next row")
    }

    private static func strings(_ suite: TestSuite) {
        let english = FeatureStrings.clipboardPasteQueue(.enUS)
        for language in AppLanguage.allCases {
            let text = FeatureStrings.clipboardPasteQueue(language)
            let all = [text.pasteAsQueue, text.counterFormat, text.queueTitle, text.queueEnded,
                       text.settingsPasteNext, text.settingsPasteNextCaption]
            suite.expect(all.allSatisfy { !$0.isEmpty } && Set(all).count == all.count,
                         "every paste queue label is filled and its own in \(language)")
            suite.expect(text.counter(position: 2, total: 5).contains("2")
                         && text.counter(position: 2, total: 5).contains("5"),
                         "the counter shows both numbers in \(language)")
            suite.expect(language == .enUS || (text.pasteAsQueue != english.pasteAsQueue
                                               && text.queueEnded != english.queueEnded
                                               && text.settingsPasteNext != english.settingsPasteNext),
                         "the paste queue is translated in \(language)")
        }
        suite.expect(english.counter(position: 2, total: 5) == "2 of 5", "the English counter reads 2 of 5")
        let french = FeatureStrings.clipboardPasteQueue(.fr)
        suite.expect(!french.all.contains { $0.contains(" :") || $0.contains(" ?") || $0.contains(" !")
                                            || $0.contains(" ;") },
                     "French keeps its no-break spaces before punctuation")
    }
}

private extension ClipboardPasteQueueStrings {
    var all: [String] {
        [pasteAsQueue, counterFormat, queueTitle, queueEnded, settingsPasteNext, settingsPasteNextCaption]
    }
}
