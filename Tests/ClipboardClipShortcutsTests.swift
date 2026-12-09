// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Carbon.HIToolbox
import Foundation

/// Per-clip global shortcuts: what a clip may take, what gets registered and
/// released as the history changes, how a clip carries its shortcut on disk,
/// and the sidebar's Shortcuts listing.
enum ClipboardClipShortcutsTests {
    private typealias Shortcuts = ClipboardClipShortcuts

    static func run(_ suite: TestSuite) {
        validation(suite)
        bindings(suite)
        registration(suite)
        driverRetries(suite)
        storage(suite)
        library(suite)
        strings(suite)
    }

    private static let first = GlobalShortcut(keyCode: Int64(kVK_ANSI_1), modifiers: [.control, .option, .command])
    private static let second = GlobalShortcut(keyCode: Int64(kVK_ANSI_2), modifiers: [.control, .option, .command])

    private static func clip(_ text: String, pinned: Bool = true,
                             shortcut: GlobalShortcut? = nil) -> ClipboardHistoryEntry {
        var entry = ClipboardHistoryEntry(text: text, pinnedAt: pinned ? Date() : nil)
        entry.clipShortcut = shortcut
        return entry
    }

    private final class RecordingRegistrar: ClipboardClipShortcutRegistrar {
        var log: [Shortcuts.Action] = []
        var refusing: Set<GlobalShortcut> = []

        func register(_ binding: Shortcuts.Binding) -> Bool {
            if refusing.contains(binding.shortcut) { return false }
            log.append(.register(binding))
            return true
        }

        func unregister(_ binding: Shortcuts.Binding) {
            log.append(.unregister(binding))
        }
    }

    /// The real shortcut catalog with every feature counted, nothing from the
    /// user's own preferences or the live system table.
    private static let realCatalog = Shortcuts.Catalog(
        vorssaintConflict: {
            GlobalShortcutRole.conflict(for: $0, excluding: nil, isOn: { _ in true }, isAvailable: { _ in true },
                                        includeInactive: true, radialMenuShortcuts: { [] },
                                        storedValue: { _ in nil })
        },
        vorssaintTitleConflict: { _ in nil },
        conflictsWithSystem: { _ in false })

    private static let openCatalog = Shortcuts.Catalog(vorssaintConflict: { _ in nil },
                                                        vorssaintTitleConflict: { _ in nil },
                                                        conflictsWithSystem: { _ in false })

    /// A catalog where a window layout shortcut, which is no role, holds `held`.
    private static func windowLayoutCatalog(holding held: GlobalShortcut) -> Shortcuts.Catalog {
        Shortcuts.Catalog(vorssaintConflict: { _ in nil },
                          vorssaintTitleConflict: { $0 == held ? "Left half" : nil },
                          conflictsWithSystem: { _ in false })
    }

