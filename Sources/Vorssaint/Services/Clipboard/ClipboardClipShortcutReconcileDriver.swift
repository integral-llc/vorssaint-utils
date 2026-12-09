// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Decides when a clip-shortcut reconcile runs. On the main thread it runs at
/// once, so a clip lets go of a combination before the feature that now owns it
/// registers it. Off the main thread it hops first. When a reconcile leaves a
/// key refused, exactly one follow-up runs on the next main turn: a feature
/// that just gave a combination back still holds it while the first reconcile
/// runs, and has released it by the time the follow-up does. The follow-up
/// never schedules another, so a key the system refuses for good is not
/// retried in a loop. Main-thread state; `schedule` must run its work there.
final class ClipboardClipShortcutReconcileDriver {
    private let isMainThread: () -> Bool
    private let schedule: (@escaping () -> Void) -> Void
    /// Runs one reconcile and says whether any binding is still refused. The
    /// flag is true for the follow-up, whose refusals are the lasting ones.
    private let reconcile: (_ isFollowUp: Bool) -> Bool
    private var followUpPending = false

    init(isMainThread: @escaping () -> Bool,
         schedule: @escaping (@escaping () -> Void) -> Void,
         reconcile: @escaping (_ isFollowUp: Bool) -> Bool) {
        self.isMainThread = isMainThread
        self.schedule = schedule
        self.reconcile = reconcile
    }

    func request() {
        if isMainThread() {
            run(allowsFollowUp: true)
        } else {
            schedule { [weak self] in self?.run(allowsFollowUp: true) }
        }
    }

    private func run(allowsFollowUp: Bool) {
        let stillRefused = reconcile(!allowsFollowUp)
        guard stillRefused, allowsFollowUp, !followUpPending else { return }
        followUpPending = true
        schedule { [weak self] in
            guard let self else { return }
            followUpPending = false
            run(allowsFollowUp: false)
        }
    }
}
