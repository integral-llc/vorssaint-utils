// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Carbon.HIToolbox
import Foundation

/// Plays a sound whenever the selected keyboard layout changes, however it
/// changed: the Input menu, a shortcut, the Super key or a correction.
///
/// NSSound on purpose: it plays on the default output device at the main
/// volume. The system alert path would route it to the sound effects device
/// at the alert volume, which is often a speaker nobody is listening to.
/// Main thread only, like the settings and the notification that drive it.
final class LayoutChangeSound {
    static let shared = LayoutChangeSound()

    private var observer: NSObjectProtocol?
    private var sound: NSSound?
    private var soundName: String?
    private var currentID: String?
    private var ownSwitches = LayoutOwnSwitches()

    private init() {}

    func syncWithPreferences() {
        let defaults = UserDefaults.standard
        guard LayoutChangeSoundSupport.isEnabled(in: defaults),
              let name = LayoutChangeSoundSupport.resolvedSoundName(
                stored: defaults.string(forKey: DefaultsKey.layoutChangeSoundName))
        else {
            stop()
            return
        }
        if name != soundName {
            soundName = name
            sound = NSSound(contentsOf: TextSnippetSupport.soundFileURL(for: name), byReference: true)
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
    func preview() {
        play()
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
        play()
    }

    private func play() {
        guard let sound else { return }
        // A second switch while the first sound is still ringing restarts it,
        // so every switch is heard rather than the later ones being dropped.
        sound.stop()
        sound.play()
    }

    private func stop() {
        if let observer { DistributedNotificationCenter.default().removeObserver(observer) }
        observer = nil
        sound?.stop()
        sound = nil
        soundName = nil
        currentID = nil
        ownSwitches = LayoutOwnSwitches()
    }
}
