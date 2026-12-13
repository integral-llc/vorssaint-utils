// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The row under "Show the last capture outline" that sets the key capturing it.
struct ScreenshotRepeatRegionStrings {
    let label: String
    let caption: String
}

extension FeatureStrings {
    static func screenshotRepeatRegion(_ language: AppLanguage) -> ScreenshotRepeatRegionStrings {
        switch language {
        case .ru: return .ru
        case .nl: return .nl
        case .ca: return .ca
        case .cs: return .cs
        default: return .enUS
        }
    }
}

extension ScreenshotRepeatRegionStrings {
    static let enUS = ScreenshotRepeatRegionStrings(
        label: "Capture the last outline",
        caption: "While the capture screen shows the last outline, this takes that region in one press. R does the same."
    )

    static let nl = ScreenshotRepeatRegionStrings(
        label: "Leg de laatste selectie vast",
        caption: "Als de vorige omtrek op het opnamescherm staat, leg je dit gebied met één druk op de toets vast. Dit kan ook met R."
    )

    static let ca = ScreenshotRepeatRegionStrings(
        label: "Captura l’última selecció",
        caption: "Quan la pantalla de captura mostra l’últim contorn, pots capturar aquella regió amb una pulsació. La tecla R fa el mateix."
    )

    static let cs = ScreenshotRepeatRegionStrings(
        label: "Zachytit poslední výběr",
        caption: "Pokud je při pořizování snímku vidět poslední obrys, zachytíte stejnou oblast jediným stisknutím. Totéž provede klávesa R."
    )

    static let ru = ScreenshotRepeatRegionStrings(
        label: "Снять последний контур",
        caption: "Когда на экране съёмки виден последний контур, это сочетание снимает ту же область одним нажатием. Клавиша R делает то же самое."
    )
}
