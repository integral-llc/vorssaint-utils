// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// How quietly the closed island says the Mac is being kept awake. A session
/// can run all day, so at the timer's size and full yellow the cup and its
/// time left drew the eye long after the person had stopped needing them.
/// The strip and the wing it measures both read these, so the island stays
/// exactly as wide as what it draws.
enum NotchKeepAwakeStripStyle {
    /// Caps below the timer's 20 and 16 points; a short strip keeps the
    /// timer's own fit so nothing grows past the silhouette.
    static let iconCap: CGFloat = 14
    static let textCap: CGFloat = 12
    /// The tile's yellow, dimmed so the hue still names the feature on black.
    static let tint = Color.yellow.opacity(0.6)

    static func iconSize(height: CGFloat) -> CGFloat {
        min(iconCap, NotchTimerSupport.stripIconSize(height: height))
    }

    static func textSize(height: CGFloat) -> CGFloat {
        min(textCap, NotchTimerSupport.stripTextSize(height: height))
    }
}