    private static func validation(_ suite: TestSuite) {
        let pinned = clip("a")
        let loose = clip("b", pinned: false)
        let holder = clip("c", shortcut: second)
        let entries = [pinned, loose, holder]

        suite.expect(Shortcuts.rejection(of: first, for: pinned.id, in: entries, catalog: openCatalog) == nil,
                     "a pinned clip takes a free combination")
        suite.expect(Shortcuts.rejection(of: first, for: loose.id, in: entries, catalog: openCatalog) == .notPinned,
                     "a clip that is not pinned cannot hold a shortcut")
        suite.expect(Shortcuts.rejection(of: first, for: UUID(), in: entries, catalog: openCatalog) == .notPinned,
                     "a clip that is gone cannot hold a shortcut")
        suite.expect(Shortcuts.rejection(of: second, for: pinned.id, in: entries, catalog: openCatalog)
                        == .otherClip(holder.id),
                     "another clip's combination is refused and names that clip")
        suite.expect(Shortcuts.rejection(of: second, for: holder.id, in: entries, catalog: openCatalog) == nil,
                     "a clip keeps its own combination when it is chosen again")

        let bare = GlobalShortcut(keyCode: Int64(kVK_ANSI_A), modifiers: [])
        suite.expect(Shortcuts.rejection(of: bare, for: pinned.id, in: entries, catalog: openCatalog) == .invalid,
                     "a bare letter is not a shortcut")

        suite.expect(Shortcuts.rejection(of: .clipboardDefault, for: pinned.id, in: entries, catalog: realCatalog)
                        == .vorssaint(.clipboard),
                     "the history's own shortcut is refused against the shortcut catalog")
        suite.expect(Shortcuts.rejection(of: .screenshotDefault, for: pinned.id, in: entries, catalog: realCatalog)
                        == .vorssaint(.screenshot),
                     "a screenshot shortcut is refused against the shortcut catalog")
        suite.expect(Shortcuts.rejection(of: first, for: pinned.id, in: entries, catalog: realCatalog) == nil,
                     "a combination no Vorssaint shortcut uses is accepted")

        suite.expect(Shortcuts.rejection(of: first, for: pinned.id, in: entries,
                                         catalog: windowLayoutCatalog(holding: first)) == .vorssaintTitle("Left half"),
                     "a window layout shortcut, which is no role, is refused and named")
        suite.expect(Shortcuts.rejection(of: second, for: pinned.id, in: [pinned],
                                         catalog: windowLayoutCatalog(holding: first)) == nil,
                     "a combination the window layout does not hold is accepted")

        let system = Shortcuts.Catalog(vorssaintConflict: { _ in nil }, vorssaintTitleConflict: { _ in nil },
                                       conflictsWithSystem: { $0 == first })
        suite.expect(Shortcuts.rejection(of: first, for: pinned.id, in: entries, catalog: system) == .system,
                     "a combination macOS answers is refused")
    }

    private static func bindings(_ suite: TestSuite) {
        let a = clip("a", shortcut: first)
        let b = clip("b", shortcut: first)
        let none = clip("c")
        let desired = Shortcuts.desiredBindings(from: [a, none, b])
        suite.expect(desired == [Shortcuts.Binding(clipID: a.id, shortcut: first)],
                     "two clips with the same stored combination: the first keeps it, clips without one bind nothing")

        let kept = Shortcuts.Binding(clipID: a.id, shortcut: first)
        let moved = Shortcuts.Binding(clipID: a.id, shortcut: second)
        suite.expect(Shortcuts.actions(desired: [kept], registered: [kept]).isEmpty,
                     "nothing changes, nothing is registered again")
        suite.expect(Shortcuts.actions(desired: [moved], registered: [kept]) == [.unregister(kept), .register(moved)],
                     "a changed combination is released before the new one is taken")
    }

