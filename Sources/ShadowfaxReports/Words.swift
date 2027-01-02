import Foundation
import Shadowfax

/// Every word the composer and its menu row show, and nowhere else. Each is written and looked up as the core's are
/// (the core's `Words.swift`), and has its lines in the `Shadowfax.xcstrings` beside the core's sources.
///
/// The Hebrew is the lead's, and a second reader still looks it over.
enum ReportsWords {
    static var reportIssue: LocalizedStringResource {
        Language.word("Report an issue", [.he: "דיווח על בעיה"])
    }

    static var reportIssueDetail: LocalizedStringResource {
        Language.word("A picture of this screen, and what you add", [.he: "צילום של המסך הזה, ומה שיתווסף אליו"])
    }

    static var newReport: LocalizedStringResource {
        Language.word("New report", [.he: "דיווח חדש"])
    }

    static var to: LocalizedStringResource {
        Language.word("To", [.he: "אל"])
    }

    static var share: LocalizedStringResource {
        Language.word("Share", [.he: "שיתוף"])
    }

    static var prompt: LocalizedStringResource {
        Language.word("What happened? What did you expect?", [.he: "מה קרה? מה היה אמור לקרות?"])
    }

    static var send: LocalizedStringResource {
        Language.word("Send", [.he: "שליחה"])
    }

    static var cancel: LocalizedStringResource {
        Language.word("Cancel", [.he: "ביטול"])
    }

    static var asCaptured: LocalizedStringResource {
        Language.word("As captured", [.he: "המסך כפי שצולם"])
    }

    static var details: LocalizedStringResource {
        Language.word("Details", [.he: "פרטים"])
    }

    static var open: LocalizedStringResource {
        Language.word("Open", [.he: "פתיחה"])
    }

    static func open(_ title: String) -> LocalizedStringResource {
        Language.word("Open %@", [.he: "פתיחה: \(title)"], english: "Open \(title)")
    }

    static func remove(_ title: String) -> LocalizedStringResource {
        Language.word("Remove %@", [.he: "הסרה: \(title)"], english: "Remove \(title)")
    }

    static var gettingReady: LocalizedStringResource {
        Language.word("Getting this ready…", [.he: "בהכנה…"])
    }

    static var failed: LocalizedStringResource {
        Language.word("This couldn’t be made, so it won’t be sent.", [.he: "יצירת החלק הזה נכשלה, ולכן הוא לא יישלח."])
    }

    static func unreadable(_ title: String) -> LocalizedStringResource {
        Language.word("“%@” couldn’t be read.", [
            .he: "לא ניתן לקרוא את ״\(title)״.",
        ], english: "“\(title)” couldn’t be read.")
    }

    static var nothingYet: LocalizedStringResource {
        Language.word("There is nothing to send yet. Write a line.", [.he: "אין עדיין מה לשלוח. מספיקה שורה אחת."])
    }

    static func onePart(_ size: String) -> LocalizedStringResource {
        Language.word("1 part, %@.", [.he: "חלק אחד, \(size)."], english: "1 part, \(size).")
    }

    static func parts(_ count: Int, _ size: String) -> LocalizedStringResource {
        Language.word("%lld parts, %@.", [
            .he: "\(count) חלקים, \(size).",
        ], english: "\(count) parts, \(size).")
    }

    static func goesToo(_ model: String, _ system: String) -> LocalizedStringResource {
        Language.word("The iPhone model (%@), %@ and the date go with it.", [
            .he: "עם הדיווח נשלחים גם התאריך, דגם המכשיר (\(model)) וגרסת המערכת (\(system)).",
        ], english: "The iPhone model (\(model)), \(system) and the date go with it.")
    }

    static var staysHere: LocalizedStringResource {
        Language.word("Nothing leaves this phone until you tap Send.", [
            .he: "שום דבר לא יוצא מהטלפון לפני לחיצה על ״שליחה״.",
        ])
    }

    static var sending: LocalizedStringResource {
        Language.word("Sending", [.he: "השליחה מתבצעת"])
    }

    static var stop: LocalizedStringResource {
        Language.word("Stop", [.he: "עצירה"])
    }

    static var sent: LocalizedStringResource {
        Language.word("Report sent", [.he: "הדיווח נשלח"])
    }

    static var sentDetail: LocalizedStringResource {
        Language.word("It went through the share sheet.", [.he: "הדיווח עבר דרך חלון השיתוף."])
    }

    static var done: LocalizedStringResource {
        Language.word("Done (button)", [.he: "סיום"], english: "Done")
    }

    static var notSent: LocalizedStringResource {
        Language.word("Not sent", [.he: "לא נשלח"])
    }

    static var notSentDetail: LocalizedStringResource {
        Language.word("Nothing was sent, and the report is still here.", [.he: "שום דבר לא נשלח, והדיווח עדיין כאן."])
    }

    static var tryAgain: LocalizedStringResource {
        Language.word("Try again", [.he: "ניסיון חוזר"])
    }

    static var back: LocalizedStringResource {
        Language.word("Back to the report", [.he: "חזרה לדיווח"])
    }
}
