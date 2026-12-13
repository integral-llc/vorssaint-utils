// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Per-clip global shortcuts: the recorder in a pinned clip's preview and the
/// sidebar row listing the clips that have one. The conflict warnings are the
/// sentences every shortcut field already shows.
struct ClipboardClipShortcutStrings {
    /// Label of the recorder row in the preview.
    let rowLabel: String
    /// Tooltip and accessibility help of the recorder.
    let rowHelp: String
    /// The library sidebar row listing clips that have a shortcut.
    let sidebarRow: String
}

extension FeatureStrings {
    static func clipboardClipShortcuts(_ language: AppLanguage) -> ClipboardClipShortcutStrings {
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

extension ClipboardClipShortcutStrings {
    static let enUS = ClipboardClipShortcutStrings(
        rowLabel: "Global shortcut",
        rowHelp: "Pastes this clip in any app, without opening history.",
        sidebarRow: "Shortcuts"
    )

    static let nl = ClipboardClipShortcutStrings(
        rowLabel: "Algemene sneltoets",
        rowHelp: "Plakt dit fragment in elke app zonder de geschiedenis te openen.",
        sidebarRow: "Sneltoetsen"
    )

    static let ca = ClipboardClipShortcutStrings(
        rowLabel: "Drecera global",
        rowHelp: "Enganxa aquest retall en qualsevol aplicació sense obrir l’historial.",
        sidebarRow: "Dreceres"
    )

    static let cs = ClipboardClipShortcutStrings(
        rowLabel: "Globální zkratka",
        rowHelp: "Vloží tuto položku v libovolné aplikaci bez otevření historie.",
        sidebarRow: "Zkratky"
    )

    static let ptBR = ClipboardClipShortcutStrings(
        rowLabel: "Atalho global",
        rowHelp: "Cola este clipe em qualquer app, sem abrir o histórico.",
        sidebarRow: "Atalhos"
    )

    static let tr = ClipboardClipShortcutStrings(
        rowLabel: "Genel kısayol",
        rowHelp: "Geçmişi açmadan bu klibi herhangi bir uygulamaya yapıştırır.",
        sidebarRow: "Kısayollar"
    )

    static let ru = ClipboardClipShortcutStrings(
        rowLabel: "Глобальное сочетание",
        rowHelp: "Вставляет этот клип в любом приложении, не открывая историю.",
        sidebarRow: "Сочетания"
    )

    static let es = ClipboardClipShortcutStrings(
        rowLabel: "Atajo global",
        rowHelp: "Pega este clip en cualquier app, sin abrir el historial.",
        sidebarRow: "Atajos"
    )

    static let sk = ClipboardClipShortcutStrings(
        rowLabel: "Globálna skratka",
        rowHelp: "Vloží tento klip v ľubovoľnej aplikácii bez otvorenia histórie.",
        sidebarRow: "Skratky"
    )

    static let de = ClipboardClipShortcutStrings(
        rowLabel: "Globaler Kurzbefehl",
        rowHelp: "Fügt diesen Clip in jeder App ein, ohne den Verlauf zu öffnen.",
        sidebarRow: "Kurzbefehle"
    )

    static let fr = ClipboardClipShortcutStrings(
        rowLabel: "Raccourci global",
        rowHelp: "Colle ce clip dans n’importe quelle app, sans ouvrir l’historique.",
        sidebarRow: "Raccourcis"
    )

    static let it = ClipboardClipShortcutStrings(
        rowLabel: "Scorciatoia globale",
        rowHelp: "Incolla questo clip in qualsiasi app, senza aprire la cronologia.",
        sidebarRow: "Scorciatoie"
    )

    static let ja = ClipboardClipShortcutStrings(
        rowLabel: "グローバルショートカット",
        rowHelp: "履歴を開かずに、このクリップをどのアプリにもペーストします。",
        sidebarRow: "ショートカット"
    )

    static let ko = ClipboardClipShortcutStrings(
        rowLabel: "전역 단축키",
        rowHelp: "기록을 열지 않고 이 클립을 어떤 앱에든 붙여넣습니다.",
        sidebarRow: "단축키"
    )

    static let uk = ClipboardClipShortcutStrings(
        rowLabel: "Глобальна комбінація",
        rowHelp: "Вставляє цей кліп у будь-якому застосунку, не відкриваючи історію.",
        sidebarRow: "Комбінації"
    )

    static let zhHans = ClipboardClipShortcutStrings(
        rowLabel: "全局快捷键",
        rowHelp: "无需打开历史记录，即可在任何 App 中粘贴此剪贴项。",
        sidebarRow: "快捷键"
    )

    static let zhTW = ClipboardClipShortcutStrings(
        rowLabel: "全域快速鍵",
        rowHelp: "不必開啟歷史記錄，即可在任何 App 中貼上此項目。",
        sidebarRow: "快速鍵"
    )

    static let zhHK = ClipboardClipShortcutStrings(
        rowLabel: "全域快速鍵",
        rowHelp: "毋須開啟歷史記錄，即可在任何 App 中貼上此項目。",
        sidebarRow: "快速鍵"
    )
}
