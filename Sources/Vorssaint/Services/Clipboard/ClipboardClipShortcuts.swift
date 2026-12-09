// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Per-clip global shortcuts, without any system call: which combinations a
/// clip may take, and what has to be registered or released to make the
/// system match the history. The Carbon side lives in
/// ClipboardClipShortcutService behind `ClipboardClipShortcutRegistrar`.
enum ClipboardClipShortcuts {
    struct Binding: Hashable {
        let clipID: UUID
        let shortcut: GlobalShortcut
    }

    enum Rejection: Equatable {
        /// Only a pinned clip holds a shortcut; the preview never offers one
        /// to any other.
        case notPinned
        /// Not a combination a shortcut can be (no modifier, no printable key).
        case invalid
        /// Taken by a Vorssaint shortcut; its role names it in the warning.
        case vorssaint(GlobalShortcutRole)
        /// Taken by a Vorssaint shortcut that is not a role (window layout,
        /// Command Bar rows), already named for the warning.
        case vorssaintTitle(String)
        /// Taken by another clip's shortcut.
        case otherClip(UUID)
        /// macOS answers this combination itself.
        case system
        /// The system would not register it: another app holds it.
        case refused
        /// The history could not keep the edit (its file is full).
        case notSaved
    }

    /// What a combination is checked against besides the clips. Injected so
    /// the rules run without the WindowServer or UserDefaults. The live one is
    /// in ClipboardClipShortcutCatalog.swift.
    struct Catalog {
        var vorssaintConflict: (GlobalShortcut) -> GlobalShortcutRole?
        /// Vorssaint shortcuts outside the roles, by the title the warning shows.
        var vorssaintTitleConflict: (GlobalShortcut) -> String?
        var conflictsWithSystem: (GlobalShortcut) -> Bool

        /// The Vorssaint clash alone, which is also what a saved binding is
        /// checked against again when a Settings field takes its combination.
        func vorssaintRejection(of shortcut: GlobalShortcut) -> Rejection? {
            if let role = vorssaintConflict(shortcut) { return .vorssaint(role) }
            if let title = vorssaintTitleConflict(shortcut) { return .vorssaintTitle(title) }
            return nil
        }
    }

    enum Action: Hashable {
        case register(Binding)
        case unregister(Binding)
    }

    /// nil when `clipID` may take `shortcut`.
    static func rejection(of shortcut: GlobalShortcut, for clipID: UUID,
                          in entries: [ClipboardHistoryEntry],
                          catalog: Catalog) -> Rejection? {
        guard let clip = entries.first(where: { $0.id == clipID }), clip.isPinned else { return .notPinned }
        guard shortcut.isValid else { return .invalid }
        if let other = entries.first(where: { $0.id != clipID && $0.clipShortcut == shortcut }) {
            return .otherClip(other.id)
        }
        if let clash = catalog.vorssaintRejection(of: shortcut) { return clash }
        if catalog.conflictsWithSystem(shortcut) { return .system }
        return nil
    }

    /// The bindings the history asks for, in list order. Two clips holding the
    /// same combination (an edited file) cannot both register it: the first
    /// keeps it.
    static func desiredBindings(from entries: [ClipboardHistoryEntry]) -> [Binding] {
        var seen: Set<GlobalShortcut> = []
        return entries.compactMap { entry in
            guard let shortcut = entry.clipShortcut, seen.insert(shortcut).inserted else { return nil }
            return Binding(clipID: entry.id, shortcut: shortcut)
        }
    }

    /// Releases first, so a combination that moves from one clip to another
    /// is free by the time it is registered again.
    static func actions(desired: [Binding], registered: [Binding]) -> [Action] {
        let wanted = Set(desired)
        let held = Set(registered)
        return registered.filter { !wanted.contains($0) }.map(Action.unregister)
            + desired.filter { !held.contains($0) }.map(Action.register)
    }
}

/// The system side of the bindings. `register` answers false when the system
/// refuses the combination.
protocol ClipboardClipShortcutRegistrar: AnyObject {
    func register(_ binding: ClipboardClipShortcuts.Binding) -> Bool
    func unregister(_ binding: ClipboardClipShortcuts.Binding)
}

/// Keeps the registrar equal to what the history asks for. Main thread only,
/// like the history it follows.
struct ClipboardClipShortcutReconciler {
    private(set) var registered: [ClipboardClipShortcuts.Binding] = []
    /// Bindings the system refused; tried again at the next reconcile.
    private(set) var refused: [ClipboardClipShortcuts.Binding] = []
    /// Clips whose saved combination a Vorssaint shortcut has taken since. They
    /// are not registered, and keep the combination on disk so the user sees
    /// the warning and picks another; the Settings feature always wins.
    private(set) var conflicted: [UUID: ClipboardClipShortcuts.Rejection] = [:]

    /// What the recorder row warns about: Vorssaint clashes, and saved
    /// combinations the system refused (another app holds them), which stay
    /// saved and are tried again. A refusal is first shown once
    /// `confirmingRefusals` says it lasted past the driver's follow-up, so a
    /// key handed between a feature and a clip never flashes a warning; one
    /// already in `shown` stays while the refusal does.
    func warnings(confirmingRefusals: Bool,
                  shown: [UUID: ClipboardClipShortcuts.Rejection]) -> [UUID: ClipboardClipShortcuts.Rejection] {
        var result = conflicted
        for binding in refused where result[binding.clipID] == nil
            && (confirmingRefusals || shown[binding.clipID] == .refused) {
            result[binding.clipID] = .refused
        }
        return result
    }

    /// - Parameter isActive: false releases everything, for a switched-off
    ///   history, while the clips keep their shortcuts on disk.
    mutating func reconcile(entries: [ClipboardHistoryEntry], isActive: Bool,
                            catalog: ClipboardClipShortcuts.Catalog,
                            registrar: ClipboardClipShortcutRegistrar) {
        let saved = ClipboardClipShortcuts.desiredBindings(from: entries)
        conflicted = [:]
        for binding in saved {
            if let clash = catalog.vorssaintRejection(of: binding.shortcut) { conflicted[binding.clipID] = clash }
        }
        let desired = isActive ? saved.filter { conflicted[$0.clipID] == nil } : []
        refused = []
        for action in ClipboardClipShortcuts.actions(desired: desired, registered: registered) {
            switch action {
            case .unregister(let binding):
                registrar.unregister(binding)
                registered.removeAll { $0 == binding }
            case .register(let binding):
                if registrar.register(binding) {
                    registered.append(binding)
                } else {
                    refused.append(binding)
                }
            }
        }
    }
}
