// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// How quietly the closed island's Keep Awake and timer strips speak. Both
/// can sit there for hours, and at the timer's original size in full colour
/// they drew the eye long after the person had stopped needing them. Each
/// strip and the wing measured for it read these, so the island stays
/// exactly as wide as what it draws.
enum NotchQuietStripStyle {
    /// Caps below the original 20 and 16 points; a short strip keeps the
    /// timer's own fit so nothing grows past the silhouette.
    static let iconCap: CGFloat = 14
    static let textCap: CGFloat = 12
    /// Each feature's own hue, dimmed so it still names the feature on black.
    static let keepAwakeTint = Color.yellow.opacity(0.6)
    static let timerTint = Color.orange.opacity(0.6)

    static func iconSize(height: CGFloat) -> CGFloat {
        min(iconCap, NotchTimerSupport.stripIconSize(height: height))
    }

    static func textSize(height: CGFloat) -> CGFloat {
        min(textCap, NotchTimerSupport.stripTextSize(height: height))
    }
}
