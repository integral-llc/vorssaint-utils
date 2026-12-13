// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Dragging clips out of the clipboard history and dropping items into it.
struct ClipboardDragStrings {
    /// Kind label of a clip added by dropping something onto the history.
    let dropped: String
    /// Shown over a history surface while a drag is over it.
    let dropHint: String
    /// VoiceOver hint of a clip that can be dragged out.
    let dragHint: String
}

extension FeatureStrings {
    static func clipboardDrag(_ language: AppLanguage) -> ClipboardDragStrings {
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

extension ClipboardDragStrings {
    static let enUS = ClipboardDragStrings(
        dropped: "Dropped",
        dropHint: "Drop to add to history",
        dragHint: "Drag to place this clip in another app"
    )

    static let nl = ClipboardDragStrings(
        dropped: "Neergezet",
        dropHint: "Zet neer om toe te voegen aan de geschiedenis",
        dragHint: "Sleep dit fragment naar een andere app"
    )

    static let ca = ClipboardDragStrings(
        dropped: "Deixat anar",
        dropHint: "Deixa-ho anar per afegir-ho a l’historial",
        dragHint: "Arrossega aquest retall a una altra aplicació"
    )

    static let cs = ClipboardDragStrings(
        dropped: "Přetaženo",
        dropHint: "Přetažením přidáte položku do historie",
        dragHint: "Přetáhněte tuto položku do jiné aplikace"
    )

    static let ptBR = ClipboardDragStrings(
        dropped: "Arrastado",
        dropHint: "Solte para adicionar ao histórico",
        dragHint: "Arraste para colocar este item em outro app"
    )

    static let tr = ClipboardDragStrings(
        dropped: "Bırakıldı",
        dropHint: "Geçmişe eklemek için bırakın",
        dragHint: "Bu öğeyi başka bir uygulamaya taşımak için sürükleyin"
    )

    static let ru = ClipboardDragStrings(
        dropped: "Перетащено",
        dropHint: "Отпустите, чтобы добавить в историю",
        dragHint: "Перетащите, чтобы поместить клип в другое приложение"
    )

    static let es = ClipboardDragStrings(
        dropped: "Soltado",
        dropHint: "Suelta para añadir al historial",
        dragHint: "Arrastra para colocar este elemento en otra app"
    )

    static let sk = ClipboardDragStrings(
        dropped: "Presunuté",
        dropHint: "Pustite a pridajte do histórie",
        dragHint: "Presuňte a vložte túto položku do inej aplikácie"
    )

    static let de = ClipboardDragStrings(
        dropped: "Abgelegt",
        dropHint: "Zum Hinzufügen zum Verlauf ablegen",
        dragHint: "Ziehen, um diesen Eintrag in eine andere App zu legen"
    )

    static let fr = ClipboardDragStrings(
        dropped: "Déposé",
        dropHint: "Déposez pour ajouter à l’historique",
        dragHint: "Faites glisser pour placer ce clip dans une autre app"
    )

    static let it = ClipboardDragStrings(
        dropped: "Rilasciato",
        dropHint: "Rilascia per aggiungere alla cronologia",
        dragHint: "Trascina per inserire questo elemento in un’altra app"
    )

    static let ja = ClipboardDragStrings(
        dropped: "ドロップ",
        dropHint: "ドロップして履歴に追加",
        dragHint: "ドラッグして別のアプリに入れる"
    )

    static let ko = ClipboardDragStrings(
        dropped: "드롭됨",
        dropHint: "여기에 놓아 기록에 추가",
        dragHint: "끌어서 다른 앱에 넣기"
    )

    static let uk = ClipboardDragStrings(
        dropped: "Перетягнуто",
        dropHint: "Відпустіть, щоб додати до історії",
        dragHint: "Перетягніть, щоб помістити кліп в іншу програму"
    )

    static let zhHans = ClipboardDragStrings(
        dropped: "拖入",
        dropHint: "拖放以添加到历史记录",
        dragHint: "拖动以将此项目放入其他 App"
    )

    static let zhTW = ClipboardDragStrings(
        dropped: "拖放",
        dropHint: "拖放以加入剪貼簿記錄",
        dragHint: "拖移以將此項目放入其他 App"
    )

    static let zhHK = ClipboardDragStrings(
        dropped: "拖入",
        dropHint: "拖放以加入剪貼簿紀錄",
        dragHint: "拖曳以將此項目放入其他 App"
    )
}
