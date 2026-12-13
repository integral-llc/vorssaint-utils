// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint
import Foundation

/// Which count noun a number takes. Languages that do not inflect after a
/// number use `.invariant`.
enum ClipboardPluralRule {
    /// 1 is singular: English, German, Spanish, Italian, Turkish.
    case oneOther
    /// 0 and 1 are singular: French, Portuguese.
    case zeroOneOther
    /// Russian and Ukrainian: 1, 21 / 2-4, 22-24 / the rest.
    case eastSlavic
    /// Slovak: 1 / 2-4 / the rest.
    case slovak
    case invariant

    enum Form { case one, few, many }

    func form(for count: Int) -> Form {
        let n = abs(count)
        switch self {
        case .oneOther: return n == 1 ? .one : .many
        case .zeroOneOther: return n <= 1 ? .one : .many
        case .eastSlavic:
            if n % 10 == 1, n % 100 != 11 { return .one }
            if (2...4).contains(n % 10), !(12...14).contains(n % 100) { return .few }
            return .many
        case .slovak:
            if n == 1 { return .one }
            return (2...4).contains(n) ? .few : .many
        case .invariant: return .many
        }
    }
}

/// What VoiceOver reads for the clipboard library: sidebar rows, sort,
/// density and tiles. The tag list format lives in ClipboardLibraryStrings,
/// the drag and drop hints in ClipboardDragStrings.
struct ClipboardAccessibilityStrings {
    let rule: ClipboardPluralRule
    /// "%d clip", "%d clips" and, where a language has one, the few form.
    let clipsOne: String
    let clipsFew: String
    let clipsMany: String
    /// A sidebar row: name, then count phrase.
    let sidebarRowFormat: String
    let sortFormat: String
    /// The density toggle's hint: the view it switches to.
    let densitySwitchFormat: String
    let pinned: String
    let separator: String

    func clips(_ count: Int) -> String {
        let format: String
        switch rule.form(for: count) {
        case .one: format = clipsOne
        case .few: format = clipsFew
        case .many: format = clipsMany
        }
        return String(format: format, count)
    }
}

extension FeatureStrings {
    static func clipboardAccessibility(_ language: AppLanguage) -> ClipboardAccessibilityStrings {
        switch language {
        case .enUS: return .enUS
        case .ca: return .ca
        case .cs: return .cs
        case .nl: return .nl
        case .ptBR: return .ptBR
        case .tr: return .tr
        case .ru: return .ru
        case .es: return .es
        case .sk: return .sk
        case .de: return .de
        case .fr: return .fr
        case .it: return .it
        case .ja: return .ja
        case .ko: return .ko
        case .uk: return .uk
        case .zhHans: return .zhHans
        case .zhTW: return .zhTW
        case .zhHK: return .zhHK
        }
    }
}

extension ClipboardAccessibilityStrings {
    static let enUS = ClipboardAccessibilityStrings(
        rule: .oneOther,
        clipsOne: "%d clip", clipsFew: "%d clips", clipsMany: "%d clips",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Sort: %@",
        densitySwitchFormat: "Switch to %@",
        pinned: "Pinned",
        separator: ", "
    )

    static let nl = ClipboardAccessibilityStrings(
        rule: .oneOther,
        clipsOne: "%d fragment", clipsFew: "%d fragmenten", clipsMany: "%d fragmenten",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Sorteer op: %@",
        densitySwitchFormat: "Schakel over naar %@",
        pinned: "Vastgemaakt",
        separator: ", "
    )

    static let ca = ClipboardAccessibilityStrings(
        rule: .oneOther,
        clipsOne: "%d retall", clipsFew: "%d retalls", clipsMany: "%d retalls",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Ordena per: %@",
        densitySwitchFormat: "Canvia a %@",
        pinned: "Fixat",
        separator: ", "
    )

    static let cs = ClipboardAccessibilityStrings(
        rule: .slovak,
        clipsOne: "%d položka", clipsFew: "%d položky", clipsMany: "%d položek",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Řazení: %@",
        densitySwitchFormat: "Přepnout na %@",
        pinned: "Připnuto",
        separator: ", "
    )

    static let ptBR = ClipboardAccessibilityStrings(
        rule: .zeroOneOther,
        clipsOne: "%d item", clipsFew: "%d itens", clipsMany: "%d itens",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Ordenar: %@",
        densitySwitchFormat: "Mudar para %@",
        pinned: "Fixado",
        separator: ", "
    )

