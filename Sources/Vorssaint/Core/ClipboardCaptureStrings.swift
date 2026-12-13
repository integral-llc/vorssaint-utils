// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Clipboard history's capture: formatting, words inside images and Vorssaint
/// screenshots.
struct ClipboardCaptureStrings {
    /// The ⌥ paste, offered in a formatted clip's menu.
    let pasteAsPlainText: String
    /// The preview's switch between a formatted clip's look and its text.
    let showPlainText: String
    let showFormatted: String
    /// A QR code in an image clip that holds a web link.
    let openLink: String
    /// Kind label of a capture added from Vorssaint's screenshot tool.
    let screenshot: String
    /// Settings rows for capture.
    let settingsKeepFormatting: String
    let settingsReadImageText: String
    let settingsAddScreenshots: String
}

extension FeatureStrings {
    static func clipboardCapture(_ language: AppLanguage) -> ClipboardCaptureStrings {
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

extension ClipboardCaptureStrings {
    static let enUS = ClipboardCaptureStrings(
        pasteAsPlainText: "Paste as Plain Text",
        showPlainText: "Show Plain Text",
        showFormatted: "Show Formatting",
        openLink: "Open Link",
        screenshot: "Screenshot",
        settingsKeepFormatting: "Keep text formatting",
        settingsReadImageText: "Find text and QR codes in images",
        settingsAddScreenshots: "Add Vorssaint screenshots saved to files"
    )

    static let nl = ClipboardCaptureStrings(
        pasteAsPlainText: "Plak als platte tekst",
        showPlainText: "Toon platte tekst",
        showFormatted: "Toon opmaak",
        openLink: "Open link",
        screenshot: "Schermafbeelding",
        settingsKeepFormatting: "Behoud tekstopmaak",
        settingsReadImageText: "Zoek tekst en QR-codes in afbeeldingen",
        settingsAddScreenshots: "Voeg schermafbeeldingen toe die Vorssaint als bestand bewaart"
    )

    static let ca = ClipboardCaptureStrings(
        pasteAsPlainText: "Enganxa com a text sense format",
        showPlainText: "Mostra el text sense format",
        showFormatted: "Mostra el format",
        openLink: "Obre l’enllaç",
        screenshot: "Captura de pantalla",
        settingsKeepFormatting: "Conserva el format del text",
        settingsReadImageText: "Troba text i codis QR a les imatges",
        settingsAddScreenshots: "Afegeix les captures que el Vorssaint desa com a fitxers"
    )

    static let cs = ClipboardCaptureStrings(
        pasteAsPlainText: "Vložit jako prostý text",
        showPlainText: "Zobrazit prostý text",
        showFormatted: "Zobrazit formátování",
        openLink: "Otevřít odkaz",
        screenshot: "Snímek obrazovky",
        settingsKeepFormatting: "Zachovat formátování textu",
        settingsReadImageText: "Vyhledávat v obrázcích text a QR kódy",
        settingsAddScreenshots: "Přidávat snímky obrazovky, které Vorssaint ukládá do souborů"
    )

    static let ptBR = ClipboardCaptureStrings(
        pasteAsPlainText: "Colar como texto simples",
        showPlainText: "Mostrar texto simples",
        showFormatted: "Mostrar formatação",
        openLink: "Abrir link",
        screenshot: "Captura de tela",
        settingsKeepFormatting: "Manter a formatação do texto",
        settingsReadImageText: "Encontrar texto e códigos QR em imagens",
        settingsAddScreenshots: "Adicionar capturas do Vorssaint salvas em arquivos"
    )

    static let tr = ClipboardCaptureStrings(
        pasteAsPlainText: "Düz Metin Olarak Yapıştır",
        showPlainText: "Düz Metni Göster",
        showFormatted: "Biçimlendirmeyi Göster",
        openLink: "Bağlantıyı Aç",
        screenshot: "Ekran Görüntüsü",
        settingsKeepFormatting: "Metin biçimlendirmesini koru",
        settingsReadImageText: "Görsellerdeki metni ve QR kodlarını bul",
        settingsAddScreenshots: "Dosyaya kaydedilen Vorssaint ekran görüntülerini ekle"
    )

    static let ru = ClipboardCaptureStrings(
        pasteAsPlainText: "Вставить как обычный текст",
        showPlainText: "Показать обычный текст",
        showFormatted: "Показать форматирование",
        openLink: "Открыть ссылку",
        screenshot: "Снимок экрана",
        settingsKeepFormatting: "Сохранять форматирование текста",
        settingsReadImageText: "Находить текст и QR-коды на изображениях",
        settingsAddScreenshots: "Добавлять снимки Vorssaint, сохранённые в файлы"
    )

    static let es = ClipboardCaptureStrings(
        pasteAsPlainText: "Pegar como texto sin formato",
        showPlainText: "Mostrar texto sin formato",
        showFormatted: "Mostrar formato",
        openLink: "Abrir enlace",
        screenshot: "Captura de pantalla",
        settingsKeepFormatting: "Conservar el formato del texto",
        settingsReadImageText: "Buscar texto y códigos QR en imágenes",
        settingsAddScreenshots: "Añadir capturas de Vorssaint guardadas en archivos"
    )

    static let sk = ClipboardCaptureStrings(
        pasteAsPlainText: "Vložiť ako obyčajný text",
        showPlainText: "Zobraziť obyčajný text",
        showFormatted: "Zobraziť formátovanie",
        openLink: "Otvoriť odkaz",
        screenshot: "Snímka obrazovky",
        settingsKeepFormatting: "Zachovať formátovanie textu",
        settingsReadImageText: "Hľadať text a QR kódy v obrázkoch",
        settingsAddScreenshots: "Pridávať snímky Vorssaint uložené do súborov"
    )

    static let de = ClipboardCaptureStrings(
        pasteAsPlainText: "Als reinen Text einsetzen",
        showPlainText: "Reinen Text zeigen",
        showFormatted: "Formatierung zeigen",
        openLink: "Link öffnen",
        screenshot: "Bildschirmfoto",
        settingsKeepFormatting: "Textformatierung behalten",
        settingsReadImageText: "Text und QR-Codes in Bildern finden",
        settingsAddScreenshots: "In Dateien gesicherte Vorssaint-Bildschirmfotos hinzufügen"
    )

    static let fr = ClipboardCaptureStrings(
        pasteAsPlainText: "Coller en texte brut",
        showPlainText: "Afficher le texte brut",
        showFormatted: "Afficher la mise en forme",
        openLink: "Ouvrir le lien",
        screenshot: "Capture d’écran",
        settingsKeepFormatting: "Conserver la mise en forme du texte",
        settingsReadImageText: "Trouver le texte et les codes QR dans les images",
        settingsAddScreenshots: "Ajouter les captures Vorssaint enregistrées dans des fichiers"
    )

    static let it = ClipboardCaptureStrings(
        pasteAsPlainText: "Incolla come testo semplice",
        showPlainText: "Mostra testo semplice",
        showFormatted: "Mostra formattazione",
        openLink: "Apri link",
        screenshot: "Istantanea schermo",
        settingsKeepFormatting: "Mantieni la formattazione del testo",
        settingsReadImageText: "Trova testo e codici QR nelle immagini",
        settingsAddScreenshots: "Aggiungi le istantanee di Vorssaint salvate su file"
    )

    static let ja = ClipboardCaptureStrings(
        pasteAsPlainText: "プレーンテキストとしてペースト",
        showPlainText: "プレーンテキストを表示",
        showFormatted: "書式を表示",
        openLink: "リンクを開く",
        screenshot: "スクリーンショット",
        settingsKeepFormatting: "テキストの書式を保持",
        settingsReadImageText: "画像内のテキストとQRコードを検出",
        settingsAddScreenshots: "ファイルに保存したVorssaintのスクリーンショットを追加"
    )

    static let ko = ClipboardCaptureStrings(
        pasteAsPlainText: "일반 텍스트로 붙여넣기",
        showPlainText: "일반 텍스트 보기",
        showFormatted: "서식 보기",
        openLink: "링크 열기",
        screenshot: "스크린샷",
        settingsKeepFormatting: "텍스트 서식 유지",
        settingsReadImageText: "이미지에서 텍스트와 QR 코드 찾기",
        settingsAddScreenshots: "파일로 저장한 Vorssaint 스크린샷 추가"
    )

    static let uk = ClipboardCaptureStrings(
        pasteAsPlainText: "Вставити як звичайний текст",
        showPlainText: "Показати звичайний текст",
        showFormatted: "Показати форматування",
        openLink: "Відкрити посилання",
        screenshot: "Знімок екрана",
        settingsKeepFormatting: "Зберігати форматування тексту",
        settingsReadImageText: "Шукати текст і QR-коди на зображеннях",
        settingsAddScreenshots: "Додавати знімки Vorssaint, збережені у файли"
    )

    static let zhHans = ClipboardCaptureStrings(
        pasteAsPlainText: "粘贴为纯文本",
        showPlainText: "显示纯文本",
        showFormatted: "显示格式",
        openLink: "打开链接",
        screenshot: "截屏",
        settingsKeepFormatting: "保留文本格式",
        settingsReadImageText: "查找图像中的文本和二维码",
        settingsAddScreenshots: "添加存储为文件的 Vorssaint 截屏"
    )

    static let zhTW = ClipboardCaptureStrings(
        pasteAsPlainText: "貼上為純文字",
        showPlainText: "顯示純文字",
        showFormatted: "顯示格式",
        openLink: "打開連結",
        screenshot: "截圖",
        settingsKeepFormatting: "保留文字格式",
        settingsReadImageText: "尋找影像中的文字和 QR 碼",
        settingsAddScreenshots: "加入儲存為檔案的 Vorssaint 截圖"
    )

    static let zhHK = ClipboardCaptureStrings(
        pasteAsPlainText: "貼上為純文字",
        showPlainText: "顯示純文字",
        showFormatted: "顯示格式",
        openLink: "打開連結",
        screenshot: "截圖",
        settingsKeepFormatting: "保留文字格式",
        settingsReadImageText: "尋找影像中的文字和 QR 碼",
        settingsAddScreenshots: "加入儲存為檔案的 Vorssaint 截圖"
    )
}
