import SwiftUI

/// How an action that didn't throw ended: done, or done with a list of what is missing, and either of them with a
/// file for the share sheet. An action that throws has failed.
///
/// ```swift
/// return .done
/// return .done(missing: ["Marmalade Pass"])
/// return .done(file: archive, removingAfterwards: true)
/// return .done(file: archive, removingAfterwards: true, missing: ["Marmalade Pass"])
/// ```
public struct ActionEnding: Sendable {
    let file: URL?
    let removingAfterwards: Bool
    let missing: [String]

    private init(file: URL? = nil, removingAfterwards: Bool = false, missing: [String] = []) {
        self.file = file
        self.removingAfterwards = removingAfterwards
        self.missing = missing
    }

    /// All of it is done.
    public static var done: ActionEnding {
        ActionEnding()
    }

    /// Done, but not all of it.
    ///
    /// - Parameter missing: The names of what was left out, shown as they are given.
    public static func done(missing: [String]) -> ActionEnding {
        ActionEnding(missing: missing)
    }

    /// Done, with a file to share.
    ///
    /// - Parameters:
    ///   - file: A file, by its full path. The row offers to share it.
    ///   - removingAfterwards: The package removes the file once the system says that its share sheet is done with it,
    ///     or when the action finishes it after Stop. Where the system never says so, the file stays. Say true only for
    ///     a file made for this one time, such as a copy in the temporary folder, and never for the app's own data or a
    ///     document of the person's. A folder is never removed.
    ///   - missing: The names of what was left out, shown as they are given. None, and all of it is there.
    public static func done(file: URL, removingAfterwards: Bool = false, missing: [String] = []) -> ActionEnding {
        ActionEnding(file: file, removingAfterwards: removingAfterwards, missing: missing)
    }
}

/// What an app decides for one error of an action: the words, and what follows.
///
/// ```swift
/// ActionRow("Export trips", id: "menu.export", onError: { error in
///     error is Outdated ? ActionFailure("Your data was rebuilt.", closesMenu: true, then: rebuild) : nil
/// }) { … }
/// ```
///
/// Nil from `onError`, and the row says the error's own words and nothing follows.
public struct ActionFailure {
    let words: LocalizedStringResource?
    let closesMenu: Bool
    let then: (@MainActor () -> Void)?

    /// - Parameters:
    ///   - words: What is said under the heading. The error's own words, when the app gives none.
    ///   - closesMenu: The menu closes, and the failure is said over the app.
    ///   - then: Run after that, such as rebuilding the screens. After Stop, nothing of this is asked or run.
    public init(
        _ words: LocalizedStringResource? = nil,
        closesMenu: Bool = false,
        then: (@MainActor () -> Void)? = nil,
    ) {
        self.words = words
        self.closesMenu = closesMenu
        self.then = then
    }
}
