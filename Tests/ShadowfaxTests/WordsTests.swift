import Foundation
@testable import Shadowfax
import Testing

private let repository = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

/// The catalog an app copies to replace the package's words.
private let catalog = repository.appending(path: "Sources/Shadowfax/Shadowfax.xcstrings")

/// Where the one `LocalizedStringResource` of the package is made.
private let helper = "Shadowfax/Words.swift"

/// A word as the sources write it.
private struct Word {
    let key: String
    let english: String
    let others: [String: String]
}

/// Every source file of the package, by its path under `Sources`, without its comment lines. Read from the disk, so
/// that a product nobody names here is read too.
private func sources() throws -> [String: String] {
    let root = repository.appending(path: "Sources")
    var files: [String: String] = [:]
    for path in try FileManager.default.subpathsOfDirectory(atPath: root.path(percentEncoded: false))
        where path.hasSuffix(".swift") {
        let text = try String(contentsOf: root.appending(path: path), encoding: .utf8)
        files[path] = text.split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.drop(while: \.isWhitespace).hasPrefix("//") }
            .joined(separator: "\n")
    }
    return files
}

private nonisolated(unsafe) let literal = #/"((?:[^"\\]|\\.)*)"/#

/// A text handed to a control, or made into a word, outside `Words.swift`: the likely ways of writing one. The
/// patterns read a source's text and not its types, so a literal that reaches a control through a variable or a call
/// of another name passes.
private nonisolated(unsafe) let ownWords = [
    // The literal is the first argument, or behind a `?` or `??` there.
    #/
        \b(?: Text | Button | Label | Toggle | Section | Picker | NavigationLink | ContentUnavailableView
            | ActionRow | SliderRow | TextField | SecureField | LabeledContent | ProgressView | Menu | Link | ShareLink
            | LocalizedStringKey | NSLocalizedString
            | navigationTitle | alert | confirmationDialog
            | accessibilityLabel | accessibilityHint | accessibilityValue )
        \( \s* (?: [^()\n"]* \? \s* )? "
    /#,
    // `verbatim:` with a letter outside what is put into the literal.
    #/verbatim:\s*"(?:\\u\{\w+\}|\\\([^()]*\)|[^"\\\n])*?[A-Za-z]/#,
    #/\b(?:accessibilityLabel|accessibilityHint|accessibilityValue)\s*=\s*"/#,
    #/\b(?:UIAlertController|UIAlertAction)\(title:\s*"/#,
    #/String\(localized:\s*"/#,
    // Set, or returned by a computed value or a function.
    #/LocalizedStringResource\??\s*[={]\s*(?:return\s+)?"/#,
]

/// `Locale.current` and the phone's languages say nothing of the language the app runs in.
private nonisolated(unsafe) let thePhonesLanguage = #/Locale\.(?:current|autoupdatingCurrent|preferredLanguages)/#

/// A word as a `Words.swift` writes it: the key, the other languages and, for a text with a value in it, the English.
private nonisolated(unsafe) let call = #/
    Language\.word\( \s* "((?:[^"\\]|\\.)*)" \s* , \s*
    \[ ( (?: \s* \.\w+: \s* "(?:[^"\\]|\\.)*" ,? )* ) \s* \]
    (?: \s* , \s* english: \s* "((?:[^"\\]|\\.)*)" )?
/#
private nonisolated(unsafe) let translation = #/\.(\w+):\s*"((?:[^"\\]|\\.)*)"/#