    private static func registration(_ suite: TestSuite) {
        let a = clip("a", shortcut: first)
        let b = clip("b", shortcut: second)
        let plain = clip("c")
        let bindingA = Shortcuts.Binding(clipID: a.id, shortcut: first)
        let bindingB = Shortcuts.Binding(clipID: b.id, shortcut: second)

        var reconciler = ClipboardClipShortcutReconciler()
        let registrar = RecordingRegistrar()
        reconciler.reconcile(entries: [a, plain, b], isActive: true, catalog: openCatalog, registrar: registrar)
        suite.expect(registrar.log == [.register(bindingA), .register(bindingB)],
                     "loading the history registers the shortcut of every pinned clip that has one")

        registrar.log.removeAll()
        reconciler.reconcile(entries: [a, plain, b], isActive: true, catalog: openCatalog, registrar: registrar)
        suite.expect(registrar.log.isEmpty, "an unrelated history change registers nothing")

        var unpinned = b
        unpinned.pinnedAt = nil
        reconciler.reconcile(entries: [a, plain, unpinned], isActive: true, catalog: openCatalog, registrar: registrar)
        suite.expect(registrar.log == [.unregister(bindingB)],
                     "unpinning a clip releases exactly its binding")

        registrar.log.removeAll()
        reconciler.reconcile(entries: [plain, unpinned], isActive: true, catalog: openCatalog, registrar: registrar)
        suite.expect(registrar.log == [.unregister(bindingA)], "deleting a clip releases exactly its binding")

        registrar.log.removeAll()
        reconciler.reconcile(entries: [], isActive: true, catalog: openCatalog, registrar: registrar)
        suite.expect(registrar.log.isEmpty && reconciler.registered.isEmpty,
                     "clearing the history leaves nothing registered")

        var switched = ClipboardClipShortcutReconciler()
        let other = RecordingRegistrar()
        switched.reconcile(entries: [a, b], isActive: true, catalog: openCatalog, registrar: other)
        other.log.removeAll()
        switched.reconcile(entries: [a, b], isActive: false, catalog: openCatalog, registrar: other)
        suite.expect(Set(other.log) == [.unregister(bindingA), .unregister(bindingB)],
                     "a switched-off history releases every clip key")
        other.log.removeAll()
        switched.reconcile(entries: [a, b], isActive: true, catalog: openCatalog, registrar: other)
        suite.expect(Set(other.log) == [.register(bindingA), .register(bindingB)],
                     "and takes them back when it is on again")

        var stubborn = ClipboardClipShortcutReconciler()
        let refusing = RecordingRegistrar()
        refusing.refusing = [first]
        stubborn.reconcile(entries: [a, b], isActive: true, catalog: openCatalog, registrar: refusing)
        suite.expect(stubborn.refused == [bindingA] && stubborn.registered == [bindingB],
                     "a combination the system refuses is reported and the others still register")
        refusing.refusing = []
        stubborn.reconcile(entries: [a, b], isActive: true, catalog: openCatalog, registrar: refusing)
        suite.expect(stubborn.refused.isEmpty && stubborn.registered.contains(bindingA),
                     "a refused combination is tried again on the next change")

        var yielding = ClipboardClipShortcutReconciler()
        let plainRegistrar = RecordingRegistrar()
        yielding.reconcile(entries: [a, b], isActive: true, catalog: openCatalog, registrar: plainRegistrar)
        plainRegistrar.log.removeAll()
        yielding.reconcile(entries: [a, b], isActive: true, catalog: windowLayoutCatalog(holding: first),
                           registrar: plainRegistrar)
        suite.expect(plainRegistrar.log == [.unregister(bindingA)],
                     "a clip whose combination a Settings shortcut takes later is released")
        suite.expect(yielding.conflicted == [a.id: .vorssaintTitle("Left half")]
                        && yielding.registered == [bindingB],
                     "that clip is reported as conflicted and the other clip keeps its key")
        suite.expect(yielding.refused.isEmpty, "a conflicted clip is not counted as refused by the system")

        plainRegistrar.log.removeAll()
        yielding.reconcile(entries: [a, b], isActive: true, catalog: windowLayoutCatalog(holding: first),
                           registrar: plainRegistrar)
        suite.expect(plainRegistrar.log.isEmpty, "a clip that stays conflicted is not touched again")

        yielding.reconcile(entries: [a, b], isActive: true, catalog: openCatalog, registrar: plainRegistrar)
        suite.expect(plainRegistrar.log == [.register(bindingA)] && yielding.conflicted.isEmpty,
                     "the clip takes its key back once the clash is gone, so nothing was deleted")

        handoff(suite, clipEntry: a, binding: bindingA)

        var silent = ClipboardClipShortcutReconciler()
        silent.reconcile(entries: [a], isActive: false, catalog: windowLayoutCatalog(holding: first),
                         registrar: plainRegistrar)
        suite.expect(silent.conflicted[a.id] != nil && silent.registered.isEmpty,
                     "a clash is reported even while the keys are released")
    }

