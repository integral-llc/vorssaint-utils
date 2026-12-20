// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The Russian/English rules: which punctuation keys still stand for letters,
/// URLs typed through the Russian layout, and the extra word data.
enum LayoutRuEnTokenTests {
    private struct StubEvidence: LayoutLanguageEvidence {
        let likelihoods: [String: Double]

        func supports(_ language: String) -> Bool { true }
        func frequency(of word: String, language: String) -> Double? { nil }
        func logLikelihood(of word: String, language: String) -> Double { likelihoods[word] ?? -12 }
    }

    private struct Refusing: LayoutPersonalVocabulary {
        let refused: Set<String>

        func isRefused(_ word: String) -> Bool { refused.contains(word.lowercased()) }
        func typedCount(of word: String) -> Int { 0 }
    }

    static func run(_ suite: TestSuite) {
        subtitleWordChecks(suite)
        let evidence = BundledLanguageEvidence(directory: URL(fileURLWithPath: "Resources/LayoutSwitcher"))
        guard evidence.supports("en"), evidence.supports("ru") else {
            suite.expect(false, "the shipped language data loads")
            return
        }
        let scorer = LayoutDecisionScorer(evidence: evidence)
        punctuationChecks(suite, scorer: scorer)
        quotationChecks(suite, scorer: scorer)
        tailChecks(suite, scorer: scorer)
        literalChecks(suite, scorer: scorer)
        slipChecks(suite, scorer: scorer)
        urlChecks(suite, scorer: scorer)
        catchUpChecks(suite, scorer: scorer)
        sentenceChecks(suite, scorer: scorer)
        spaceTimingChecks(suite)
        verificationChecks(suite)
        pendingRunChecks(suite)
        otherPairChecks(suite)
    }

    /// Short words left open before a rewritten one go over with it, unless
    /// the other spelling is a word its language barely uses.
    private static func catchUpChecks(_ suite: TestSuite, scorer: LayoutDecisionScorer) {
        func follows(_ token: String, typedLanguage: String = "en") -> Bool {
            let typedOnLatin = typedLanguage == "en"
            guard let mapped = typedOnLatin ? table.mapForward(token) : table.mapReverse(token) else { return false }
            return scorer.followsCorrection(typed: token, typedLanguage: typedLanguage,
                                            mapped: mapped, mappedLanguage: typedOnLatin ? "ru" : "en")
        }
        for token in ["z", "Z", "b", "c", "d", "j", "r", "yt", "nj", "vs", "jy", "ns", "e", "f", "rjulf"] {
            suite.expect(follows(token), "`\(token)` before a word rewritten into Russian goes with it")
        }
        for token in ["a", "I", "i", "the", "is", "it", "to", "on", "hello"] {
            suite.expect(!follows(token), "`\(token)` stays English even before a Russian word")
        }
        for token in ["ш", "ф"] {
            suite.expect(follows(token, typedLanguage: "ru"), "`\(token)` before a word rewritten into English goes with it")
        }
        for token in ["я", "и", "не", "мы"] {
            suite.expect(!follows(token, typedLanguage: "ru"), "`\(token)` stays Russian even before an English word")
        }
        suite.expect(!follows("z,") && !follows("nj-nj"), "only plain letters follow a correction")

        func recased(_ replacement: String, typed: String, shown: String?) -> String {
            LayoutSwitcherSupport.matchingShownCase(replacement, typed: typed, shown: shown)
        }
        suite.expect(recased("я делаю", typed: "z ltkf.", shown: "Z ltkf.") == "Я делаю",
                     "a capital the app added after typing is carried over, not added again in front of the user")
        suite.expect(recased("привет", typed: "ghbdtn", shown: "Ghbdtn") == "Привет",
                     "an auto-capitalised first word keeps its capital")
        suite.expect(recased("Я делаю", typed: "Z ltkf.", shown: "Z ltkf.") == "Я делаю",
                     "a capital typed with Shift stays a capital")
        suite.expect(recased("я делаю", typed: "z ltkf.", shown: nil) == "я делаю"
                        && recased("я делаю", typed: "z ltkf.", shown: "x ltkf.") == "я делаю"
                        && recased("я делаю", typed: "z ltkf.", shown: "Z ltkf") == "я делаю",
                     "a field that says nothing, or shows other text, leaves the case as typed")
    }