/// A literal's text as the catalog holds it: each value in it is written as the word's key writes it, `%@` for a text
/// and `%lld` for a number.
private func plain(_ literal: Substring, like key: String = "") -> String {
    var marks = key.matches(of: #/%lld|%@/#).map { String($0.output) }[...]
    return String(literal)
        .replacing(#/\\\((?:[^()]|\([^()]*\))*\)/#) { _ in marks.popFirst() ?? "%@" }
        .replacing(#/\\u\{([0-9A-Fa-f]+)\}/#) { match in
            UInt32(match.output.1, radix: 16).flatMap(UnicodeScalar.init).map { String($0) } ?? ""
        }
        .replacing(#/\\(["\\])/#) { String($0.output.1) }
}

/// What is wrong with a Hebrew line: its quotes are ״ (U+05F4), since “ and ” aren't mirrored and would stand the wrong
/// way round, and it writes no U+2068 or U+2069 of its own, since Foundation sets each value apart by itself.
private func faultsInHebrew(_ hebrew: String, of key: String, path: String) -> [String] {
    var faults: [String] = []
    if hebrew.unicodeScalars.contains(where: { $0 == "\u{201C}" || $0 == "\u{201D}" }) {
        faults.append("\(path): “\(key)” quotes with “ and ” in Hebrew")
    }
    if hebrew.unicodeScalars.contains(where: { $0 == "\u{2068}" || $0 == "\u{2069}" }) {
        faults.append("\(path): “\(key)” sets a value apart itself, so it stands apart twice")
    }
    return faults
}

/// What is wrong with any source file, `Words.swift` or not.
private func faults(anywhere text: String, path: String) -> [String] {
    var faults: [String] = []
    if text.matches(of: #/LocalizedStringResource\(/#).count != (path == helper ? 1 : 0) {
        faults.append("\(path): makes a LocalizedStringResource of its own: write the word with Language.word")
    }
    // The simple kind of word boundary: the usual one finds none at a dot between letters, as in `view.alert(`.
    if ownWords.contains(where: { text.contains($0.wordBoundaryKind(.simple)) }) {
        faults.append("\(path): shows a text that is no word of a Words.swift")
    }
    if text.contains(thePhonesLanguage) {
        faults.append("\(path): asks for the phone's language, not the app's")
    }
    if !path.hasSuffix("/Words.swift"), text.contains(#/Language\.word\(/#) {
        faults.append("\(path): writes a word outside a Words.swift")
    }
    return faults
}

/// The words of one `Words.swift`, and what is wrong with how they are written.
private func words(in text: String, path: String) -> (words: [Word], faults: [String]) {
    var words: [Word] = []
    var faults: [String] = []
    let languages = Set(Language.allCases.map(\.rawValue)).subtracting(["en"])
    let read = text.matches(of: call)
    if read.count != text.matches(of: #/Language\.word\(/#).count {
        faults.append("\(path): a word is not written as literals, which this test can't read")
    }
    for match in read {
        let key = plain(match.output.1)
        let others = Dictionary(
            match.output.2.matches(of: translation).map { (String($0.output.1), plain($0.output.2, like: key)) },
            uniquingKeysWith: { first, _ in first },
        )
        words.append(Word(key: key, english: match.output.3.map { plain($0, like: key) } ?? key, others: others))
        for language in languages where others[language, default: ""].isEmpty {
            faults.append("\(path): “\(key)” lacks \(language)")
        }
        faults += others["he"].map { faultsInHebrew($0, of: key, path: path) } ?? []
        // English pasted where the Hebrew goes is not Hebrew. "iOS" is a name, the same in both.
        if key != "iOS", let hebrew = others["he"], !hebrew.isEmpty, !hebrew.contains(#/[\u{05D0}-\u{05EA}]/#) {
            faults.append("\(path): “\(key)” has no Hebrew letter in its Hebrew")
        }
    }
    guard let start = text.firstRange(of: #/enum \w*Words\b/#) else {
        return (words, faults + ["\(path): holds no `enum …Words`"])
    }
    let members = text[start.upperBound...].split(separator: #/\bstatic\s+(?:var|let|func)\b/#).dropFirst()
    for member in members where member.matches(of: #/Language\.word\(/#).count != 1 {
        faults.append("\(path): not one word: static\(member.prefix(40))")
    }
    return (words, faults)
}

/// The words of the sources, and what is wrong with them, one line each.
private func read(_ files: [String: String]) -> (words: [Word], faults: [String]) {
    var all: [Word] = []
    var wrong: [String] = []
    for (path, text) in files.sorted(by: { $0.key < $1.key }) {
        wrong += faults(anywhere: text, path: path)
        if path.hasSuffix("/Words.swift") {
            let file = words(in: text, path: path)
            all += file.words
            wrong += file.faults
        }
    }
    return (all, wrong)
}

/// A String Catalog, as far as the test reads it.
private struct Catalog: Decodable {
    let strings: [String: Entry]
}

private struct Entry: Decodable {
    let localizations: [String: Localization]
}

private struct Localization: Decodable {
    let stringUnit: Unit
}

private struct Unit: Decodable {
    let value: String
}

struct WordsTests {
    @Test func `every word of every product has every language`() throws {
        let (words, faults) = try read(sources())

        #expect(faults.isEmpty, "\(faults.joined(separator: "\n"))")
        #expect(words.count > 20, "the sources' words were not read")
    }

    @Test func `the catalog an app copies holds every language's line for every word`() throws {
        let held = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: catalog))
        let words = try read(sources()).words

        #expect(Set(held.strings.keys) == Set(words.map(\.key)))
        for word in words {
            let lines = held.strings[word.key]?.localizations.mapValues(\.stringUnit.value) ?? [:]
            #expect(lines == word.others.merging(["en": word.english]) { first, _ in first }, "\(word.key)")
        }
    }

    /// What the test above is worth: a product nobody has heard of yet, with a word written wrong, in each of the ways
    /// the test knows.
    @Test(arguments: [
        ("New/Words.swift", #"enum NewWords { static var send: R { Language.word("Send", []) } }"#),
        ("New/Words.swift", #"enum NewWords { static var send: R { Language.word("Send", [.he: ""]) } }"#),
        ("New/Words.swift", #"enum NewWords { static let send: LocalizedStringResource = "Send" }"#),
        ("New/Words.swift", #"enum NewWords { static var send: R { LocalizedStringResource("Send") } }"#),
        ("New/Words.swift", #"enum NewWords { static var send: R { Language.word(key, [.he: "שלח"]) } }"#),
        ("New/Words.swift", #"enum NewWords { static var send: R { Language.word("Send", [.he: "“שלח”"]) } }"#),
        (
            "New/Words.swift",
            #"""
            enum NewWords { static func gone(_ name: String) -> R {
                Language.word("%@ is gone.", [.he: "\u{2068}\(name)\u{2069} איננו."], english: "\(name) is gone.")
            } }
            """#,
        ),
        ("New/Words.swift", #"extension Words { static var send: R { Language.word("Send", [.he: "שלח"]) } }"#),
        ("New/View.swift", #"Text("Send")"#),
        ("New/View.swift", #"Button("Send", action: send)"#),
        ("New/View.swift", #".navigationTitle("Send")"#),
        ("New/View.swift", #"let title = Language.word("Send", [.he: "שלח"])"#),
        ("New/View.swift", "Locale.current.language"),
        ("New/Words.swift", #"enum NewWords { static var send: R { Language.word("Send", [.he: "Send"]) } }"#),
        ("New/View.swift", #"TextField("Name", text: $name)"#),
        ("New/View.swift", #"LabeledContent("Version", value: version)"#),
        ("New/View.swift", #".alert("Sent", isPresented: $isSent) {}"#),
        ("New/View.swift", #".confirmationDialog("Send it?", isPresented: $asks) {}"#),
        ("New/View.swift", #"ProgressView("Sending")"#),
        ("New/View.swift", #"Menu("More") {}"#),
        ("New/View.swift", #"ShareLink("Share", item: file)"#),
        ("New/View.swift", #"Text(verbatim: "Send")"#),
        ("New/View.swift", #"Text(verbatim: "\(count) files")"#),
        ("New/View.swift", #"Text(sent ? "Sent" : "Not sent")"#),
        ("New/View.swift", #"view.accessibilityLabel = "Send""#),
        ("New/View.swift", #"func send() -> LocalizedStringResource { "Send" }"#),
    ])
    func `a word that would slip past its Hebrew is a fault`(path: String, text: String) {
        #expect(!read([path: text]).faults.isEmpty)
    }

    /// What is put into a literal is no word, and a name has no Hebrew.
    @Test(arguments: [
        ("New/View.swift", #"Text(verbatim: "\u{2066}\(written)\u{2069}")"#),
        ("New/Words.swift", #"enum NewWords { static var system: R { Language.word("iOS", [.he: "iOS"]) } }"#),
    ])
    func `what is no word of the package's is no fault`(path: String, text: String) {
        #expect(read([path: text]).faults.isEmpty)
    }

    @Test func `a word with a value in it is read with the value's place marked`() {
        let text = #"""
        enum NewWords { static func gone(_ name: String) -> R {
            Language.word("“%@” is gone.", [.he: "״\(name)״ איננו."], english: "“\(name)” is gone.")
        } }
        """#
        let (words, faults) = read(["New/Words.swift": text])

        #expect(faults.isEmpty)
        #expect(words.map(\.english) == ["“%@” is gone."])
        #expect(words.map(\.others) == [["he": "״%@״ איננו."]])
    }

    @Test func `a number in a word is marked as its key marks it`() {
        let text = #"""
        enum NewWords { static func parts(_ count: Int, _ size: String) -> R {
            Language.word("%lld parts, %@.", [
                .he: "\(count) חלקים, \(size).",
            ], english: "\(count) parts, \(size).")
        } }
        """#
        let (words, faults) = read(["New/Words.swift": text])

        #expect(faults.isEmpty)
        #expect(words.map(\.english) == ["%lld parts, %@."])
        #expect(words.map(\.others) == [["he": "%lld חלקים, %@."]])
    }

    @Test(arguments: [
        (["en"], Language.en), // an app with no Hebrew, on a Hebrew phone
        (["he"], .he), (["he-IL"], .he), (["he_IL"], .he), (["iw"], .he), (["iw-IL"], .he),
        (["en-GB"], .en), (["fr"], .en), (["Base"], .en), ([], .en),
        (["fr", "he"], .en), // the first is the one the app runs in
    ])
    func `the language is the app's first localization, by its code`(localizations: [String], language: Language) {
        #expect(Language(localizations) == language)
    }

    @Test func `an app with Hebrew and English reads in English on a French phone`() {
        let runsIn = Bundle.preferredLocalizations(from: ["he", "en"], forPreferences: ["fr-FR"])

        #expect(Language(runsIn) == .en)
    }

    @Test func `a word is asked of the app's table and is written in the language where the app has none`() {
        let english = Language.word("Close", [.he: "סגירה"], in: .en)
        let hebrew = Language.word("Close", [.he: "סגירה"], in: .he)

        #expect(english.table == catalog.deletingPathExtension().lastPathComponent)
        #expect(String(localized: english) == "Close")
        #expect(String(localized: hebrew) == "סגירה")
    }

    @Test func `a word with a value in it holds the value in every language`() {
        let name = "trips.csv"
        func gone(_ language: Language) -> String {
            String(localized: Language.word(
                "“%@” is gone.", [.he: "“\(name)” איננו."], english: "“\(name)” is gone.", in: language,
            ))
        }

        #expect(gone(.en) == "“trips.csv” is gone.")
        #expect(gone(.he) == "“trips.csv” איננו.")
    }

    private func close(in language: Language, appHas tables: [String: String]) throws -> String {
        try shown(Language.word("Close", [.he: "סגירה"], in: language), "Close", in: language, appHas: tables)
    }

    /// An app's catalog, compiled: a folder a language, each with its table. What is shown for `word`, under `key`,
    /// with the app running in `language`.
    private func shown(
        _ word: LocalizedStringResource, _ key: StaticString, in language: Language, appHas tables: [String: String],
    ) throws -> String {
        let app = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).bundle")
        defer { try? FileManager.default.removeItem(at: app) }
        for (code, line) in tables {
            let folder = app.appending(path: "\(code).lproj")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try line.write(to: folder.appending(path: "Shadowfax.strings"), atomically: true, encoding: .utf8)
        }
        return String(localized: LocalizedStringResource(
            key, defaultValue: word.defaultValue, table: word.table,
            locale: Locale(identifier: language.rawValue), bundle: .atURL(app),
        ))
    }

    @Test func `the app's own word wins in each language it gives it in`() throws {
        let both = ["en": "\"Close\" = \"Shut\";", "he": "\"Close\" = \"לסגור\";"]

        #expect(try close(in: .he, appHas: both) == "לסגור")
        #expect(try close(in: .en, appHas: both) == "Shut")
        #expect(try close(in: .he, appHas: ["en": "\"Close\" = \"Shut\";", "he": "\"Stop\" = \"x\";"]) == "סגירה")
    }

    @Test func `the app's own line for a word with a value in it holds the value`() throws {
        let name = "trips.csv"
        func gone(_ language: Language) throws -> String {
            let word = Language.word(
                "“%@” is gone.", [.he: "“\(name)” איננו."], english: "“\(name)” is gone.", in: language,
            )
            return try shown(word, "“%@” is gone.", in: language, appHas: [
                "en": "\"“%@” is gone.\" = \"Lost: %@\";",
                "he": "\"“%@” is gone.\" = \"אבד: %@\";",
            ])
        }

        #expect(try gone(.en) == "Lost: trips.csv")
        // Foundation sets a value apart in a Hebrew line, with U+2068 and U+2069.
        #expect(try gone(.he) == "אבד: \u{2068}trips.csv\u{2069}")
    }

    @Test func `a value in a Hebrew line is set apart once`() {
        let name = "trips.csv"
        let word = Language.word(
            "“%@” is gone.", [.he: "״\(name)״ איננו."], english: "“\(name)” is gone.", in: .he,
        )

        #expect(String(localized: word) == "״\u{2068}trips.csv\u{2069}״ איננו.")
    }

    /// Why an app gives a word it replaces in all its languages (docs/keeping-it-out.md, "Words of your own"): with no
    /// Hebrew table of its own, its English line is shown in Hebrew too, and the package's Hebrew is never asked.
    @Test func `an app's English line with no Hebrew table takes the Hebrew away`() throws {
        #expect(try close(in: .he, appHas: ["en": "\"Close\" = \"Shut\";"]) == "Shut")
    }

    /// A target with resources has a bundle of its own, and a build that links the package's object file without
    /// linking the product gets none copied: the app stops at the first use of it. So no target has any
    /// (docs/keeping-it-out.md, "Why the package carries no resources").
    @Test func `no target of the package has resources`() throws {
        let manifest = try String(contentsOf: repository.appending(path: "Package.swift"), encoding: .utf8)

        #expect(!manifest.contains("resources:"), "a target of the package may have no resources: see this test")
    }
}
