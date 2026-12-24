// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

/// The room the island leaves for a Live Activity macOS draws on the camera.
enum NotchSystemActivityTests {
    static func run(_ suite: TestSuite) {
        // Measured on a MacBook Pro with macOS 27.3.1.
        let screen = CGRect(x: 0, y: 0, width: 1736, height: 1133)
        let camera: ClosedRange<CGFloat> = 838.5...897.5
        let pill = CGRect(x: 808.5, y: 1093, width: 119.5, height: 34)
        func width(_ frames: [CGRect]) -> CGFloat? {
            NotchSystemActivityMonitor.cameraWidth(covering: frames, screen: screen, barHeight: 40, camera: camera)
        }
        suite.expect(width([pill]) == 120, "the wider side of the indicator sets both")
        suite.expect(width([]) == nil, "no activity asks for no room")
        suite.expect(width([pill, CGRect(x: 932, y: 1093, width: 34, height: 34)]) == 196,
                     "a second activity beside the first is cleared as well")
        suite.expect(width([CGRect(x: 1200, y: 1093, width: 60, height: 34)]) == nil,
                     "an activity away from the camera hides nothing of the island")
        suite.expect(width([CGRect(x: 700, y: 900, width: 336, height: 227)]) == nil,
                     "an opened activity is not the strip")
        suite.expect(width([CGRect(x: 200, y: 1093, width: 1300, height: 34)]) == nil,
                     "an implausible width is ignored")

        func geometry(_ minimum: CGFloat, fit: NotchCameraFit = .zero, safeAreaTop: CGFloat = 40) -> NotchGeometry {
            NotchGeometry(screen: screen, safeAreaTop: safeAreaTop, cameraWidth: 59, menuBarHeight: 45,
                          compactSideRoom: 300, cameraFit: fit, minimumCameraWidth: minimum)
        }
        let plain = geometry(0), aside = geometry(120)
        suite.expect(plain.cameraWidth == 59 && aside.cameraWidth == 120
                     && aside.physicalCamera == plain.physicalCamera,
                     "the island's camera region widens while the camera itself stays")
        suite.expect(geometry(40, fit: NotchCameraFit(width: 10, height: 0)).cameraWidth == 69,
                     "a fit already wider than the indicator is kept")
        suite.expect(!aside.hasSameMenuBar(as: plain), "the menus' room is measured again for the wider region")
        suite.expect(geometry(300, safeAreaTop: 0) == geometry(0, safeAreaTop: 0),
                     "a display without a camera is left alone")
        let strip = aside.compactTimerGeometry(showsDownloads: false, wing: 60)
        let left = screen.midX - strip.compactActivityCameraGap / 2, right = screen.midX + strip.compactActivityCameraGap / 2
        suite.expect(left <= pill.minX && right >= pill.maxX, "a strip's wings start outside the indicator")
    }
}