    /// What the text reads after typing `keys` on the English layout, with
    /// the service's steps: the buffer finishes words, the run collects the
    /// open ones, the field is asked what is before the caret, and a
    /// rewritten word takes the followers it confirms along. `⌫` is a
    /// Backspace, `⌥` an Option-Backspace that deletes the word before the
    /// caret. `resetsOnWordDelete` false leaves the service's reset out, to
    /// show the field check holds on its own. `lateKey` is typed after the
    /// last word finishes and before the field is asked.
    private static func typedSentence(_ keys: String, scorer: LayoutDecisionScorer,
                                      resetsOnWordDelete: Bool = true, lateKey: String? = nil) -> String {
        var buffer = LayoutTypingBuffer()
        var run = LayoutPendingRun()
        var text = ""
        var activity: UInt64 = 0
        let characters = keys.map(String.init)
        for (index, key) in characters.enumerated() {
            activity += 1
            if key == "⌥" {
                while text.last == " " { text.removeLast() }
                while let last = text.last, last != " " { text.removeLast() }
                if resetsOnWordDelete {
                    buffer.clear()
                    run.clear()
                }
                continue
            }
            if key == "⌫" {
                run.deleted(wasTyping: !buffer.typing.isEmpty, hadFinished: !buffer.lastFinished.isEmpty)
                buffer.deleteBackward()
                if !text.isEmpty { text.removeLast() }
                continue
            }
            let wasTyping = !buffer.typing.isEmpty
            text += key
            guard let finished = buffer.type(key, earlyBoundaries: []) else {
                if key.allSatisfy(\.isWhitespace), !wasTyping { run.clear() }
                continue
            }
            run.record(finished, activity: activity, tracking: true, alreadyCorrected: nil)
            guard finished.ending == .space,
                  LayoutSwitcherSupport.isCorrectable(finished.token, minimumLength: 3),
                  let mapped = table.mapForward(finished.token)
            else { continue }
            switch scorer.judgement(typed: finished.token, typedLanguage: "en", mapped: mapped, mappedLanguage: "ru") {
            case .rewrite(_, let replacement, _):
                var proposed: [(original: String, corrected: String)] = []
                for word in run.leading(before: activity).reversed() {
                    guard let other = table.mapForward(word.token),
                          scorer.followsCorrection(typed: word.token, typedLanguage: "en",
                                                   mapped: other, mappedLanguage: "ru")
                    else { break }
                    proposed.insert((word.token, other), at: 0)
                }
                let judgedAt = activity
                if index == characters.count - 1, let lateKey {
                    text += lateKey
                    activity += 1
                }
                // The field: the text before the caret, less the space after the word.
                let expected = proposed.map { $0.original + " " }.joined() + finished.token
                let field = text.hasSuffix(" ") ? String(text.dropLast()) : text
                let shown = field.count >= expected.count ? String(field.suffix(expected.count)) : nil
                guard activity == judgedAt else { continue }
                let leading = LayoutPendingRun.verified(proposed, text: \.original,
                                                        before: finished.token, shown: shown)
                let original = leading.map { $0.original + " " }.joined() + finished.token + " "
                let corrected = leading.map { $0.corrected + " " }.joined() + replacement + " "
                guard text.hasSuffix(original) else { return "text drifted from the run" }
                text = String(text.dropLast(original.count)) + corrected
                run.clear()
            case .keep:
                run.settle(through: activity)
            case .undecided:
                break
            }
        }
        return text
    }

