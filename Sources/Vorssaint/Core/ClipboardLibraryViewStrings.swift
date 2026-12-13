// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The history list window's library: its sidebar, sort menu and density.
struct ClipboardLibraryViewStrings {
    let showSidebar: String
    let hideSidebar: String
    let types: String
    let allClips: String
    let text: String
    let richText: String
    let links: String
    let images: String
    let files: String
    let colors: String
    let apps: String
    let sortBy: String
    let sortRecent: String
    let sortFirstCopied: String
    let sortMostUsed: String
    let sortTitle: String
    /// The list window's rows or grid choice.
    let density: String
    let rows: String
    let grid: String
    /// Settings rows for the list window's library.
    let settingsSidebar: String
    let settingsDensity: String
    let settingsSort: String

    func categoryName(_ category: ClipboardLibraryCategory) -> String {
        switch category {
        case .text: return text
        case .richText: return richText
        case .link: return links
        case .color: return colors
        case .image: return images
        case .file: return files
        }
    }

    func sortName(_ sort: ClipboardLibrarySort) -> String {
        switch sort {
        case .recent: return sortRecent
        case .firstCopied: return sortFirstCopied
        case .mostUsed: return sortMostUsed
        case .title: return sortTitle
        }
    }

    func densityName(_ density: ClipboardLibraryDensity) -> String {
        density == .rows ? rows : grid
    }
}

