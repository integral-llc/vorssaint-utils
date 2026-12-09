// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Carbon.HIToolbox
import Combine

/// Registers the global hotkeys of pinned clips with Carbon and pastes the
/// clip when one fires. The rules live in ClipboardClipShortcuts; this is the
/// system-facing glue. Everything here runs on the main thread.
final class ClipboardClipShortcutService: ObservableObject, ClipboardClipShortcutRegistrar {
    static let shared = ClipboardClipShortcutService()

    private static let signature: OSType = 0x5655_4353 // 'VUCS'

    /// Clips whose saved combination a Vorssaint shortcut has taken since, or
    /// that another app holds, for the recorder row to warn about.
    @Published private(set) var conflicts: [UUID: ClipboardClipShortcuts.Rejection] = [:]

    private var reconciler = ClipboardClipShortcutReconciler()
    private var entries: [ClipboardHistoryEntry] = []
    private var observation: AnyCancellable?
    private var preferencesObservation: AnyCancellable?
    private var handler: EventHandlerRef?
    private var refs: [ClipboardClipShortcuts.Binding: EventHotKeyRef] = [:]
    private var clipsByHotKeyID: [UInt32: UUID] = [:]
    private var nextHotKeyID: UInt32 = 1
    /// The history is on; a switched-off history keeps its clips but no keys.
    private var isFeatureOn = false
    /// A shortcut field is listening, so the keys are given back to it.
    private var isSuspended = false

    private init() {}

    /// Follows the history's entries. The publisher hands over the new list
    /// before the property changes, so the list it carries is the one used.
    func bind(to entries: Published<[ClipboardHistoryEntry]>.Publisher) {
        observation = entries.sink { [weak self] latest in
            self?.entries = latest
            self?.reconcile()
        }
        // A Settings field that takes a clip's combination changes preferences;
        // the clip yields so the feature keeps its key. UserDefaults posts this
        // synchronously inside the write, before the caller's own onChange runs
        // and the feature registers; hopping to the next main-queue turn would
        // let the feature's RegisterEventHotKey hit the clip's still-held key.
        // The other direction needs the opposite: when a feature gives a key
        // back, it still holds it during this synchronous reconcile, so the
        // clip is refused. The driver then runs one follow-up on the next main
        // turn, after the caller's onChange has released the feature's key.
        preferencesObservation = NotificationCenter.default
            .publisher(for: UserDefaults.didChangeNotification)
            .sink { [weak self] _ in self?.reconcile() }
    }

    func setFeatureOn(_ on: Bool) {
        guard on != isFeatureOn else { return }
        isFeatureOn = on
        reconcile()
    }

    /// Mirrors `ClipboardHistoryService.suspendShortcut`, for the recorder.
    func suspend() {
        guard !isSuspended else { return }
        isSuspended = true
        reconcile()
    }

    func resume() {
        guard isSuspended else { return }
        isSuspended = false
        reconcile()
    }

    private lazy var driver = ClipboardClipShortcutReconcileDriver(
        isMainThread: { Thread.isMainThread },
        schedule: { work in DispatchQueue.main.async(execute: work) },
        reconcile: { [weak self] isFollowUp in self?.reconcileNow(confirmingRefusals: isFollowUp) ?? false })

    private func reconcile() {
        driver.request()
    }

    /// Returns whether any binding is still refused by the system.
    private func reconcileNow(confirmingRefusals: Bool) -> Bool {
        reconciler.reconcile(entries: entries, isActive: isFeatureOn && !isSuspended,
                             catalog: .live, registrar: self)
        let warnings = reconciler.warnings(confirmingRefusals: confirmingRefusals, shown: conflicts)
        if conflicts != warnings { conflicts = warnings }
        return !reconciler.refused.isEmpty
    }

    /// Gives `clipID` the shortcut (nil removes it). Returns why it was not
    /// taken, or nil once it is saved and registered.
    @discardableResult
    func assign(_ shortcut: GlobalShortcut?, to clipID: UUID,
                in history: ClipboardHistoryService = .shared) -> ClipboardClipShortcuts.Rejection? {
        if let shortcut {
            guard history.entries.first(where: { $0.id == clipID })?.clipShortcut != shortcut else { return nil }
            if let rejection = ClipboardClipShortcuts.rejection(of: shortcut, for: clipID, in: history.entries,
                                                                  catalog: .live) {
                return rejection
            }
            guard systemAccepts(shortcut) else { return .refused }
        }
        return history.setClipShortcut(shortcut, for: clipID) ? nil : .notSaved
    }

    // MARK: - Registrar

    func register(_ binding: ClipboardClipShortcuts.Binding) -> Bool {
        installHandlerIfNeeded()
        let hotKeyID = nextHotKeyID
        guard let ref = registerHotKey(binding.shortcut, id: hotKeyID) else { return false }
        nextHotKeyID &+= 1
        refs[binding] = ref
        clipsByHotKeyID[hotKeyID] = binding.clipID
        return true
    }

    func unregister(_ binding: ClipboardClipShortcuts.Binding) {
        guard let ref = refs.removeValue(forKey: binding) else { return }
        UnregisterEventHotKey(ref)
        clipsByHotKeyID = clipsByHotKeyID.filter { $0.value != binding.clipID }
    }

    /// Whether the system would hand the combination out, tried for real and
    /// let go at once: the only way to learn that another app already owns it.
    private func systemAccepts(_ shortcut: GlobalShortcut) -> Bool {
        installHandlerIfNeeded()
        guard let ref = registerHotKey(shortcut, id: 0) else { return false }
        UnregisterEventHotKey(ref)
        return true
    }

    private func registerHotKey(_ shortcut: GlobalShortcut, id: UInt32) -> EventHotKeyRef? {
        guard shortcut.hasUsableKeyCode else { return nil }
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(shortcut.carbonKeyCode, shortcut.carbonModifiers,
                                         EventHotKeyID(signature: Self.signature, id: id),
                                         GetEventDispatcherTarget(), 0, &ref)
        return status == noErr ? ref : nil
    }

    private func installHandlerIfNeeded() {
        guard handler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { _, event, userData -> OSStatus in
            guard let userData, let event else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject),
                              EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &id)
            guard id.signature == ClipboardClipShortcutService.signature, id.id != 0
            else { return OSStatus(eventNotHandledErr) }
            let service = Unmanaged<ClipboardClipShortcutService>.fromOpaque(userData).takeUnretainedValue()
            DispatchQueue.main.async { service.fire(hotKeyID: id.id) }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    private func fire(hotKeyID: UInt32) {
        guard let clipID = clipsByHotKeyID[hotKeyID] else { return }
        ClipboardHistoryService.shared.pasteClipFromShortcut(clipID)
    }
}