    private static func sentenceChecks(_ suite: TestSuite, scorer: LayoutDecisionScorer) {
        let cases: [(typed: String, expected: String, why: String)] = [
            ("z ltkf. ", "я делаю ", "a one-letter word goes over with the word that settles the sentence"),
            ("Z ltkf. ", "Я делаю ", "a capital stays a capital"),
            ("yt pyf. ", "не знаю ", "a two-letter word too short to judge goes over with it"),
            ("Yt gjvy. ", "Не помню ", "the initial capital and the final ю both carry over"),
            ("b z ltkf. ", "и я делаю ", "every open word back to the start of the run goes over"),
            ("Z ltkd⌫f. ", "Я делаю ", "fixing a typo in the word being typed keeps the words before it"),
            ("Z x⌫⌫ ltkf. ", "Я делаю ", "deleting back into the last word keeps the run up to it"),
            ("x⌫⌫Z ltkf. ", "Я делаю ", "deleting text the run never saw only drops what came before"),
            ("Z ⌫⌫ltkf. ", "делаю ", "deleting the word itself takes it out of the run"),
            ("a ltkf. ", "a делаю ", "an English word stays English"),
            ("ok z ltkf. ", "ok я делаю ", "a word that would not be a word in Russian ends the run"),
            ("z  ltkf. ", "z  делаю ", "a double space ends the run, since its text is no longer known"),
            ("hello z ltkf. ", "hello я делаю ", "a word judged English closes the run behind it"),
            ("b z zy⌥ ltkf. ", "b z  делаю ", "an Option-Backspace ends the run and the text before it stays")
        ]
        for test in cases {
            let result = typedSentence(test.typed, scorer: scorer)
            suite.expect(result == test.expected, "\(test.why): `\(test.typed)` became `\(result)`")
        }
        let unreset = typedSentence("b z zy⌥ ltkf. ", scorer: scorer, resetsOnWordDelete: false)
        suite.expect(unreset == "b z  делаю ",
                     "with the run out of step after a word delete, the field check alone keeps the text before it: `\(unreset)`")
        let late = typedSentence("z ltkf. ", scorer: scorer, lateKey: "x")
        suite.expect(late == "z ltkf. x",
                     "a key typed while the field is asked stops the edit, and nothing is deleted: `\(late)`")
    }

    private static func spaceTimingChecks(_ suite: TestSuite) {
        var field: String?
        var retry: (() -> Void)?
        var results: [String] = []
        func check(_ typed: String = "yt gjvy.") {
            retry = nil
            LayoutPendingRun.readShownText(typed, ending: .space, read: { length in
                suite.expect(length == (typed + " ").utf16.count, "the query includes the trailing space")
                return field
            }, retry: { retry = $0 }) { shown in
                let leading = LayoutPendingRun.verified(["yt"], text: { $0 }, before: "gjvy.", shown: shown)
                results.append(leading.isEmpty ? "помню" : LayoutSwitcherSupport.matchingShownCase(
                    "не помню", typed: typed, shown: shown))
            }
        }
        check()
        suite.expect(results.isEmpty && retry != nil, "the field may not yet contain the space")
        field = "Yt gjvy. "
        retry?()
        suite.expect(results == ["Не помню"], "a late space confirms the phrase with the app's capital")
        check()
        suite.expect(results.count == 2 && retry == nil, "a confirmed phrase goes through immediately")
        field = " Yt gjvy."
        check()
        field = "xx gjvy. "
        retry?()
        suite.expect(results.count == 3 && results.last == "помню", "a different prefix never goes over")
        field = nil
        check()
        retry?()
        suite.expect(results.count == 4 && results.last == "помню", "an unreadable field gets just one retry")
        check("gjvy.")
        suite.expect(results.count == 5 && retry == nil, "a single word never waits for the space")
    }

    private static func verificationChecks(_ suite: TestSuite) {
        let followers = [(original: "b", corrected: "и"), (original: "z", corrected: "я")]
        func kept(_ shown: String?) -> [String] {
            LayoutPendingRun.verified(followers, text: \.original, before: "ltkf.", shown: shown).map(\.original)
        }
        suite.expect(kept("b z ltkf.") == ["b", "z"] && kept("B z ltkf.") == ["b", "z"],
                     "followers go when the field shows them where the run says, whatever the capitals")
        suite.expect(kept(nil).isEmpty, "a field that cannot be read keeps the edit to the word")
        suite.expect(kept(" z  ltkf.").isEmpty && kept("z ltkf. x").isEmpty && kept("q z ltkf.").isEmpty,
                     "a field that shows anything else keeps the edit to the word")
        suite.expect(LayoutPendingRun.verified([(original: String, corrected: String)](), text: \.original,
                                               before: "ltkf.", shown: nil).isEmpty,
                     "a word on its own needs no check")
        suite.expect(LayoutSwitcherSupport.deletesOneCharacter(flags: [])
                        && LayoutSwitcherSupport.deletesOneCharacter(flags: [.maskShift])
                        && !LayoutSwitcherSupport.deletesOneCharacter(flags: [.maskAlternate])
                        && !LayoutSwitcherSupport.deletesOneCharacter(flags: [.maskCommand])
                        && !LayoutSwitcherSupport.deletesOneCharacter(flags: [.maskControl]),
                     "only a plain Backspace is followed key by key; with a modifier the run is dropped")
    }

