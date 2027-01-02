import Foundation

/// The languages the package's words are written in. A further one is a case here and one more word on each line of
/// every product's `Words.swift`: a test fails where a word lacks it.
package enum Language: String, CaseIterable, Sendable {
    case en, he

    /// The one the app runs in, read once per launch.
    package static let ofTheApp = Language(Bundle.main.preferredLocalizations)

    /// The first of an app's preferred localizations, by its language code, and English for one the package doesn't
    /// speak. Never the phone's own languages: an app with no Hebrew reads in English on a Hebrew phone.
    init(_ localizations: [String]) {
        var code = localizations.first.flatMap { Locale.Language(identifier: $0).languageCode?.identifier }
        if code == "iw" { // Hebrew's old code, which Foundation leaves as it is
            code = "he"
        }
        self = code.flatMap(Language.init(rawValue:)) ?? .en
    }

    /// Whether the app runs in a language that reads right to left, one the package speaks or not.
    package static let appReadsRightToLeft = readsRightToLeft(Bundle.main.preferredLocalizations)

    static func readsRightToLeft(_ localizations: [String]) -> Bool {
        localizations.first.map { Locale.Language(identifier: $0).characterDirection == .rightToLeft } ?? false
    }

    /// A word of the package's: the app's own, from its `Shadowfax` table under the English, and where the app has
    /// none, the one written here in `language`.
    ///
    /// - Parameters:
    ///   - key: The English.
    ///   - others: The word in every other language.
    ///   - english: The English with its values in it, for a text that holds some: the key has `%@` in their places.
    package static func word(
        _ key: StaticString,
        _ others: [Language: String.LocalizationValue],
        english: String.LocalizationValue? = nil,
        in language: Language = .ofTheApp,
    ) -> LocalizedStringResource {
        LocalizedStringResource(
            key,
            defaultValue: others[language] ?? english ?? String.LocalizationValue(key.description),
            table: "Shadowfax",
        )
    }
}

/// Every word the package shows, and nowhere else.
///
/// The package carries no resource bundle: an app that builds it without linking it in the usual way gets no bundle
/// copied, and code that looks for a missing one stops the app (docs/keeping-it-out.md). So the words are in the code,
/// in every language the package speaks, and each is looked up in the **app's** String Catalog named `Shadowfax`
/// first: an app replaces a word by giving it there, in each language the app has. `Shadowfax.xcstrings`, beside this
/// file, holds every line. The title an app can also give as `Shadowfax(title:)`.
enum Words {
    static var title: LocalizedStringResource {
        Language.word("Debug", [.he: "ניפוי באגים"])
    }

    /// The menu's close button, on an iOS before 26.
    static var close: LocalizedStringResource {
        Language.word("Close", [.he: "סגירה"])
    }

    static var noRows: LocalizedStringResource {
        Language.word("No rows yet", [.he: "אין עדיין שורות"])
    }

    static var noRowsDetail: LocalizedStringResource {
        Language.word("This build opens the menu, and the app hasn’t put anything in it.", [
            .he: "הגרסה הזו פותחת את התפריט, אבל האפליקציה עדיין לא הוסיפה לו דבר.",
        ])
    }

    static var tryAgain: LocalizedStringResource {
        Language.word("Try again", [.he: "ניסיון חוזר"])
    }

    static var done: LocalizedStringResource {
        Language.word("Done", [.he: "הסתיים"])
    }

    static var stop: LocalizedStringResource {
        Language.word("Stop", [.he: "עצירה"])
    }

    static var share: LocalizedStringResource {
        Language.word("Share", [.he: "שיתוף"])
    }

    static var ok: LocalizedStringResource {
        Language.word("OK", [.he: "אישור"])
    }

    static var missing: LocalizedStringResource {
        Language.word("Missing", [.he: "מה חסר"])
    }

    static var interrupted: LocalizedStringResource {
        Language.word("The app closed while this was running.", [.he: "האפליקציה נסגרה באמצע הפעולה."])
    }

    static var fileGone: LocalizedStringResource {
        Language.word("The file is gone.", [.he: "הקובץ כבר לא קיים."])
    }

    static var copy: LocalizedStringResource {
        Language.word("Copy", [.he: "העתקה"])
    }

    static var resetEverything: LocalizedStringResource {
        Language.word("Reset everything", [.he: "איפוס הכול"])
    }

    static var resetQuestion: LocalizedStringResource {
        Language.word("Reset everything?", [.he: "לאפס הכול?"])
    }

    static var resetDetail: LocalizedStringResource {
        Language.word("The menu’s switches go off, and the app resets what is its own.", [
            .he: "המתגים של התפריט ייכבו, והאפליקציה תאפס את מה ששייך לה.",
        ])
    }

    static var reset: LocalizedStringResource {
        Language.word("Reset", [.he: "איפוס"])
    }
}
