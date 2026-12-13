// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Clip titles and tags in the clipboard history.
struct ClipboardLibraryStrings {
    let tags: String
    let newTag: String
    let newTagTitle: String
    let tagNamePlaceholder: String
    let create: String
    let editTags: String
    let rename: String
    let renameTagTitle: String
    let color: String
    /// The tag name the user typed.
    let tagNameTakenFormat: String
    let deleteTag: String
    /// The tag's name.
    let deleteTagTitleFormat: String
    let deleteTagMessage: String
    /// How many clips the item limit and retention period remove once the tag is gone.
    let deleteTagRemovesFormat: String
    /// A number, for a tag rebuilt from ids the library file no longer had.
    let recoveredTagFormat: String
    let addTitle: String
    let editTitle: String
    let titlePrompt: String
    /// The clip's tag names, comma separated.
    let tagsAccessibilityFormat: String
    let red: String
    let orange: String
    let yellow: String
    let green: String
    let teal: String
    let blue: String
    let purple: String
    let pink: String
    let gray: String

    func colorName(_ color: ClipboardTagColor) -> String {
        switch color {
        case .red: return red
        case .orange: return orange
        case .yellow: return yellow
        case .green: return green
        case .teal: return teal
        case .blue: return blue
        case .purple: return purple
        case .pink: return pink
        case .gray: return gray
        }
    }
}