    private static func pendingRunChecks(_ suite: TestSuite) {
        var run = LayoutPendingRun()
        run.append("z", activity: 3)
        run.append("yt", activity: 6)
        suite.expect(run.leading(before: 9).map(\.token) == ["z", "yt"],
                     "every open word before the rewritten one comes along, oldest first")
        suite.expect(run.leading(before: 6).map(\.token) == ["z"],
                     "words finished after the judged one are not before it")
        run.deleted(wasTyping: true, hadFinished: false)
        suite.expect(run.words.count == 2, "a typo fixed in the word being typed leaves the run")
        run.deleted(wasTyping: false, hadFinished: true)
        suite.expect(run.words.map(\.token) == ["z"], "deleting into the last word takes it out until its next space")
        run.deleted(wasTyping: false, hadFinished: false)
        suite.expect(run.words.isEmpty, "deleting past the known text ends the run")

        run.append("z", activity: 3)
        run.append("yt", activity: 6)
        run.append("ns", activity: 12)
        run.settle(through: 6)
        suite.expect(run.words.map(\.token) == ["ns"], "a word kept as typed closes the run behind it")
        for index in 0..<(LayoutPendingRun.limit + 2) {
            run.append("b", activity: UInt64(100 + index))
        }
        suite.expect(run.words.count == LayoutPendingRun.limit, "the run is bounded")
        run.clear()
        suite.expect(run.words.isEmpty, "clearing empties the run")

        run.append("z", activity: 1)
        run.append("z,", activity: 2, open: false)
        run.append("b", activity: 3)
        suite.expect(run.leading(before: 2).map(\.token) == ["z"]
                        && run.leading(before: 4).map(\.token) == ["b"],
                     "a word that cannot go over keeps the words before it and closes the run after it")
    }

    static let table = LayoutSwitcherSupport.table(from: LayoutDetectionTests.glyphs(LayoutDetectionTests.latin),
                                                   to: LayoutDetectionTests.glyphs(LayoutDetectionTests.cyrillic))

    /// Russian - PC puts `.` on the slash key, which is how a URL typed
    /// through it comes out.
    static let pcTable: LayoutGlyphTable = {
        LayoutSwitcherSupport.table(from: LayoutDetectionTests.glyphs(LayoutDetectionTests.latin + "/"),
                                    to: LayoutDetectionTests.glyphs(LayoutDetectionTests.cyrillic + "."))
    }()

    static func judgement(_ scorer: LayoutDecisionScorer, _ token: String, typedLanguage: String,
                          table: LayoutGlyphTable = table) -> LayoutDecisionScorer.Judgement {
        let typedOnLatin = typedLanguage == "en"
        guard let mapped = typedOnLatin ? table.mapForward(token) : table.mapReverse(token)
        else { return .undecided }
        return scorer.judgement(typed: token, typedLanguage: typedLanguage,
                                mapped: mapped, mappedLanguage: typedOnLatin ? "ru" : "en")
    }

    static func rewritten(_ scorer: LayoutDecisionScorer, _ token: String, typedLanguage: String,
                          table: LayoutGlyphTable = table) -> String? {
        guard case .rewrite(_, let replacement, _) = judgement(scorer, token, typedLanguage: typedLanguage,
                                                                 table: table)
        else { return nil }
        return replacement
    }