    /// The recorder sequence: the clip holds X, preferences change so a feature
    /// owns X, then the feature registers X. The clip must let go first, which
    /// needs the reconcile to run synchronously on the preference write.
    private static func handoff(_ suite: TestSuite, clipEntry: ClipboardHistoryEntry,
                                binding: Shortcuts.Binding) {
        let world = HandoffWorld(clip: clipEntry)

        world.preferenceWrite { world.catalog = windowLayoutCatalog(holding: first) }
        world.featureRegister(first)
        suite.expect(world.events == ["clip unregister", "feature register"],
                     "a clip releases a combination before the feature that now owns it registers it")

        world.events.removeAll()
        world.preferenceWrite {
            world.featureRelease(first)
            world.catalog = openCatalog
        }
        suite.expect(world.events == ["feature release", "clip register"] && world.reconciler.registered == [binding],
                     "a combination the feature gave back before the write is registered for the clip")
    }

    /// One registrar shared by a fake clip service and a fake feature: a
    /// register is refused while the other side holds the combination, as the
    /// system does. `schedule` queues instead of running, so a test decides when
    /// the next main turn happens.
    private final class HandoffWorld: ClipboardClipShortcutRegistrar {
        var events: [String] = []
        var catalog = ClipboardClipShortcutsTests.openCatalog
        var reconciler = ClipboardClipShortcutReconciler()
        var queue: [() -> Void] = []
        var reconcileCount = 0
        /// What the recorder row would show, kept the way the service keeps it.
        var warnings: [UUID: Shortcuts.Rejection] = [:]
        private var featureHolds: Set<GlobalShortcut> = []
        private var clipHolds: Set<GlobalShortcut> = []
        private var systemRefuses: Set<GlobalShortcut> = []
        private let entry: ClipboardHistoryEntry
        private var driver: ClipboardClipShortcutReconcileDriver?

        init(clip: ClipboardHistoryEntry) {
            entry = clip
            driver = ClipboardClipShortcutReconcileDriver(
                isMainThread: { true },
                schedule: { [weak self] work in self?.queue.append(work) },
                reconcile: { [unowned self] isFollowUp in
                    reconcileCount += 1
                    reconciler.reconcile(entries: [entry], isActive: true, catalog: catalog, registrar: self)
                    warnings = reconciler.warnings(confirmingRefusals: isFollowUp, shown: warnings)
                    return !reconciler.refused.isEmpty
                })
            driver?.request()
            driver?.request()
            runQueue()
            events.removeAll()
            reconcileCount = 0
        }

        func register(_ binding: Shortcuts.Binding) -> Bool {
            if featureHolds.contains(binding.shortcut) || systemRefuses.contains(binding.shortcut) { return false }
            events.append("clip register")
            clipHolds.insert(binding.shortcut)
            return true
        }

        func unregister(_ binding: Shortcuts.Binding) {
            events.append("clip unregister")
            clipHolds.remove(binding.shortcut)
        }

        /// UserDefaults notifies synchronously inside the write; the caller's
        /// own change handling (the feature releasing or registering) follows.
        func preferenceWrite(_ change: () -> Void) {
            change()
            driver?.request()
        }

        func refuseForGood(_ shortcut: GlobalShortcut) { systemRefuses.insert(shortcut) }
        func systemReleases(_ shortcut: GlobalShortcut) { systemRefuses.remove(shortcut) }


        func featureRegister(_ shortcut: GlobalShortcut) {
            guard !clipHolds.contains(shortcut) else { return }
            featureHolds.insert(shortcut)
            events.append("feature register")
        }

        func featureRelease(_ shortcut: GlobalShortcut) {
            featureHolds.remove(shortcut)
            events.append("feature release")
        }

        func runQueue() {
            while !queue.isEmpty { queue.removeFirst()() }
        }

        func nextTurn() {
            let pending = queue
            queue.removeAll()
            pending.forEach { $0() }
        }
    }