extension FeatureStrings {
    static func clipboardLibraryView(_ language: AppLanguage) -> ClipboardLibraryViewStrings {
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

extension ClipboardLibraryViewStrings {
    static let enUS = ClipboardLibraryViewStrings(
        showSidebar: "Show Sidebar", hideSidebar: "Hide Sidebar", types: "Types", allClips: "All Clips",
        text: "Text", richText: "Rich Text", links: "Links", images: "Images", files: "Files", colors: "Colors", apps: "Apps",
        sortBy: "Sort By", sortRecent: "Recently Copied", sortFirstCopied: "First Copied",
        sortMostUsed: "Most Used", sortTitle: "Title A-Z", density: "Density", rows: "Rows", grid: "Grid",
        settingsSidebar: "Show sidebar in list view", settingsDensity: "List view density",
        settingsSort: "Sort list view by"
    )

    static let nl = ClipboardLibraryViewStrings(
        showSidebar: "Toon navigatiekolom", hideSidebar: "Verberg navigatiekolom", types: "Typen", allClips: "Alle fragmenten",
        text: "Tekst", richText: "Opgemaakte tekst", links: "Links", images: "Afbeeldingen", files: "Bestanden", colors: "Kleuren", apps: "Apps",
        sortBy: "Sorteer op", sortRecent: "Recent gekopieerd", sortFirstCopied: "Eerst gekopieerd",
        sortMostUsed: "Meest gebruikt", sortTitle: "Titel A-Z", density: "Weergave", rows: "Rijen", grid: "Raster",
        settingsSidebar: "Toon navigatiekolom in lijstweergave", settingsDensity: "Dichtheid lijstweergave",
        settingsSort: "Sorteer lijstweergave op"
    )

    static let ca = ClipboardLibraryViewStrings(
        showSidebar: "Mostra la barra lateral", hideSidebar: "Amaga la barra lateral", types: "Tipus", allClips: "Tots els retalls",
        text: "Text", richText: "Text amb format", links: "Enllaços", images: "Imatges", files: "Fitxers", colors: "Colors", apps: "Aplicacions",
        sortBy: "Ordena per", sortRecent: "Copiats recentment", sortFirstCopied: "Primera còpia",
        sortMostUsed: "Més utilitzats", sortTitle: "Títol A-Z", density: "Densitat", rows: "Files", grid: "Graella",
        settingsSidebar: "Mostra la barra lateral a la vista de llista", settingsDensity: "Densitat de la vista de llista",
        settingsSort: "Ordena la vista de llista per"
    )

    static let cs = ClipboardLibraryViewStrings(
        showSidebar: "Zobrazit boční panel", hideSidebar: "Skrýt boční panel", types: "Typy", allClips: "Všechny položky",
        text: "Text", richText: "Formátovaný text", links: "Odkazy", images: "Obrázky", files: "Soubory", colors: "Barvy", apps: "Aplikace",
        sortBy: "Seřadit podle", sortRecent: "Naposledy zkopírované", sortFirstCopied: "První zkopírování",
        sortMostUsed: "Nejpoužívanější", sortTitle: "Název A–Z", density: "Hustota", rows: "Řádky", grid: "Mřížka",
        settingsSidebar: "Zobrazit boční panel v seznamu", settingsDensity: "Hustota seznamu",
        settingsSort: "Seřadit seznam podle"
    )

    static let ptBR = ClipboardLibraryViewStrings(
        showSidebar: "Mostrar barra lateral", hideSidebar: "Ocultar barra lateral", types: "Tipos",
        allClips: "Todos os itens", text: "Texto", richText: "Texto formatado", links: "Links", images: "Imagens", files: "Arquivos",
        colors: "Cores", apps: "Apps", sortBy: "Ordenar por", sortRecent: "Copiados recentemente",
        sortFirstCopied: "Primeira cópia", sortMostUsed: "Mais usados", sortTitle: "Título A-Z",
        density: "Densidade", rows: "Linhas", grid: "Grade", settingsSidebar: "Mostrar barra lateral na lista",
        settingsDensity: "Densidade da lista", settingsSort: "Ordenar a lista por"
    )

    static let tr = ClipboardLibraryViewStrings(
        showSidebar: "Kenar Çubuğunu Göster", hideSidebar: "Kenar Çubuğunu Gizle", types: "Türler",
        allClips: "Tüm Öğeler", text: "Metin", richText: "Biçimli Metin", links: "Bağlantılar", images: "Görseller", files: "Dosyalar",
        colors: "Renkler", apps: "Uygulamalar", sortBy: "Sırala", sortRecent: "Son Kopyalanan",
        sortFirstCopied: "İlk Kopyalanan", sortMostUsed: "En Çok Kullanılan", sortTitle: "Başlık A-Z",
        density: "Yoğunluk", rows: "Satırlar", grid: "Izgara",
        settingsSidebar: "Liste görünümünde kenar çubuğunu göster", settingsDensity: "Liste görünümü yoğunluğu",
        settingsSort: "Liste görünümünü sırala"
    )

    static let ru = ClipboardLibraryViewStrings(
        showSidebar: "Показать боковую панель", hideSidebar: "Скрыть боковую панель", types: "Типы",
        allClips: "Все записи", text: "Текст", richText: "Форматированный текст", links: "Ссылки", images: "Изображения", files: "Файлы",
        colors: "Цвета", apps: "Приложения", sortBy: "Сортировка", sortRecent: "Недавно скопированные",
        sortFirstCopied: "Первая копия", sortMostUsed: "Часто используемые", sortTitle: "Название А-Я",
        density: "Вид", rows: "Строки", grid: "Сетка", settingsSidebar: "Боковая панель в виде списка",
        settingsDensity: "Вид списка", settingsSort: "Сортировка списка"
    )

    static let es = ClipboardLibraryViewStrings(
        showSidebar: "Mostrar barra lateral", hideSidebar: "Ocultar barra lateral", types: "Tipos",
        allClips: "Todos los elementos", text: "Texto", richText: "Texto enriquecido", links: "Enlaces", images: "Imágenes", files: "Archivos",
        colors: "Colores", apps: "Apps", sortBy: "Ordenar por", sortRecent: "Copiados recientemente",
        sortFirstCopied: "Primera copia", sortMostUsed: "Más usados", sortTitle: "Título A-Z", density: "Densidad",
        rows: "Filas", grid: "Cuadrícula", settingsSidebar: "Mostrar barra lateral en la lista",
        settingsDensity: "Densidad de la lista", settingsSort: "Ordenar la lista por"
    )

    static let sk = ClipboardLibraryViewStrings(
        showSidebar: "Zobraziť bočný panel", hideSidebar: "Skryť bočný panel", types: "Typy",
        allClips: "Všetky položky", text: "Text", richText: "Formátovaný text", links: "Odkazy", images: "Obrázky", files: "Súbory",
        colors: "Farby", apps: "Aplikácie", sortBy: "Zoradiť podľa", sortRecent: "Naposledy skopírované",
        sortFirstCopied: "Prvé skopírovanie", sortMostUsed: "Najpoužívanejšie", sortTitle: "Názov A-Z",
        density: "Hustota", rows: "Riadky", grid: "Mriežka", settingsSidebar: "Zobraziť bočný panel v zozname",
        settingsDensity: "Hustota zoznamu", settingsSort: "Zoradiť zoznam podľa"
    )

    static let de = ClipboardLibraryViewStrings(
        showSidebar: "Seitenleiste einblenden", hideSidebar: "Seitenleiste ausblenden", types: "Typen",
        allClips: "Alle Einträge", text: "Text", richText: "Formatierter Text", links: "Links", images: "Bilder", files: "Dateien",
        colors: "Farben", apps: "Apps", sortBy: "Sortieren nach", sortRecent: "Zuletzt kopiert",
        sortFirstCopied: "Zuerst kopiert", sortMostUsed: "Am häufigsten genutzt", sortTitle: "Titel A-Z",
        density: "Darstellung", rows: "Zeilen", grid: "Raster",
        settingsSidebar: "Seitenleiste in der Listenansicht zeigen",
        settingsDensity: "Darstellung der Listenansicht", settingsSort: "Listenansicht sortieren nach"
    )

    static let fr = ClipboardLibraryViewStrings(
        showSidebar: "Afficher la barre latérale", hideSidebar: "Masquer la barre latérale", types: "Types",
        allClips: "Tous les éléments", text: "Texte", richText: "Texte formaté", links: "Liens", images: "Images", files: "Fichiers",
        colors: "Couleurs", apps: "Apps", sortBy: "Trier par", sortRecent: "Copiés récemment",
        sortFirstCopied: "Première copie", sortMostUsed: "Les plus utilisés", sortTitle: "Titre A-Z",
        density: "Densité", rows: "Lignes", grid: "Grille", settingsSidebar: "Afficher la barre latérale en liste",
        settingsDensity: "Densité de la liste", settingsSort: "Trier la liste par"
    )

    static let it = ClipboardLibraryViewStrings(
        showSidebar: "Mostra barra laterale", hideSidebar: "Nascondi barra laterale", types: "Tipi",
        allClips: "Tutti gli elementi", text: "Testo", richText: "Testo formattato", links: "Link", images: "Immagini", files: "File",
        colors: "Colori", apps: "App", sortBy: "Ordina per", sortRecent: "Copiati di recente",
        sortFirstCopied: "Prima copia", sortMostUsed: "Più usati", sortTitle: "Titolo A-Z", density: "Densità",
        rows: "Righe", grid: "Griglia", settingsSidebar: "Mostra la barra laterale nell’elenco",
        settingsDensity: "Densità dell’elenco", settingsSort: "Ordina l’elenco per"
    )

    static let ja = ClipboardLibraryViewStrings(
        showSidebar: "サイドバーを表示", hideSidebar: "サイドバーを非表示", types: "種類", allClips: "すべての項目", text: "テキスト", richText: "リッチテキスト",
        links: "リンク", images: "画像", files: "ファイル", colors: "カラー", apps: "App", sortBy: "並べ替え",
        sortRecent: "最近コピーした順", sortFirstCopied: "最初にコピーした順", sortMostUsed: "よく使う順", sortTitle: "タイトル順",
        density: "表示密度", rows: "行", grid: "グリッド", settingsSidebar: "リスト表示でサイドバーを表示", settingsDensity: "リスト表示の密度",
        settingsSort: "リスト表示の並べ替え"
    )

    static let ko = ClipboardLibraryViewStrings(
        showSidebar: "사이드바 보기", hideSidebar: "사이드바 숨기기", types: "유형", allClips: "모든 항목", text: "텍스트", richText: "서식 있는 텍스트", links: "링크",
        images: "이미지", files: "파일", colors: "색상", apps: "앱", sortBy: "정렬 기준", sortRecent: "최근 복사순",
        sortFirstCopied: "처음 복사순", sortMostUsed: "자주 사용순", sortTitle: "제목 A-Z", density: "밀도", rows: "행",
        grid: "격자", settingsSidebar: "목록 보기에서 사이드바 표시", settingsDensity: "목록 보기 밀도", settingsSort: "목록 보기 정렬 기준"
    )

    static let uk = ClipboardLibraryViewStrings(
        showSidebar: "Показати бічну панель", hideSidebar: "Сховати бічну панель", types: "Типи",
        allClips: "Усі записи", text: "Текст", richText: "Форматований текст", links: "Посилання", images: "Зображення", files: "Файли",
        colors: "Кольори", apps: "Програми", sortBy: "Сортування", sortRecent: "Нещодавно скопійовані",
        sortFirstCopied: "Перша копія", sortMostUsed: "Найчастіше вживані", sortTitle: "Назва А-Я",
        density: "Вигляд", rows: "Рядки", grid: "Сітка", settingsSidebar: "Бічна панель у вигляді списку",
        settingsDensity: "Вигляд списку", settingsSort: "Сортування списку"
    )

    static let zhHans = ClipboardLibraryViewStrings(
        showSidebar: "显示边栏", hideSidebar: "隐藏边栏", types: "类型", allClips: "所有项目", text: "文本", richText: "富文本", links: "链接",
        images: "图像", files: "文件", colors: "颜色", apps: "App", sortBy: "排序方式", sortRecent: "最近拷贝",
        sortFirstCopied: "最早拷贝", sortMostUsed: "最常使用", sortTitle: "标题 A-Z", density: "密度", rows: "行", grid: "网格",
        settingsSidebar: "在列表视图中显示边栏", settingsDensity: "列表视图密度", settingsSort: "列表视图排序方式"
    )

    static let zhTW = ClipboardLibraryViewStrings(
        showSidebar: "顯示側邊欄", hideSidebar: "隱藏側邊欄", types: "類型", allClips: "所有項目", text: "文字", richText: "格式化文字", links: "連結",
        images: "影像", files: "檔案", colors: "顏色", apps: "App", sortBy: "排序方式", sortRecent: "最近複製",
        sortFirstCopied: "最早複製", sortMostUsed: "最常使用", sortTitle: "標題 A-Z", density: "密度", rows: "列", grid: "格狀",
        settingsSidebar: "在列表顯示方式中顯示側邊欄", settingsDensity: "列表顯示密度", settingsSort: "列表排序方式"
    )

    static let zhHK = ClipboardLibraryViewStrings(
        showSidebar: "顯示側邊欄", hideSidebar: "隱藏側邊欄", types: "類型", allClips: "所有項目", text: "文字", richText: "格式化文字", links: "連結",
        images: "影像", files: "檔案", colors: "顏色", apps: "App", sortBy: "排序方式", sortRecent: "最近複製",
        sortFirstCopied: "最早複製", sortMostUsed: "最常使用", sortTitle: "標題 A-Z", density: "密度", rows: "行", grid: "格狀",
        settingsSidebar: "在列表顯示方式中顯示側邊欄", settingsDensity: "列表顯示密度", settingsSort: "列表排序方式"
    )
}
