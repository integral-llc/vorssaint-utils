// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Clipboard history's paste queue: several clips pasted one after another
/// with a single shortcut.
struct ClipboardPasteQueueStrings {
    /// The action offered on a multi-selection.
    let pasteAsQueue: String
    /// The progress after each paste: position, then total.
    let counterFormat: String
    /// Names the counter on the island.
    let queueTitle: String
    let queueEnded: String
    /// The Settings row for the Paste Next shortcut and what it does.
    let settingsPasteNext: String
    let settingsPasteNextCaption: String

    func counter(position: Int, total: Int) -> String {
        String(format: counterFormat, position, total)
    }
}

extension FeatureStrings {
    static func clipboardPasteQueue(_ language: AppLanguage) -> ClipboardPasteQueueStrings {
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

extension ClipboardPasteQueueStrings {
    static let enUS = ClipboardPasteQueueStrings(
        pasteAsQueue: "Paste as Queue",
        counterFormat: "%d of %d",
        queueTitle: "Paste queue",
        queueEnded: "Paste queue ended",
        settingsPasteNext: "Paste Next shortcut",
        settingsPasteNextCaption: "Pastes the next clip of a paste queue. It is active only while a queue is running."
    )

    static let nl = ClipboardPasteQueueStrings(
        pasteAsQueue: "Plak als wachtrij",
        counterFormat: "%d van %d",
        queueTitle: "Plakwachtrij",
        queueEnded: "Plakwachtrij beëindigd",
        settingsPasteNext: "Sneltoets voor ‘Plak volgende’",
        settingsPasteNextCaption: "Plakt het volgende fragment uit de wachtrij. Alleen actief als er een plakwachtrij loopt."
    )

    static let ca = ClipboardPasteQueueStrings(
        pasteAsQueue: "Enganxa com a cua",
        counterFormat: "%d de %d",
        queueTitle: "Cua d’enganxament",
        queueEnded: "La cua d’enganxament ha acabat",
        settingsPasteNext: "Drecera per enganxar el següent",
        settingsPasteNextCaption: "Enganxa el retall següent de la cua. Només està activa mentre hi ha una cua en curs."
    )

    static let cs = ClipboardPasteQueueStrings(
        pasteAsQueue: "Vložit jako frontu",
        counterFormat: "%d z %d",
        queueTitle: "Fronta vkládání",
        queueEnded: "Fronta vkládání skončila",
        settingsPasteNext: "Zkratka pro vložení další položky",
        settingsPasteNextCaption: "Vloží další položku z fronty. Funguje jen po dobu, kdy je fronta aktivní."
    )

    static let ptBR = ClipboardPasteQueueStrings(
        pasteAsQueue: "Colar como fila",
        counterFormat: "%d de %d",
        queueTitle: "Fila de colagem",
        queueEnded: "Fila de colagem encerrada",
        settingsPasteNext: "Atalho Colar próximo",
        settingsPasteNextCaption: "Cola o próximo item da fila. Fica ativo apenas enquanto uma fila está em andamento."
    )

    static let tr = ClipboardPasteQueueStrings(
        pasteAsQueue: "Sıra Olarak Yapıştır",
        counterFormat: "%d / %d",
        queueTitle: "Yapıştırma sırası",
        queueEnded: "Yapıştırma sırası bitti",
        settingsPasteNext: "Sonrakini Yapıştır kısayolu",
        settingsPasteNextCaption: "Yapıştırma sırasındaki bir sonraki öğeyi yapıştırır. Yalnızca bir sıra çalışırken etkindir."
    )

    static let ru = ClipboardPasteQueueStrings(
        pasteAsQueue: "Вставить по очереди",
        counterFormat: "%d из %d",
        queueTitle: "Очередь вставки",
        queueEnded: "Очередь вставки завершена",
        settingsPasteNext: "Сочетание «Вставить следующий»",
        settingsPasteNextCaption: "Вставляет следующий элемент очереди. Работает только пока очередь запущена."
    )

    static let es = ClipboardPasteQueueStrings(
        pasteAsQueue: "Pegar como cola",
        counterFormat: "%d de %d",
        queueTitle: "Cola de pegado",
        queueEnded: "Cola de pegado terminada",
        settingsPasteNext: "Atajo Pegar siguiente",
        settingsPasteNextCaption: "Pega el siguiente elemento de la cola. Solo está activo mientras hay una cola en curso."
    )

    static let sk = ClipboardPasteQueueStrings(
        pasteAsQueue: "Prilepiť ako rad",
        counterFormat: "%d z %d",
        queueTitle: "Rad vkladania",
        queueEnded: "Rad vkladania skončil",
        settingsPasteNext: "Skratka Prilepiť ďalšie",
        settingsPasteNextCaption: "Prilepí ďalšiu položku radu. Je aktívna iba počas behu radu."
    )

    static let de = ClipboardPasteQueueStrings(
        pasteAsQueue: "Als Warteschlange einfügen",
        counterFormat: "%d von %d",
        queueTitle: "Einfüge-Warteschlange",
        queueEnded: "Einfüge-Warteschlange beendet",
        settingsPasteNext: "Kurzbefehl „Nächstes einfügen“",
        settingsPasteNextCaption: "Fügt den nächsten Eintrag der Warteschlange ein. Nur aktiv, solange eine Warteschlange läuft."
    )

    static let fr = ClipboardPasteQueueStrings(
        pasteAsQueue: "Coller en file d’attente",
        counterFormat: "%d sur %d",
        queueTitle: "File de collage",
        queueEnded: "File de collage terminée",
        settingsPasteNext: "Raccourci Coller le suivant",
        settingsPasteNextCaption: "Colle l’élément suivant de la file. Actif uniquement pendant qu’une file est en cours."
    )

    static let it = ClipboardPasteQueueStrings(
        pasteAsQueue: "Incolla come coda",
        counterFormat: "%d di %d",
        queueTitle: "Coda di incollaggio",
        queueEnded: "Coda di incollaggio terminata",
        settingsPasteNext: "Scorciatoia Incolla successivo",
        settingsPasteNextCaption: "Incolla l’elemento successivo della coda. È attiva solo mentre una coda è in corso."
    )

    static let ja = ClipboardPasteQueueStrings(
        pasteAsQueue: "キューとして貼り付け",
        counterFormat: "%d / %d",
        queueTitle: "貼り付けキュー",
        queueEnded: "貼り付けキューを終了しました",
        settingsPasteNext: "次を貼り付けのショートカット",
        settingsPasteNextCaption: "キューの次の項目を貼り付けます。キューの実行中のみ有効です。"
    )

    static let ko = ClipboardPasteQueueStrings(
        pasteAsQueue: "대기열로 붙여넣기",
        counterFormat: "%d / %d",
        queueTitle: "붙여넣기 대기열",
        queueEnded: "붙여넣기 대기열이 종료되었습니다",
        settingsPasteNext: "다음 붙여넣기 단축키",
        settingsPasteNextCaption: "대기열의 다음 항목을 붙여넣습니다. 대기열이 실행 중일 때만 활성화됩니다."
    )

    static let uk = ClipboardPasteQueueStrings(
        pasteAsQueue: "Вставити по черзі",
        counterFormat: "%d з %d",
        queueTitle: "Черга вставки",
        queueEnded: "Чергу вставки завершено",
        settingsPasteNext: "Скорочення «Вставити наступне»",
        settingsPasteNextCaption: "Вставляє наступний елемент черги. Працює лише поки черга запущена."
    )

    static let zhHans = ClipboardPasteQueueStrings(
        pasteAsQueue: "作为队列粘贴",
        counterFormat: "第 %d 项，共 %d 项",
        queueTitle: "粘贴队列",
        queueEnded: "粘贴队列已结束",
        settingsPasteNext: "粘贴下一项快捷键",
        settingsPasteNextCaption: "粘贴队列中的下一项。仅在队列运行期间有效。"
    )

    static let zhTW = ClipboardPasteQueueStrings(
        pasteAsQueue: "以佇列貼上",
        counterFormat: "第 %d 項，共 %d 項",
        queueTitle: "貼上佇列",
        queueEnded: "貼上佇列已結束",
        settingsPasteNext: "貼上下一項快速鍵",
        settingsPasteNextCaption: "貼上佇列中的下一項。僅在佇列執行期間有效。"
    )

    static let zhHK = ClipboardPasteQueueStrings(
        pasteAsQueue: "以佇列貼上",
        counterFormat: "第 %d 項，共 %d 項",
        queueTitle: "貼上佇列",
        queueEnded: "貼上佇列已結束",
        settingsPasteNext: "貼上下一項快捷鍵",
        settingsPasteNextCaption: "貼上佇列中的下一項。只在佇列執行期間有效。"
    )
}