    private static func driverRetries(_ suite: TestSuite) {
        let held = clip("held", shortcut: first)

        let giveBack = HandoffWorld(clip: held)
        giveBack.preferenceWrite { giveBack.catalog = windowLayoutCatalog(holding: first) }
        giveBack.featureRegister(first)
        giveBack.events.removeAll()
        // The feature is re-recorded elsewhere: the write fires the reconcile
        // while the feature still holds the key, then its onChange releases it.
        giveBack.catalog = openCatalog
        giveBack.preferenceWrite {}
        giveBack.featureRelease(first)
        suite.expect(giveBack.reconciler.refused.count == 1 && giveBack.queue.count == 1,
                     "a clip refused while the feature still holds the key schedules one follow-up")
        suite.expect(giveBack.warnings.isEmpty, "a refusal awaiting its follow-up shows no warning yet")
        giveBack.nextTurn()
        suite.expect(giveBack.events == ["feature release", "clip register"]
                        && giveBack.reconciler.registered.count == 1 && giveBack.reconciler.refused.isEmpty,
                     "the follow-up registers the clip once the feature has released the key")
        suite.expect(giveBack.warnings.isEmpty, "a key handed back between features never warned")

        let stuck = HandoffWorld(clip: held)
        stuck.preferenceWrite { stuck.catalog = windowLayoutCatalog(holding: first) }
        stuck.refuseForGood(first)
        stuck.catalog = openCatalog
        stuck.preferenceWrite {}
        let before = stuck.reconcileCount
        // One turn only: a follow-up that scheduled another would show up
        // queued here instead of hanging the run.
        stuck.nextTurn()
        suite.expect(stuck.queue.isEmpty && stuck.reconcileCount - before == 1,
                     "a key the system refuses for good is retried once and then left alone")
        stuck.preferenceWrite {}
        suite.expect(stuck.queue.count == 1, "a later change starts a new single retry, not a loop")
        warnings(suite)
    }

    /// A saved combination another app holds, as at launch: the recorder
    /// must say so, and stop once the clip gets its key.
    private static func warnings(_ suite: TestSuite) {
        let held = clip("held", shortcut: first)
        let world = HandoffWorld(clip: held)
        world.preferenceWrite { world.catalog = windowLayoutCatalog(holding: first) }
        world.refuseForGood(first)
        world.catalog = openCatalog
        world.preferenceWrite {}
        world.nextTurn()
        suite.expect(world.warnings == [held.id: .refused] && world.reconciler.registered.isEmpty,
                     "a saved combination another app holds is reported to the recorder after the retry")
        world.preferenceWrite {}
        suite.expect(world.warnings == [held.id: .refused],
                     "the warning stays through later reconciles while the key is still refused")
        world.systemReleases(first)
        world.preferenceWrite {}
        suite.expect(world.warnings.isEmpty && world.reconciler.registered.count == 1,
                     "the warning clears once the clip's key registers")
        world.preferenceWrite { world.catalog = windowLayoutCatalog(holding: first) }
        suite.expect(world.warnings == [held.id: .vorssaintTitle("Left half")],
                     "a Vorssaint clash still reports its own reason")
    }