    static let tr = ClipboardAccessibilityStrings(
        rule: .oneOther,
        clipsOne: "%d öğe", clipsFew: "%d öğe", clipsMany: "%d öğe",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Sırala: %@",
        densitySwitchFormat: "%@ görünümüne geç",
        pinned: "Sabitlenmiş",
        separator: ", "
    )

    static let ru = ClipboardAccessibilityStrings(
        rule: .eastSlavic,
        clipsOne: "%d клип", clipsFew: "%d клипа", clipsMany: "%d клипов",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Сортировка: %@",
        densitySwitchFormat: "Переключить на «%@»",
        pinned: "Закреплён",
        separator: ", "
    )

    static let es = ClipboardAccessibilityStrings(
        rule: .oneOther,
        clipsOne: "%d elemento", clipsFew: "%d elementos", clipsMany: "%d elementos",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Ordenar: %@",
        densitySwitchFormat: "Cambiar a %@",
        pinned: "Fijado",
        separator: ", "
    )

    static let sk = ClipboardAccessibilityStrings(
        rule: .slovak,
        clipsOne: "%d položka", clipsFew: "%d položky", clipsMany: "%d položiek",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Zoradiť: %@",
        densitySwitchFormat: "Prepnúť na %@",
        pinned: "Pripnuté",
        separator: ", "
    )

    static let de = ClipboardAccessibilityStrings(
        rule: .oneOther,
        clipsOne: "%d Eintrag", clipsFew: "%d Einträge", clipsMany: "%d Einträge",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Sortierung: %@",
        densitySwitchFormat: "Zu %@ wechseln",
        pinned: "Angeheftet",
        separator: ", "
    )

    static let fr = ClipboardAccessibilityStrings(
        rule: .zeroOneOther,
        clipsOne: "%d clip", clipsFew: "%d clips", clipsMany: "%d clips",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Tri\u{00A0}: %@",
        densitySwitchFormat: "Passer à %@",
        pinned: "Épinglé",
        separator: ", "
    )

    static let it = ClipboardAccessibilityStrings(
        rule: .oneOther,
        clipsOne: "%d elemento", clipsFew: "%d elementi", clipsMany: "%d elementi",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Ordina: %@",
        densitySwitchFormat: "Passa a %@",
        pinned: "Fissato",
        separator: ", "
    )

    static let ja = ClipboardAccessibilityStrings(
        rule: .invariant,
        clipsOne: "%d 件", clipsFew: "%d 件", clipsMany: "%d 件",
        sidebarRowFormat: "%@、%@",
        sortFormat: "並べ替え: %@",
        densitySwitchFormat: "%@に切り替え",
        pinned: "ピン留め済み",
        separator: "、"
    )

    static let ko = ClipboardAccessibilityStrings(
        rule: .invariant,
        clipsOne: "%d개", clipsFew: "%d개", clipsMany: "%d개",
        sidebarRowFormat: "%@, %@",
        sortFormat: "정렬: %@",
        densitySwitchFormat: "%@ 보기로 전환",
        pinned: "고정됨",
        separator: ", "
    )

    static let uk = ClipboardAccessibilityStrings(
        rule: .eastSlavic,
        clipsOne: "%d кліп", clipsFew: "%d кліпи", clipsMany: "%d кліпів",
        sidebarRowFormat: "%@, %@",
        sortFormat: "Сортування: %@",
        densitySwitchFormat: "Перемкнути на «%@»",
        pinned: "Закріплено",
        separator: ", "
    )

    static let zhHans = ClipboardAccessibilityStrings(
        rule: .invariant,
        clipsOne: "%d 项", clipsFew: "%d 项", clipsMany: "%d 项",
        sidebarRowFormat: "%@，%@",
        sortFormat: "排序：%@",
        densitySwitchFormat: "切换到%@",
        pinned: "已固定",
        separator: "，"
    )

    static let zhTW = ClipboardAccessibilityStrings(
        rule: .invariant,
        clipsOne: "%d 個項目", clipsFew: "%d 個項目", clipsMany: "%d 個項目",
        sidebarRowFormat: "%@，%@",
        sortFormat: "排序：%@",
        densitySwitchFormat: "切換為%@",
        pinned: "已釘選",
        separator: "，"
    )

    static let zhHK = ClipboardAccessibilityStrings(
        rule: .invariant,
        clipsOne: "%d 個項目", clipsFew: "%d 個項目", clipsMany: "%d 個項目",
        sidebarRowFormat: "%@，%@",
        sortFormat: "排序：%@",
        densitySwitchFormat: "切換為%@",
        pinned: "已釘選",
        separator: "，"
    )
}
