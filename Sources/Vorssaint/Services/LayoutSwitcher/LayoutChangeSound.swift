// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Carbon.HIToolbox
import Foundation

/// Plays a sound whenever the selected keyboard layout changes, however it
/// changed: the Input menu, a shortcut, the Super key or a correction. Each
/// layout has its own sound, so the switch is heard and so is where it went.
///
/// NSSound on purpose: it plays on the default output device at the main
/// volume. The system alert path would route it to the sound effects device
/// at the alert volume, which is often a speaker nobody is listening to.
/// Main thread only, like the settings and the notification that drive it.
final class LayoutChangeSound {
    static let shared = LayoutChangeSound()

    struct Layout: Identifiable, Equatable {
        let id: String
        let name: String
    }

    private var observer: NSObjectProtocol?
    private var sounds: [String: NSSound] = [:]
    private var playing: NSSound?
    private var currentID: String?
    private var ownSwitches = LayoutOwnSwitches()

    private init() {}

    /// The enabled keyboard sources in Input menu order, with the names the
    /// menu shows.
    static func enabledLayouts() -> [Layout] {
        InputSourceSelection.selectableInputSources().compactMap { source in
            guard let id = InputSourceSelection.inputSourceString(source, property: kTISPropertyInputSourceID)
            else { return nil }
            let name = InputSourceSelection.inputSourceString(source, property: kTISPropertyLocalizedName)
            return Layout(id: id, name: name ?? id)
        }
    }

    func syncWithPreferences() {
        guard LayoutChangeSoundSupport.isEnabled(in: .standard) else {
            stop()
            return
        }
        guard observer == nil else { return }
        // Read now so the first notice after turning the sound on, which may
        // only repeat the current layout, stays quiet.
        currentID = InputSourceSelection.currentSourceID()
        observer = DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil,
            queue: .main
        ) { [weak self] _ in self?.layoutChanged() }
    }

    /// The settings picker plays the sound it just chose.
    func preview(_ name: String) {
        play(name)
    }

    /// The Command Bar borrows a Latin layout and gives it back; neither is
    /// news to the typist.
    func noteOwnSwitch(to sourceID: String) {
        ownSwitches.expect(sourceID, at: Date())
    }

    private func layoutChanged() {
        // The system repeats the notice for the layout already selected.
        guard let id = InputSourceSelection.currentSourceID(), id != currentID else { return }
        currentID = id
        guard !ownSwitches.claim(id, at: Date()) else { return }
        // Read per switch rather than cached: a layout added or a sound
        // picked since is in effect on the very next switch.
        var layoutIDs = Self.enabledLayouts().map(\.id)
        if !layoutIDs.contains(id) { layoutIDs.append(id) }
        let assigned = LayoutChangeSoundSupport.assignedSounds(
            layoutIDs: layoutIDs, chosen: LayoutChangeSoundSupport.chosenSounds(in: .standard))
        if let name = assigned[id] { play(name) }
    }

    private func play(_ name: String) {
        // A second switch while the first sound still rings cuts it off, so
        // the sound heard is always the layout landed on.
        playing?.stop()
        let sound = sounds[name]
            ?? NSSound(contentsOf: TextSnippetSupport.soundFileURL(for: name), byReference: true)
        sounds[name] = sound
        playing = sound
        sound?.play()
    }

    private func stop() {
        if let observer { DistributedNotificationCenter.default().removeObserver(observer) }
        observer = nil
        playing?.stop()
        playing = nil
        sounds = [:]
        currentID = nil
        ownSwitches = LayoutOwnSwitches()
    }
}