    private static func subtitleWordChecks(_ suite: TestSuite) {
        let shipped = BundledLanguageEvidence(directory: URL(fileURLWithPath: "Resources/LayoutSwitcher"))
        suite.expect(shipped.frequency(of: "перезвони", language: "ru") != nil,
                     "a chat word from the subtitle list is a known Russian word")

        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("layout-subtitles-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: URL(fileURLWithPath: "Resources/LayoutSwitcher/en_charmodel.dat"),
                                             to: directory.appendingPathComponent("en_charmodel.dat"))
            try "hello\t5.0\n".write(to: directory.appendingPathComponent("en_words.txt"),
                                     atomically: true, encoding: .utf8)
            let bare = BundledLanguageEvidence(directory: directory)
            suite.expect(bare.supports("en") && bare.frequency(of: "zork", language: "en") == nil,
                         "the subtitle list is optional")
            try "hello\t2.0\nzork\t3.1\n".write(to: directory.appendingPathComponent("en_subtitle_words.txt"),
                                                atomically: true, encoding: .utf8)
            let merged = BundledLanguageEvidence(directory: directory)
            suite.expect(merged.frequency(of: "zork", language: "en") == 3.1,
                         "the subtitle list adds words the main list lacks")
            suite.expect(merged.frequency(of: "hello", language: "en") == 5.0,
                         "the main list's frequency wins over the subtitle list's")
        } catch {
            suite.expect(false, "temporary language data could be written: \(error)")
        }
    }

    private static func punctuationChecks(_ suite: TestSuite, scorer: LayoutDecisionScorer) {
        // б, ю and э live on the comma, full stop and apostrophe keys. None of
        // these words is in either list; each is plainly Russian.
        for (typed, expected) in [("hfp,jqysq", "разбойный"),
                                  ("if,kjyty", "шаблонен"), ("j,otpyfxbvjcnm", "общезначимость"),
                                  ("pfhe,wjdsdf.obqcz", "зарубцовывающийся")] {
            let result = rewritten(scorer, typed, typedLanguage: "en")
            suite.expect(result == expected, "\(typed) becomes \(expected), got \(result ?? "nothing")")
        }
        // Punctuation where a machine or English puts it stays punctuation.
        for token in ["file.txt", "example.com", "readme.md", "e.g.", "test,", "hello.", "don't",
                      "o'brien", "\"kaffiyeh\"", ".absent", ".fr", "<div>", "0.9][min(3,", "v1.2"] {
            let result = rewritten(scorer, token, typedLanguage: "en")
            suite.expect(result == nil, "\(token) is left alone, got \(result ?? "")")
        }
    }

    /// The apostrophe key is э, and a Russian word that starts with it is
    /// judged on the word after the quote, with no help from the sentence.
    private static func quotationChecks(_ suite: TestSuite, scorer: LayoutDecisionScorer) {
        // None of these is in the word list; each is Russian, even with a
        // further Russian-only key inside (ё on the backtick, х on the bracket).
        for (typed, expected) in [("'nfgyjcnm", "этапность"), ("'ujwtynhbxysq", "эгоцентричный"),
                                  ("'ktrnhjkbp`h", "электролизёр"), ("'ythujnt[yjkjubz", "энерготехнология")] {
            let result = rewritten(scorer, typed, typedLanguage: "en")
            suite.expect(result == expected, "\(typed) becomes \(expected), got \(result ?? "nothing")")
        }
        // A quoted English word, an elision, a quoted literal, a quote that
        // is closed, doubled, or followed by machine text.
        for token in ["'hello", "'category", "'at", "'em", "'tis", "'cause", "'tool'", "'VUWL'", "'at'",
                      "''abc", "'.abc", "'v1"] {
            let result = rewritten(scorer, token, typedLanguage: "en")
            suite.expect(result == nil, "\(token) is left alone, got \(result ?? "")")
        }
        // Five Russian words before it would tip a bare misspelling, but not
        // one that opens a quotation: that is where the language changes.
        for token in ["'carire", "'centipee"] {
            let judgement = scorer.judgement(typed: token, typedLanguage: "en",
                                             mapped: table.mapForward(token) ?? "", mappedLanguage: "ru",
                                             contextLean: -2)
            if case .rewrite(_, let replacement, _) = judgement {
                suite.expect(false, "\(token) is left alone under a Russian sentence, got \(replacement)")
            }
        }
        suite.expect(rewritten(scorer, "эрудщ", typedLanguage: "ru") == nil,
                     "typed on the Russian layout, an unknown э-word is not turned into a quoted English one")
        // Undoing the correction refuses the token as typed, quote and all.
        var refusing = scorer
        refusing.vocabulary = Refusing(refused: ["'nfgyjcnm"])
        suite.expect(rewritten(refusing, "'nfgyjcnm", typedLanguage: "en") == nil,
                     "a quoted correction that was taken back is not made again")
    }

    /// A tail the other layout reads as a letter is swallowed only into a
    /// commoner word than the core it would take with it, and a core of
    /// fewer than three letters is settled by the sentence or not at all.
    private static func tailChecks(_ suite: TestSuite, scorer: LayoutDecisionScorer) {
        for (typed, expected) in [("cnf;", "стаж"), ("k.,k.", "люблю"), ("ghbdtn,", "привет,")] {
            let result = rewritten(scorer, typed, typedLanguage: "en")
            suite.expect(result == expected, "\(typed) becomes \(expected), got \(result ?? "nothing")")
        }
        // `фею`, `шею` and `инж` are listed, and far rarer than `at`, `it`, `by`.
        for token in ["at.", "it.", "by:", "he,", "vs.", "vs,"] {
            let result = rewritten(scorer, token, typedLanguage: "en")
            suite.expect(result == nil, "\(token) is left alone, got \(result ?? "")")
        }
        let sentence = scorer.judgement(typed: "vs.", typedLanguage: "en",
                                        mapped: table.mapForward("vs.") ?? "", mappedLanguage: "ru",
                                        contextLean: -2)
        if case .rewrite(_, let replacement, _) = sentence {
            suite.expect(replacement == "мы.", "under a Russian sentence vs. is мы., got \(replacement)")
        } else {
            suite.expect(false, "under a Russian sentence vs. becomes мы.")
        }
    }

    /// Literals and abbreviations are code, whatever the lists make of them.
    private static func literalChecks(_ suite: TestSuite, scorer: LayoutDecisionScorer) {
        for token in ["\"c\"", "\"ru\"", "'em'", "\"KB\",", "KB.", "DDC;", "TLS", "XDR,"] {
            let result = rewritten(scorer, token, typedLanguage: "en")
            suite.expect(result == nil, "\(token) is left alone, got \(result ?? "")")
        }
        for (typed, expected) in [("\"nj", "Это"), ("GHBDTN", "ПРИВЕТ"), ("Ghbdtn", "Привет")] {
            let result = rewritten(scorer, typed, typedLanguage: "en")
            suite.expect(result == expected, "\(typed) becomes \(expected), got \(result ?? "nothing")")
        }
        suite.expect(LayoutDecisionScorer.isQuotedLiteral("\"c\"") && LayoutDecisionScorer.isQuotedLiteral("'at'")
                        && !LayoutDecisionScorer.isQuotedLiteral("\"nj") && !LayoutDecisionScorer.isQuotedLiteral("\"'")
                        && !LayoutDecisionScorer.isQuotedLiteral("don't"),
                     "a literal opens and closes on the same quote with something between")
        suite.expect(LayoutDecisionScorer.isAbbreviation("KB") && LayoutDecisionScorer.isAbbreviation("PDTR")
                        && !LayoutDecisionScorer.isAbbreviation("GHBDTN") && !LayoutDecisionScorer.isAbbreviation("Kb")
                        && !LayoutDecisionScorer.isAbbreviation("K"),
                     "an abbreviation is two to four capitals")
    }

    /// A typo of a listed word stays a typo on the shipped data.
    private static func slipChecks(_ suite: TestSuite, scorer: LayoutDecisionScorer) {
        for (typed, language) in [("гркфа", "ru"), ("вгьрк", "ru"), ("dsryl", "en"), ("flsre", "en")] {
            suite.expect(judgement(scorer, typed, typedLanguage: language) == .keep(word: typed),
                         "\(typed) is one slip from a word of its own layout and is kept")
        }
        for (typed, expected) in [("wjrfdibq", "цокавший"), ("cbvvjhaysq", "симморфный"), ("flfvcbn", "адамсит")] {
            let result = rewritten(scorer, typed, typedLanguage: "en")
            suite.expect(result == expected, "\(typed) becomes \(expected), got \(result ?? "nothing")")
        }
    }

    static let urlSpellings = LayoutSwitcherSupport.mistypedURLSpellings(
        english: [LayoutDetectionTests.glyphs(LayoutDetectionTests.latin + "/")],
        russian: [LayoutDetectionTests.glyphs(LayoutDetectionTests.cyrillic + ".")])

    private static func urlChecks(_ suite: TestSuite, scorer: LayoutDecisionScorer) {
        suite.expect(LayoutSwitcherSupport.mistypedURLSpellings(
                        english: [LayoutDetectionTests.glyphs(LayoutDetectionTests.latin + "/")],
                        russian: [[Int: String]]()).isEmpty,
                     "without a Russian layout no token gets past the structure filter as a URL")
        suite.expect(urlSpellings == ["реезЖ..", "реезыЖ..", "аезЖ..", "цццю"].reduce(into: Set<String>()) {
            $0.insert($1.lowercased())
        }, "the URL prefixes are spelled out from the layouts themselves (\(urlSpellings.sorted()))")
        suite.expect(!LayoutSwitcherSupport.isCorrectable("реезыЖ..пщщпдуюсщь", minimumLength: 3),
                     "without the spellings, a Cyrillic URL reads as camel case")
        for (typed, expected) in [("реезыЖ..пщщпдуюсщь", "https://google.com"),
                                  ("реезЖ..учфьздующкп", "http://example.org"),
                                  ("аезЖ..ашдуыютуе", "ftp://files.net"),
                                  ("цццюфзздуюсщь", "www.apple.com"),
                                  ("РЕЕЗЫЖ..пщщпдуюсщь", "HTTPS://google.com"),
                                  ("реезыЖ..пшергиюсщь.штеупкфд-ддс", "https://github.com/integral-llc")] {
            let result = rewritten(scorer, typed, typedLanguage: "ru", table: pcTable)
            suite.expect(result == expected, "\(typed) becomes \(expected), got \(result ?? "nothing")")
            suite.expect(LayoutSwitcherSupport.isCorrectable(typed, minimumLength: 3, urlSpellings: urlSpellings),
                         "\(typed) is not turned away as structured before it is judged")
            if case .rewrite(_, _, let verdict) = judgement(scorer, typed, typedLanguage: "ru", table: pcTable) {
                suite.expect(verdict.confidence == .high, "a URL is fixed at once, not held for a second word")
            }
        }
        suite.expect(rewritten(scorer, "реестр", typedLanguage: "ru", table: pcTable) == nil,
                     "a Russian word that starts like a scheme is not a URL")
        suite.expect(rewritten(scorer, "https://google.com", typedLanguage: "en", table: pcTable) == nil,
                     "a URL typed on the English layout is left alone")

        var refusing = scorer
        refusing.vocabulary = Refusing(refused: ["цццюфзздуюсщь"])
        suite.expect(rewritten(refusing, "цццюфзздуюсщь", typedLanguage: "ru", table: pcTable) == nil,
                     "a URL correction that was taken back is not made again")
    }

    /// Both rules belong to the Russian/English pair. Any other pair keeps
    /// the stricter guard and gets no URL rule.
    private static func otherPairChecks(_ suite: TestSuite) {
        let scorer = LayoutDecisionScorer(evidence: StubEvidence(likelihoods: ["убеди": -2, "этапность": -2,
                                                                               "https://google.com": -2]))
        func decision(_ typed: String, _ typedLanguage: String, _ mapped: String,
                      _ mappedLanguage: String) -> LayoutDecisionScorer.Judgement {
            scorer.judgement(typed: typed, typedLanguage: typedLanguage, mapped: mapped, mappedLanguage: mappedLanguage)
        }
        if case .rewrite = decision("e,tlb", "en", "убеди", "ru") {} else {
            suite.expect(false, "on ru/en a comma that is plainly б is read as a letter")
        }
        suite.expect(decision("e,tlb", "en", "убеди", "uk") == .undecided,
                     "on another pair an unknown word that needs a comma to be a letter stays undecided")
        suite.expect(decision("'nfgyjcnm", "en", "этапность", "uk") == .undecided,
                     "on another pair an opening quote is still machine text")
        if case .rewrite = decision("реезыЖ..пщщпдуюсщь", "uk", "https://google.com", "en") {
            suite.expect(false, "the URL rule does not run for another pair")
        }
    }
}
