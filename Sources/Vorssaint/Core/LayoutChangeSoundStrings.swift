// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

struct LayoutChangeSoundStrings {
    let toggle: String
    let caption: String
}

extension FeatureStrings {
    static func layoutChangeSound(_ language: AppLanguage) -> LayoutChangeSoundStrings {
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
        caption: "Each layout plays its own sound, so you hear which one you switched to. Plays on the default output device at the main volume."
    )

    static let nl = LayoutChangeSoundStrings(
        toggle: "Speel een geluid af bij het wisselen van toetsenbordindeling",
        caption: "Elke indeling heeft een eigen geluid zodat je hoort welke je hebt gekozen. Het geluid speelt op het standaarduitvoerapparaat met het hoofdvolume."
    )

    static let ca = LayoutChangeSoundStrings(
        toggle: "Reprodueix un so en canviar de disposició",
        caption: "Cada disposició té un so propi perquè puguis sentir quina has triat. Es reprodueix al dispositiu de sortida per omissió amb el volum principal."
    )

    static let cs = LayoutChangeSoundStrings(
        toggle: "Přehrát zvuk při změně rozložení",
        caption: "Každé rozložení má vlastní zvuk, takže poznáte, na které jste přešli. Zvuk se přehraje na výchozím výstupu s hlavní hlasitostí."
    )

    static let ptBR = LayoutChangeSoundStrings(
        toggle: "Tocar um som ao mudar o layout",
        caption: "Cada layout toca seu próprio som, para você ouvir para qual trocou. Toca no dispositivo de saída padrão, no volume principal."
    )

    static let tr = LayoutChangeSoundStrings(
        toggle: "Düzen değişince ses çal",
        caption: "Her düzen kendi sesini çalar, böylece hangisine geçtiğinizi duyarsınız. Varsayılan çıkış aygıtında ana ses düzeyinde çalar."
    )

    static let ru = LayoutChangeSoundStrings(
        toggle: "Звук при смене раскладки",
        caption: "У каждой раскладки свой звук, так что на слух понятно, на какую вы переключились. Звучит через устройство вывода по умолчанию на основной громкости."
    )

    static let es = LayoutChangeSoundStrings(
        toggle: "Reproducir un sonido al cambiar la distribución",
        caption: "Cada distribución tiene su propio sonido, así sabes de oído a cuál cambiaste. Suena en el dispositivo de salida predeterminado, al volumen principal."
    )

    static let sk = LayoutChangeSoundStrings(
        toggle: "Prehrať zvuk pri zmene rozloženia",
        caption: "Každé rozloženie má vlastný zvuk, takže počujete, na ktoré ste prepli. Zaznie na predvolenom výstupnom zariadení pri hlavnej hlasitosti."
    )

    static let de = LayoutChangeSoundStrings(
        toggle: "Ton beim Wechsel der Belegung",
        caption: "Jede Belegung hat ihren eigenen Ton, so hörst du, zu welcher du gewechselt hast. Spielt über das Standardausgabegerät mit der Hauptlautstärke."
    )

    static let fr = LayoutChangeSoundStrings(
        toggle: "Jouer un son au changement de disposition",
        caption: "Chaque disposition a son propre son, pour entendre vers laquelle vous avez basculé. Joué sur la sortie audio par défaut, au volume principal."
    )

    static let it = LayoutChangeSoundStrings(
        toggle: "Riproduci un suono al cambio di layout",
        caption: "Ogni layout ha il suo suono, così senti a quale sei passato. Suona sul dispositivo di uscita predefinito al volume principale."
    )

    static let ja = LayoutChangeSoundStrings(
        toggle: "入力ソースの切り替え時にサウンドを再生",
        caption: "入力ソースごとに別のサウンドが鳴るので、どれに切り替えたか耳でわかります。デフォルトの出力装置からメイン音量で再生します。"
    )

    static let ko = LayoutChangeSoundStrings(
        toggle: "레이아웃이 바뀔 때 소리 재생",
        caption: "레이아웃마다 다른 소리가 나서 어느 레이아웃으로 바뀌었는지 귀로 알 수 있습니다. 기본 출력 기기에서 주 음량으로 재생됩니다."
    )

    static let zhHans = LayoutChangeSoundStrings(
        toggle: "切换键盘布局时播放声音",
        caption: "每种布局都有自己的声音，一听就知道切换到了哪一种。以主音量在默认输出设备上播放。"
    )

    static let zhTW = LayoutChangeSoundStrings(
        toggle: "切換鍵盤配置時播放聲音",
        caption: "每種配置都有自己的聲音，一聽就知道切換到哪一種。以主音量在預設輸出裝置上播放。"
    )

    static let zhHK = LayoutChangeSoundStrings(
        toggle: "切換鍵盤配置時播放聲音",
        caption: "每種配置都有自己的聲音，一聽就知道切換到哪一種。以主音量在預設輸出裝置上播放。"
    )

    static let uk = LayoutChangeSoundStrings(
        toggle: "Звук під час зміни розкладки",
        caption: "Кожна розкладка має свій звук, тож на слух зрозуміло, на яку ви перемкнулися. Звучить через пристрій виводу за замовчуванням на основній гучності."
    )
}