    private static func storage(_ suite: TestSuite) {
        func decoded(_ json: String) -> ClipboardHistoryEntry? {
            try? JSONDecoder().decode(ClipboardHistoryEntry.self, from: Data(json.utf8))
        }
        let stored = first.storageValue

        let old = decoded(#"{"text":"x","pinnedAt":0}"#)
        suite.expect(old != nil && old?.clipShortcut == nil, "a history written before shortcuts existed decodes")
        suite.expect(decoded(#"{"text":"x","pinnedAt":0,"shortcut":"\#(stored)"}"#)?.clipShortcut == first,
                     "a pinned clip's stored shortcut reads back")
        for bad in [#""nonsense""#, "42", #""command:99999""#, #""shift:0""#, "{}", "null"] {
            let entry = decoded(#"{"text":"x","pinnedAt":0,"shortcut":\#(bad)}"#)
            suite.expect(entry != nil && entry?.clipShortcut == nil && entry?.isPinned == true,
                         "a malformed shortcut \(bad) reads as none and the clip still loads")
        }
        suite.expect(decoded(#"{"text":"x","shortcut":"\#(stored)"}"#)?.clipShortcut == nil,
                     "a shortcut on an unpinned clip is ignored")

        let encoder = JSONEncoder()
        func encoded(_ entry: ClipboardHistoryEntry) -> String {
            (try? encoder.encode(entry)).map { String(decoding: $0, as: UTF8.self) } ?? ""
        }
        suite.expect(!encoded(clip("x")).contains("\"shortcut\""), "no shortcut, no key written")
        let withShortcut = clip("x", shortcut: first)
        suite.expect(encoded(withShortcut).contains("\"shortcut\""), "a shortcut is written")
        let roundTrip = (try? encoder.encode(withShortcut)).flatMap {
            try? JSONDecoder().decode(ClipboardHistoryEntry.self, from: $0)
        }
        suite.expect(roundTrip?.clipShortcut == first, "a shortcut survives a save and a load")

        var unpinned = ClipboardHistoryEditing.unpinned(withShortcut)
        suite.expect(unpinned.clipShortcut == nil && !encoded(unpinned).contains("\"shortcut\""),
                     "unpinning drops the shortcut from the clip and from the file")
        unpinned.clipShortcut = first
        suite.expect(unpinned.clipShortcut == nil, "an unpinned clip takes no shortcut")
        var repinned = unpinned
        repinned.pinnedAt = Date()
        suite.expect(repinned.clipShortcut == nil, "pinning again does not bring the old shortcut back")
    }

    private static func library(_ suite: TestSuite) {
        let a = clip("a", shortcut: first)
        let b = clip("b", shortcut: second)
        let plain = clip("c")
        let loose = clip("d", pinned: false)
        let history = [a, plain, loose, b]

        let listed = ClipboardLibraryQuery.result(searched: history, isSearching: false, filter: .shortcuts)
        suite.expect(Set(listed.entries.map(\.id)) == [a.id, b.id] && listed.entries.count == 2,
                     "the Shortcuts filter lists exactly the clips that have one")
        suite.expect(ClipboardLibraryCounts(history).shortcuts == 2, "the sidebar counts the clips with a shortcut")
        suite.expect(ClipboardLibraryCounts([plain, loose]).shortcuts == 0,
                     "no clip with a shortcut means a count of zero, which hides the row")
        var unpinned = a
        unpinned.pinnedAt = nil
        suite.expect(ClipboardLibraryCounts([unpinned]).shortcuts == 0, "an unpinned clip does not count")

        let name = "vorss.tests.clip-shortcuts.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name) ?? .standard
        defer { defaults.removePersistentDomain(forName: name) }
        let quick = ClipboardQuickLibrary(defaults: defaults)
        quick.filter = .shortcuts
        quick.dropVanishedFilter(tags: [], counts: ClipboardLibraryCounts(history))
        suite.expect(quick.filter == .shortcuts, "the Shortcuts filter stays while a clip has one")
        quick.dropVanishedFilter(tags: [], counts: ClipboardLibraryCounts([plain]))
        suite.expect(quick.filter == .all, "the Shortcuts filter falls back to All when the last shortcut goes")
    }

    private static func strings(_ suite: TestSuite) {
        let english = FeatureStrings.clipboardClipShortcuts(.enUS)
        for language in AppLanguage.allCases {
            let text = FeatureStrings.clipboardClipShortcuts(language)
            let all = [text.rowLabel, text.rowHelp, text.sidebarRow]
            suite.expect(all.allSatisfy { !$0.isEmpty } && Set(all).count == all.count,
                         "every clip shortcut label is filled and its own in \(language)")
            suite.expect(language == .enUS || (text.rowLabel != english.rowLabel
                            && text.sidebarRow != english.sidebarRow),
                         "clip shortcut labels are translated in \(language)")
            suite.expect(!all.contains { $0.contains("\u{2014}") }, "no em dash in \(language)")
        }
    }
}
