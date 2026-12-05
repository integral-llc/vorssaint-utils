// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

struct LayoutChangeSoundStrings {
    let toggle: String
    let caption: String
    let pickerLabel: String
    let unavailable: String
}

extension FeatureStrings {
    static func layoutChangeSound(_ language: AppLanguage) -> LayoutChangeSoundStrings {
        switch language {
        case .enUS: return .enUS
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
        case .zhHans: return .zhHans
        case .zhTW: return .zhTW
        case .zhHK: return .zhHK
        case .uk: return .uk
        }
    }
}

extension LayoutChangeSoundStrings {
    static let enUS = LayoutChangeSoundStrings(
        toggle: "Play a sound when the layout changes",
        caption: "Plays on the default output device at the main volume, whether you switch by hand, with a shortcut or a correction switches for you.",
        pickerLabel: "Sound",
        unavailable: "Sound unavailable"
    )

    static let ptBR = LayoutChangeSoundStrings(
        toggle: "Tocar um som ao mudar o layout",
        caption: "Toca no dispositivo de saída padrão, no volume principal, seja a troca feita à mão, por atalho ou por uma correção.",
        pickerLabel: "Som",
        unavailable: "Som indisponível"
    )

    static let tr = LayoutChangeSoundStrings(
        toggle: "Düzen değişince ses çal",
        caption: "Elle, kısayolla ya da bir düzeltmeyle değişsin, varsayılan çıkış aygıtında ana ses düzeyinde çalar.",
        pickerLabel: "Ses",
        unavailable: "Ses kullanılamıyor"
    )

    static let ru = LayoutChangeSoundStrings(
        toggle: "Звук при смене раскладки",
        caption: "Звучит через устройство вывода по умолчанию на основной громкости, как бы раскладка ни сменилась: вручную, сочетанием клавиш или исправлением.",
        pickerLabel: "Звук",
        unavailable: "Звук недоступен"
    )

    static let es = LayoutChangeSoundStrings(
        toggle: "Reproducir un sonido al cambiar la distribución",
        caption: "Suena en el dispositivo de salida predeterminado, al volumen principal, tanto si cambias a mano como con un atajo o por una corrección.",
        pickerLabel: "Sonido",
        unavailable: "Sonido no disponible"
    )

    static let sk = LayoutChangeSoundStrings(
        toggle: "Prehrať zvuk pri zmene rozloženia",
        caption: "Zaznie na predvolenom výstupnom zariadení pri hlavnej hlasitosti, či rozloženie zmeníte ručne, skratkou, alebo ho zmení oprava.",
        pickerLabel: "Zvuk",
        unavailable: "Zvuk nie je k dispozícii"
    )

    static let de = LayoutChangeSoundStrings(
        toggle: "Ton beim Wechsel der Belegung",
        caption: "Spielt über das Standardausgabegerät mit der Hauptlautstärke, ob du von Hand, per Kurzbefehl oder durch eine Korrektur wechselst.",
        pickerLabel: "Ton",
        unavailable: "Ton nicht verfügbar"
    )

    static let fr = LayoutChangeSoundStrings(
        toggle: "Jouer un son au changement de disposition",
        caption: "Joué sur la sortie audio par défaut, au volume principal, que vous changiez à la main, par un raccourci ou qu’une correction change pour vous.",
        pickerLabel: "Son",
        unavailable: "Son indisponible"
    )

    static let it = LayoutChangeSoundStrings(
        toggle: "Riproduci un suono al cambio di layout",
        caption: "Suona sul dispositivo di uscita predefinito al volume principale, sia che cambi a mano, con una scorciatoia o tramite una correzione.",
        pickerLabel: "Suono",
        unavailable: "Suono non disponibile"
    )

    static let ja = LayoutChangeSoundStrings(
        toggle: "入力ソースの切り替え時にサウンドを再生",
        caption: "手動、ショートカット、修正のどれで切り替わっても、デフォルトの出力装置からメイン音量で再生します。",
        pickerLabel: "サウンド",
        unavailable: "利用できないサウンド"
    )

    static let ko = LayoutChangeSoundStrings(
        toggle: "레이아웃이 바뀔 때 소리 재생",
        caption: "직접, 단축키로 또는 교정으로 바뀌어도 기본 출력 기기에서 주 음량으로 재생됩니다.",
        pickerLabel: "소리",
        unavailable: "사용할 수 없는 소리"
    )

    static let zhHans = LayoutChangeSoundStrings(
        toggle: "切换键盘布局时播放声音",
        caption: "无论是手动、用快捷键还是由纠正切换，都会以主音量在默认输出设备上播放。",
        pickerLabel: "声音",
        unavailable: "声音不可用"
    )

    static let zhTW = LayoutChangeSoundStrings(
        toggle: "切換鍵盤配置時播放聲音",
        caption: "無論是手動、用快速鍵或由修正切換，都會以主音量在預設輸出裝置上播放。",
        pickerLabel: "聲音",
        unavailable: "聲音無法使用"
    )

    static let zhHK = LayoutChangeSoundStrings(
        toggle: "切換鍵盤配置時播放聲音",
        caption: "無論是手動、用快速鍵或由修正切換，都會以主音量在預設輸出裝置上播放。",
        pickerLabel: "聲音",
        unavailable: "聲音無法使用"
    )

    static let uk = LayoutChangeSoundStrings(
        toggle: "Звук під час зміни розкладки",
        caption: "Звучить через пристрій виводу за замовчуванням на основній гучності, хоч би як змінилася розкладка: вручну, сполученням клавіш чи виправленням.",
        pickerLabel: "Звук",
        unavailable: "Звук недоступний"
    )
}
