// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import ApplicationServices

/// Where macOS draws its own Live Activity over the camera, such as the
/// System & App Protection Override indicator of 27.3. It sits in front of
/// the island and hides whatever lies under it, so the island treats it as a
/// wider camera and keeps its own content on either side.
///
/// Nothing here is documented by Apple: MenuBarAgent exposes the activities
/// to Accessibility in a window named `ax-center-hud-window`, each one with
/// the subrole `AXLiveActivity`. If that changes nothing is found, and the
/// island goes back to the camera's own width.
final class NotchSystemActivityMonitor {
    static let shared = NotchSystemActivityMonitor()

    private static let hostBundleID = "com.apple.MenuBarAgent"
    private static let hostWindowID = "ax-center-hud-window"
    private static let activitySubrole = "AXLiveActivity"
    /// Past this share of the display the frames describe something else.
    private static let widestShare: CGFloat = 0.3

    private var frames: [CGRect] = []
    private var timer: Timer?
    private var reading = false
    private var onChange: (() -> Void)?
    private let queue = DispatchQueue(label: "com.vorssaint.notch.system-activity", qos: .utility)

    func start(onChange: @escaping () -> Void) {
        self.onChange = onChange
        guard timer == nil else { return }
        // No event for an activity coming or going has been observed.
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.read() }
        timer.tolerance = 0.2
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
        read()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        onChange = nil
        frames = []
    }

    /// The least width the island's camera region needs on `screen`, zero
    /// when macOS shows nothing over that display's camera.
    func cameraWidth(on screen: NSScreen) -> CGFloat {
        guard let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea else { return 0 }
        return Self.cameraWidth(covering: frames, screen: screen.frame, barHeight: screen.safeAreaInsets.top,
                                camera: left.maxX...max(left.maxX, right.minX)) ?? 0
    }

    /// Nil when the frames cannot be the strip around the camera. The island
    /// is centred on the camera, so the side that reaches further sets both.
    static func cameraWidth(covering frames: [CGRect], screen: CGRect, barHeight: CGFloat,
                            camera: ClosedRange<CGFloat>) -> CGFloat? {
        let bar = CGRect(x: screen.minX, y: screen.maxY - barHeight, width: screen.width, height: barHeight)
        let strip = frames.filter { bar.insetBy(dx: 0, dy: -2).contains($0) }
        guard let first = strip.first else { return nil }
        let reach = strip.dropFirst().reduce(first) { $0.union($1) }
        let middle = (camera.lowerBound + camera.upperBound) / 2
        guard reach.minX < middle, reach.maxX > middle else { return nil }
        let width = max(middle - reach.minX, reach.maxX - middle).rounded(.up) * 2
        return width <= screen.width * widestShare ? width : nil
    }

    private func read() {
        guard !reading, let primaryTop = NSScreen.screens.first?.frame.maxY else { return }
        reading = true
        queue.async { [weak self] in
            let found = Self.activityFrames(primaryTop: primaryTop)
            DispatchQueue.main.async {
                guard let self else { return }
                self.reading = false
                guard self.timer != nil, let found, self.settles(found), found != self.frames else { return }
                self.frames = found
                self.onChange?()
            }
        }
    }

    /// An activity opened by the pointer is taller than the bar for a while.
    /// The strip it returns to is still the one to leave room for.
    private func settles(_ found: [CGRect]) -> Bool {
        found.isEmpty || NSScreen.screens.contains { screen in
            guard let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea else { return false }
            return Self.cameraWidth(covering: found, screen: screen.frame, barHeight: screen.safeAreaInsets.top,
                                    camera: left.maxX...max(left.maxX, right.minX)) != nil
        }
    }

    /// Empty when macOS shows no activity, nil when it did not answer.
    private static func activityFrames(primaryTop: CGFloat) -> [CGRect]? {
        guard AXIsProcessTrusted(),
              let host = NSRunningApplication.runningApplications(withBundleIdentifier: hostBundleID).first
        else { return [] }
        // The window list needs no Accessibility read, so the agent is only
        // asked while it has something in front of the menu bar.
        guard hasRaisedWindow(host.processIdentifier) else { return [] }
        let reader = NotchMenuBarAXReader(primaryTop: primaryTop)
        let app = AXUIElementCreateApplication(host.processIdentifier)
        guard let windows = reader.children(app, attribute: kAXWindowsAttribute) else { return nil }
        let activities = windows
            .filter { reader.value($0, kAXIdentifierAttribute) as? String == hostWindowID }
            .flatMap { reader.children($0) ?? [] }
            .filter { reader.value($0, kAXSubroleAttribute) as? String == activitySubrole }
        let frames = activities.compactMap(reader.frame)
        return reader.timeRemaining > 0 && frames.count == activities.count ? frames : nil
    }

    private static func hasRaisedWindow(_ pid: pid_t) -> Bool {
        let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
        let status = Int(CGWindowLevelForKey(.statusWindow))
        return windows.contains {
            $0[kCGWindowOwnerPID as String] as? pid_t == pid && ($0[kCGWindowLayer as String] as? Int ?? 0) > status
        }
    }
}
