// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The row under "Show only the current desktop" that decides whether
/// fullscreen windows on other desktops still join the list.
struct SwitcherFullscreenScopeStrings {
    let label: String
    let caption: String
}

extension FeatureStrings {
    static func switcherFullscreenScope(_ language: AppLanguage) -> SwitcherFullscreenScopeStrings {
        switch language {
        case .ru: return .ru
        case .nl: return .nl
        case .ca: return .ca
        case .cs: return .cs
        default: return .enUS
        }
    }
}

extension SwitcherFullscreenScopeStrings {
    static let enUS = SwitcherFullscreenScopeStrings(
        label: "Fullscreen windows from other desktops",
        caption: "Turn off to list this desktop only. A fullscreen app then shows up only on its own fullscreen Space."
    )

    static let nl = SwitcherFullscreenScopeStrings(
        label: "Schermvullende vensters van andere bureaubladen",
        caption: "Schakel dit uit om alleen dit bureaublad te tonen. Een schermvullende app verschijnt dan alleen in de eigen schermvullende Space."
    )

    static let ca = SwitcherFullscreenScopeStrings(
        label: "Finestres a pantalla completa d’altres escriptoris",
        caption: "Desactiva-ho per mostrar només aquest escriptori. Cada aplicació a pantalla completa apareixerà només al seu propi espai."
    )

    static let cs = SwitcherFullscreenScopeStrings(
        label: "Celoobrazovková okna z ostatních ploch",
        caption: "Vypnutím zobrazíte pouze aktuální plochu. Aplikace v režimu celé obrazovky se pak zobrazí jen na své vlastní ploše."
    )

    static let ru = SwitcherFullscreenScopeStrings(
        label: "Полноэкранные окна с других рабочих столов",
        caption: "Выключите, чтобы показывать только этот рабочий стол. Полноэкранное приложение тогда видно только в своём полноэкранном пространстве."
    )
}