extension FeatureStrings {
    static func clipboardLibrary(_ language: AppLanguage) -> ClipboardLibraryStrings {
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

extension ClipboardLibraryStrings {
    static let enUS = ClipboardLibraryStrings(
        tags: "Tags", newTag: "New Tag…", newTagTitle: "New Tag", tagNamePlaceholder: "Tag name",
        create: "Create", editTags: "Edit Tags", rename: "Rename…", renameTagTitle: "Rename Tag",
        color: "Color", tagNameTakenFormat: "A tag named “%@” already exists",
        deleteTag: "Delete Tag…", deleteTagTitleFormat: "Delete the tag “%@”?",
        deleteTagMessage: "Its clips stay in history and only lose this tag.",
        deleteTagRemovesFormat: "Clips that only this tag kept and that are past your history limit or retention period will be removed: %d.",
        recoveredTagFormat: "Recovered %d",
        addTitle: "Add Title…", editTitle: "Edit Title…", titlePrompt: "Title",
        tagsAccessibilityFormat: "Tags: %@",
        red: "Red", orange: "Orange", yellow: "Yellow", green: "Green", teal: "Teal",
        blue: "Blue", purple: "Purple", pink: "Pink", gray: "Gray"
    )

    static let nl = ClipboardLibraryStrings(
        tags: "Tags", newTag: "Nieuwe tag…", newTagTitle: "Nieuwe tag", tagNamePlaceholder: "Tagnaam",
        create: "Maak aan", editTags: "Wijzig tags", rename: "Wijzig naam…", renameTagTitle: "Wijzig tagnaam",
        color: "Kleur", tagNameTakenFormat: "Er bestaat al een tag met de naam ‘%@’",
        deleteTag: "Verwijder tag…", deleteTagTitleFormat: "De tag ‘%@’ verwijderen?",
        deleteTagMessage: "De fragmenten blijven in de geschiedenis en verliezen alleen deze tag.",
        deleteTagRemovesFormat: "Fragmenten die alleen door deze tag zijn bewaard en buiten de geschiedenislimiet of bewaartermijn vallen, worden verwijderd: %d.",
        recoveredTagFormat: "Hersteld %d",
        addTitle: "Voeg titel toe…", editTitle: "Wijzig titel…", titlePrompt: "Titel",
        tagsAccessibilityFormat: "Tags: %@",
        red: "Rood", orange: "Oranje", yellow: "Geel", green: "Groen", teal: "Blauwgroen",
        blue: "Blauw", purple: "Paars", pink: "Roze", gray: "Grijs"
    )

    static let ca = ClipboardLibraryStrings(
        tags: "Etiquetes", newTag: "Etiqueta nova…", newTagTitle: "Etiqueta nova", tagNamePlaceholder: "Nom de l’etiqueta",
        create: "Crea", editTags: "Edita les etiquetes", rename: "Canvia el nom…", renameTagTitle: "Canvia el nom de l’etiqueta",
        color: "Color", tagNameTakenFormat: "Ja hi ha una etiqueta amb el nom «%@»",
        deleteTag: "Elimina l’etiqueta…", deleteTagTitleFormat: "Vols eliminar l’etiqueta «%@»?",
        deleteTagMessage: "Els retalls es mantenen a l’historial i només perden aquesta etiqueta.",
        deleteTagRemovesFormat: "S’eliminaran els retalls que només es conservaven per aquesta etiqueta i que superen el límit o el termini de l’historial: %d.",
        recoveredTagFormat: "Recuperada %d",
        addTitle: "Afegeix un títol…", editTitle: "Edita el títol…", titlePrompt: "Títol",
        tagsAccessibilityFormat: "Etiquetes: %@",
        red: "Vermell", orange: "Taronja", yellow: "Groc", green: "Verd", teal: "Verd blavós",
        blue: "Blau", purple: "Porpra", pink: "Rosa", gray: "Gris"
    )

    static let cs = ClipboardLibraryStrings(
        tags: "Štítky", newTag: "Nový štítek…", newTagTitle: "Nový štítek", tagNamePlaceholder: "Název štítku",
        create: "Vytvořit", editTags: "Upravit štítky", rename: "Přejmenovat…", renameTagTitle: "Přejmenovat štítek",
        color: "Barva", tagNameTakenFormat: "Štítek s názvem „%@“ již existuje",
        deleteTag: "Smazat štítek…", deleteTagTitleFormat: "Smazat štítek „%@“?",
        deleteTagMessage: "Položky zůstanou v historii a přijdou pouze o tento štítek.",
        deleteTagRemovesFormat: "Počet položek uchovaných pouze díky tomuto štítku, které překročily limit nebo dobu uchování historie a budou odebrány: %d.",
        recoveredTagFormat: "Obnovený %d",
        addTitle: "Přidat název…", editTitle: "Upravit název…", titlePrompt: "Název",
        tagsAccessibilityFormat: "Štítky: %@",
        red: "Červená", orange: "Oranžová", yellow: "Žlutá", green: "Zelená", teal: "Modrozelená",
        blue: "Modrá", purple: "Fialová", pink: "Růžová", gray: "Šedá"
    )

    static let ptBR = ClipboardLibraryStrings(
        tags: "Etiquetas", newTag: "Nova etiqueta…", newTagTitle: "Nova etiqueta", tagNamePlaceholder: "Nome da etiqueta",
        create: "Criar", editTags: "Editar etiquetas", rename: "Renomear…", renameTagTitle: "Renomear etiqueta",
        color: "Cor", tagNameTakenFormat: "Já existe uma etiqueta chamada “%@”",
        deleteTag: "Apagar etiqueta…", deleteTagTitleFormat: "Apagar a etiqueta “%@”?",
        deleteTagMessage: "Os itens continuam no histórico e perdem apenas esta etiqueta.",
        deleteTagRemovesFormat: "Itens mantidos só por esta etiqueta e que passam do limite ou do prazo do histórico serão removidos: %d.",
        recoveredTagFormat: "Recuperada %d",
        addTitle: "Adicionar título…", editTitle: "Editar título…", titlePrompt: "Título",
        tagsAccessibilityFormat: "Etiquetas: %@",
        red: "Vermelho", orange: "Laranja", yellow: "Amarelo", green: "Verde", teal: "Azul-petróleo",
        blue: "Azul", purple: "Roxo", pink: "Rosa", gray: "Cinza"
    )

    static let tr = ClipboardLibraryStrings(
        tags: "Etiketler", newTag: "Yeni Etiket…", newTagTitle: "Yeni Etiket", tagNamePlaceholder: "Etiket adı",
        create: "Oluştur", editTags: "Etiketleri Düzenle", rename: "Yeniden Adlandır…", renameTagTitle: "Etiketi Yeniden Adlandır",
        color: "Renk", tagNameTakenFormat: "“%@” adında bir etiket zaten var",
        deleteTag: "Etiketi Sil…", deleteTagTitleFormat: "“%@” etiketi silinsin mi?",
        deleteTagMessage: "Öğeler geçmişte kalır, yalnızca bu etiketi kaybeder.",
        deleteTagRemovesFormat: "Yalnızca bu etiketin tuttuğu ve geçmiş sınırını ya da saklama süresini aşan öğeler kaldırılacak: %d.",
        recoveredTagFormat: "Kurtarılan %d",
        addTitle: "Başlık Ekle…", editTitle: "Başlığı Düzenle…", titlePrompt: "Başlık",
        tagsAccessibilityFormat: "Etiketler: %@",
        red: "Kırmızı", orange: "Turuncu", yellow: "Sarı", green: "Yeşil", teal: "Camgöbeği",
        blue: "Mavi", purple: "Mor", pink: "Pembe", gray: "Gri"
    )

    static let ru = ClipboardLibraryStrings(
        tags: "Теги", newTag: "Новый тег…", newTagTitle: "Новый тег", tagNamePlaceholder: "Название тега",
        create: "Создать", editTags: "Изменить теги", rename: "Переименовать…", renameTagTitle: "Переименовать тег",
        color: "Цвет", tagNameTakenFormat: "Тег «%@» уже существует",
        deleteTag: "Удалить тег…", deleteTagTitleFormat: "Удалить тег «%@»?",
        deleteTagMessage: "Записи останутся в истории и потеряют только этот тег.",
        deleteTagRemovesFormat: "Записи, которые держал только этот тег и которые выходят за лимит или срок хранения истории, будут удалены: %d.",
        recoveredTagFormat: "Восстановленный %d",
        addTitle: "Добавить заголовок…", editTitle: "Изменить заголовок…", titlePrompt: "Заголовок",
        tagsAccessibilityFormat: "Теги: %@",
        red: "Красный", orange: "Оранжевый", yellow: "Жёлтый", green: "Зелёный", teal: "Бирюзовый",
        blue: "Синий", purple: "Фиолетовый", pink: "Розовый", gray: "Серый"
    )

    static let es = ClipboardLibraryStrings(
        tags: "Etiquetas", newTag: "Nueva etiqueta…", newTagTitle: "Nueva etiqueta", tagNamePlaceholder: "Nombre de la etiqueta",
        create: "Crear", editTags: "Editar etiquetas", rename: "Renombrar…", renameTagTitle: "Renombrar etiqueta",
        color: "Color", tagNameTakenFormat: "Ya existe una etiqueta llamada «%@»",
        deleteTag: "Eliminar etiqueta…", deleteTagTitleFormat: "¿Eliminar la etiqueta «%@»?",
        deleteTagMessage: "Sus elementos siguen en el historial y solo pierden esta etiqueta.",
        deleteTagRemovesFormat: "Se eliminarán los elementos que solo conservaba esta etiqueta y que superan el límite o el plazo del historial: %d.",
        recoveredTagFormat: "Recuperada %d",
        addTitle: "Añadir título…", editTitle: "Editar título…", titlePrompt: "Título",
        tagsAccessibilityFormat: "Etiquetas: %@",
        red: "Rojo", orange: "Naranja", yellow: "Amarillo", green: "Verde", teal: "Verde azulado",
        blue: "Azul", purple: "Morado", pink: "Rosa", gray: "Gris"
    )

    static let sk = ClipboardLibraryStrings(
        tags: "Štítky", newTag: "Nový štítok…", newTagTitle: "Nový štítok", tagNamePlaceholder: "Názov štítka",
        create: "Vytvoriť", editTags: "Upraviť štítky", rename: "Premenovať…", renameTagTitle: "Premenovať štítok",
        color: "Farba", tagNameTakenFormat: "Štítok „%@“ už existuje",
        deleteTag: "Vymazať štítok…", deleteTagTitleFormat: "Vymazať štítok „%@“?",
        deleteTagMessage: "Položky zostanú v histórii a prídu len o tento štítok.",
        deleteTagRemovesFormat: "Položky, ktoré držal len tento štítok a ktoré prekračujú limit alebo lehotu histórie, sa odstránia: %d.",
        recoveredTagFormat: "Obnovený %d",
        addTitle: "Pridať názov…", editTitle: "Upraviť názov…", titlePrompt: "Názov",
        tagsAccessibilityFormat: "Štítky: %@",
        red: "Červená", orange: "Oranžová", yellow: "Žltá", green: "Zelená", teal: "Tyrkysová",
        blue: "Modrá", purple: "Fialová", pink: "Ružová", gray: "Sivá"
    )

    static let de = ClipboardLibraryStrings(
        tags: "Tags", newTag: "Neuer Tag …", newTagTitle: "Neuer Tag", tagNamePlaceholder: "Name des Tags",
        create: "Erstellen", editTags: "Tags bearbeiten", rename: "Umbenennen …", renameTagTitle: "Tag umbenennen",
        color: "Farbe", tagNameTakenFormat: "Ein Tag namens „%@“ gibt es schon",
        deleteTag: "Tag löschen …", deleteTagTitleFormat: "Tag „%@“ löschen?",
        deleteTagMessage: "Die Einträge bleiben im Verlauf und verlieren nur diesen Tag.",
        deleteTagRemovesFormat: "Einträge, die nur dieser Tag gehalten hat und die über Limit oder Aufbewahrungsdauer des Verlaufs liegen, werden entfernt: %d.",
        recoveredTagFormat: "Wiederhergestellt %d",
        addTitle: "Titel hinzufügen …", editTitle: "Titel bearbeiten …", titlePrompt: "Titel",
        tagsAccessibilityFormat: "Tags: %@",
        red: "Rot", orange: "Orange", yellow: "Gelb", green: "Grün", teal: "Petrol",
        blue: "Blau", purple: "Lila", pink: "Rosa", gray: "Grau"
    )

    static let fr = ClipboardLibraryStrings(
        tags: "Tags", newTag: "Nouveau tag…", newTagTitle: "Nouveau tag", tagNamePlaceholder: "Nom du tag",
        create: "Créer", editTags: "Modifier les tags", rename: "Renommer…", renameTagTitle: "Renommer le tag",
        color: "Couleur", tagNameTakenFormat: "Un tag nommé «\u{00A0}%@\u{00A0}» existe déjà",
        deleteTag: "Supprimer le tag…", deleteTagTitleFormat: "Supprimer le tag «\u{00A0}%@\u{00A0}»\u{00A0}?",
        deleteTagMessage: "Ses éléments restent dans l’historique et perdent seulement ce tag.",
        deleteTagRemovesFormat: "Les éléments gardés seulement par ce tag et qui dépassent la limite ou la durée de l’historique seront supprimés\u{00A0}: %d.",
        recoveredTagFormat: "Récupéré %d",
        addTitle: "Ajouter un titre…", editTitle: "Modifier le titre…", titlePrompt: "Titre",
        tagsAccessibilityFormat: "Tags\u{00A0}: %@",
        red: "Rouge", orange: "Orange", yellow: "Jaune", green: "Vert", teal: "Bleu canard",
        blue: "Bleu", purple: "Violet", pink: "Rose", gray: "Gris"
    )

    static let it = ClipboardLibraryStrings(
        tags: "Tag", newTag: "Nuovo tag…", newTagTitle: "Nuovo tag", tagNamePlaceholder: "Nome del tag",
        create: "Crea", editTags: "Modifica tag", rename: "Rinomina…", renameTagTitle: "Rinomina tag",
        color: "Colore", tagNameTakenFormat: "Esiste già un tag chiamato «%@»",
        deleteTag: "Elimina tag…", deleteTagTitleFormat: "Eliminare il tag «%@»?",
        deleteTagMessage: "Gli elementi restano nella cronologia e perdono solo questo tag.",
        deleteTagRemovesFormat: "Gli elementi tenuti solo da questo tag e oltre il limite o la durata della cronologia verranno rimossi: %d.",
        recoveredTagFormat: "Recuperato %d",
        addTitle: "Aggiungi titolo…", editTitle: "Modifica titolo…", titlePrompt: "Titolo",
        tagsAccessibilityFormat: "Tag: %@",
        red: "Rosso", orange: "Arancione", yellow: "Giallo", green: "Verde", teal: "Verde acqua",
        blue: "Blu", purple: "Viola", pink: "Rosa", gray: "Grigio"
    )

    static let ja = ClipboardLibraryStrings(
        tags: "タグ", newTag: "新規タグ…", newTagTitle: "新規タグ", tagNamePlaceholder: "タグ名",
        create: "作成", editTags: "タグを編集", rename: "名前を変更…", renameTagTitle: "タグ名を変更",
        color: "カラー", tagNameTakenFormat: "「%@」というタグはすでにあります",
        deleteTag: "タグを削除…", deleteTagTitleFormat: "タグ「%@」を削除しますか？",
        deleteTagMessage: "項目は履歴に残り、このタグだけが外れます。",
        deleteTagRemovesFormat: "このタグだけで残していて、履歴の件数上限や保存期間を超える項目は削除されます: %d件。",
        recoveredTagFormat: "復元 %d",
        addTitle: "タイトルを追加…", editTitle: "タイトルを編集…", titlePrompt: "タイトル",
        tagsAccessibilityFormat: "タグ: %@",
        red: "レッド", orange: "オレンジ", yellow: "イエロー", green: "グリーン", teal: "ティール",
        blue: "ブルー", purple: "パープル", pink: "ピンク", gray: "グレイ"
    )

    static let ko = ClipboardLibraryStrings(
        tags: "태그", newTag: "새 태그…", newTagTitle: "새 태그", tagNamePlaceholder: "태그 이름",
        create: "만들기", editTags: "태그 편집", rename: "이름 변경…", renameTagTitle: "태그 이름 변경",
        color: "색상", tagNameTakenFormat: "‘%@’ 태그가 이미 있습니다",
        deleteTag: "태그 삭제…", deleteTagTitleFormat: "‘%@’ 태그를 삭제하겠습니까?",
        deleteTagMessage: "항목은 기록에 남고 이 태그만 빠집니다.",
        deleteTagRemovesFormat: "이 태그로만 남아 있고 기록 한도나 보관 기간을 넘는 항목은 삭제됩니다: %d개.",
        recoveredTagFormat: "복구됨 %d",
        addTitle: "제목 추가…", editTitle: "제목 편집…", titlePrompt: "제목",
        tagsAccessibilityFormat: "태그: %@",
        red: "빨간색", orange: "주황색", yellow: "노란색", green: "초록색", teal: "청록색",
        blue: "파란색", purple: "보라색", pink: "분홍색", gray: "회색"
    )

    static let uk = ClipboardLibraryStrings(
        tags: "Теги", newTag: "Новий тег…", newTagTitle: "Новий тег", tagNamePlaceholder: "Назва тегу",
        create: "Створити", editTags: "Змінити теги", rename: "Перейменувати…", renameTagTitle: "Перейменувати тег",
        color: "Колір", tagNameTakenFormat: "Тег «%@» уже існує",
        deleteTag: "Видалити тег…", deleteTagTitleFormat: "Видалити тег «%@»?",
        deleteTagMessage: "Записи залишаться в історії й втратять лише цей тег.",
        deleteTagRemovesFormat: "Записи, які тримав лише цей тег і які виходять за ліміт або строк зберігання історії, буде видалено: %d.",
        recoveredTagFormat: "Відновлений %d",
        addTitle: "Додати заголовок…", editTitle: "Змінити заголовок…", titlePrompt: "Заголовок",
        tagsAccessibilityFormat: "Теги: %@",
        red: "Червоний", orange: "Помаранчевий", yellow: "Жовтий", green: "Зелений", teal: "Бірюзовий",
        blue: "Синій", purple: "Фіолетовий", pink: "Рожевий", gray: "Сірий"
    )

    static let zhHans = ClipboardLibraryStrings(
        tags: "标签", newTag: "新建标签…", newTagTitle: "新建标签", tagNamePlaceholder: "标签名称",
        create: "创建", editTags: "编辑标签", rename: "重新命名…", renameTagTitle: "重新命名标签",
        color: "颜色", tagNameTakenFormat: "已有名为“%@”的标签",
        deleteTag: "删除标签…", deleteTagTitleFormat: "要删除标签“%@”吗？",
        deleteTagMessage: "其中的项目仍保留在历史记录中，只是去掉这个标签。",
        deleteTagRemovesFormat: "仅由此标签保留、且超出历史记录数量上限或保留期限的项目将被移除：%d 个。",
        recoveredTagFormat: "已恢复 %d",
        addTitle: "添加标题…", editTitle: "编辑标题…", titlePrompt: "标题",
        tagsAccessibilityFormat: "标签：%@",
        red: "红色", orange: "橙色", yellow: "黄色", green: "绿色", teal: "青色",
        blue: "蓝色", purple: "紫色", pink: "粉色", gray: "灰色"
    )

    static let zhTW = ClipboardLibraryStrings(
        tags: "標籤", newTag: "新增標籤…", newTagTitle: "新增標籤", tagNamePlaceholder: "標籤名稱",
        create: "建立", editTags: "編輯標籤", rename: "重新命名…", renameTagTitle: "重新命名標籤",
        color: "顏色", tagNameTakenFormat: "已有名為「%@」的標籤",
        deleteTag: "刪除標籤…", deleteTagTitleFormat: "要刪除標籤「%@」嗎？",
        deleteTagMessage: "其中的項目仍保留在記錄中，只會移除這個標籤。",
        deleteTagRemovesFormat: "僅靠此標籤保留、且超出記錄數量上限或保留期限的項目將被移除：%d 個。",
        recoveredTagFormat: "已復原 %d",
        addTitle: "加入標題…", editTitle: "編輯標題…", titlePrompt: "標題",
        tagsAccessibilityFormat: "標籤：%@",
        red: "紅色", orange: "橙色", yellow: "黃色", green: "綠色", teal: "藍綠色",
        blue: "藍色", purple: "紫色", pink: "粉紅色", gray: "灰色"
    )

    static let zhHK = ClipboardLibraryStrings(
        tags: "標籤", newTag: "新增標籤…", newTagTitle: "新增標籤", tagNamePlaceholder: "標籤名稱",
        create: "建立", editTags: "編輯標籤", rename: "重新命名…", renameTagTitle: "重新命名標籤",
        color: "顏色", tagNameTakenFormat: "已有名為「%@」的標籤",
        deleteTag: "刪除標籤…", deleteTagTitleFormat: "要刪除標籤「%@」嗎？",
        deleteTagMessage: "其中的項目仍會保留在記錄中，只會移除此標籤。",
        deleteTagRemovesFormat: "只靠此標籤保留、並超出記錄數量上限或保留期限的項目將被移除：%d 個。",
        recoveredTagFormat: "已復原 %d",
        addTitle: "加入標題…", editTitle: "編輯標題…", titlePrompt: "標題",
        tagsAccessibilityFormat: "標籤：%@",
        red: "紅色", orange: "橙色", yellow: "黃色", green: "綠色", teal: "藍綠色",
        blue: "藍色", purple: "紫色", pink: "粉紅色", gray: "灰色"
    )
}
