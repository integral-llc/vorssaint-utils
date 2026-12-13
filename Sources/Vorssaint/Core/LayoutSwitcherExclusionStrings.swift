// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The two lists on the Layout Switcher page: apps where automatic correction
/// stands down, and words it was told to leave alone.
struct LayoutSwitcherExclusionStrings {
    let appsTitle: String
    let addApp: String
    let remove: String
    let appsCaption: String
    let refusedTitle: String
    let refusedCaption: String
    let refusedEmpty: String
}

extension FeatureStrings {
    static func layoutSwitcherExclusions(_ language: AppLanguage) -> LayoutSwitcherExclusionStrings {
        switch language {
        case .ru: return .ru
        case .nl: return .nl
        case .ca: return .ca
        case .cs: return .cs
        default: return .enUS
        }
    }
}

extension LayoutSwitcherExclusionStrings {
    static let enUS = LayoutSwitcherExclusionStrings(
        appsTitle: "Don’t correct as you type in these apps",
        addApp: "Add an app…",
        remove: "Remove",
        appsCaption: "Terminals and code editors are good candidates. The shortcut still works in these apps.",
        refusedTitle: "Words left as typed",
        refusedCaption: "Corrections you took back, with the shortcut or by deleting the word and typing it again. Remove one to have it corrected again.",
        refusedEmpty: "None yet."
    )

    static let nl = LayoutSwitcherExclusionStrings(
        appsTitle: "Geen automatische correctie in deze apps",
        addApp: "Voeg een app toe…",
        remove: "Verwijder",
        appsCaption: "Denk bijvoorbeeld aan terminals en code-editors. De sneltoets werkt nog steeds in deze apps.",
        refusedTitle: "Woorden die blijven zoals je ze typt",
        refusedCaption: "Correcties die je ongedaan hebt gemaakt met de sneltoets of door het woord te wissen en opnieuw te typen. Verwijder een woord om het weer te laten corrigeren.",
        refusedEmpty: "Nog geen woorden."
    )

    static let ca = LayoutSwitcherExclusionStrings(
        appsTitle: "No corregeixis mentre escric en aquestes aplicacions",
        addApp: "Afegeix una aplicació…",
        remove: "Elimina",
        appsCaption: "Els terminals i els editors de codi són bons candidats. La drecera hi continua funcionant.",
        refusedTitle: "Paraules que es deixen tal com les escrius",
        refusedCaption: "Correccions que has desfet amb la drecera o esborrant la paraula i tornant-la a escriure. Elimina una paraula de la llista perquè es torni a corregir.",
        refusedEmpty: "Encara no n’hi ha cap."
    )

    static let cs = LayoutSwitcherExclusionStrings(
        appsTitle: "V těchto aplikacích neopravovat při psaní",
        addApp: "Přidat aplikaci…",
        remove: "Odebrat",
        appsCaption: "Hodí se například pro terminály a editory kódu. Zkratka v těchto aplikacích stále funguje.",
        refusedTitle: "Slova ponechaná beze změny",
        refusedCaption: "Opravy, které jste vrátili zkratkou nebo smazáním a opětovným zadáním slova. Odeberte slovo ze seznamu, aby se znovu opravovalo.",
        refusedEmpty: "Zatím žádná."
    )

    static let ru = LayoutSwitcherExclusionStrings(
        appsTitle: "Не исправлять при наборе в этих приложениях",
        addApp: "Добавить приложение…",
        remove: "Удалить",
        appsCaption: "Подходят терминалы и редакторы кода. Сочетание клавиш в этих приложениях по-прежнему работает.",
        refusedTitle: "Слова, оставленные как набраны",
        refusedCaption: "Исправления, которые вы отменили сочетанием клавиш или стерев слово и набрав его заново. Удалите слово, чтобы оно снова исправлялось.",
        refusedEmpty: "Пока нет."
    )
}
