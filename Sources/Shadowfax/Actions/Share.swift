import Foundation

public extension Shadowfax {
    /// Puts up the system's share sheet for a file, over whatever is up: a screen, a sheet, the menu itself. For an
    /// app that shares a file from outside the menu. It also works while no scene of the app is in front, and the
    /// sheet is then there when one is.
    ///
    /// - Parameters:
    ///   - file: The file, by its full path.
    ///   - removingAfterwards: The package removes the file once the system says that the sheet is done with it. Where
    ///     it never says so, the file stays. Say true only for a file made for this one time, such as a copy in the
    ///     temporary folder, and never for the app's own data or a document of the person's. A folder is never removed.
    /// - Returns: False when there is nothing to show the sheet from, or no file: nothing was shown, and nothing is
    ///   removed. False too where the menu would stay shut: before it is attached to a view, in a customer's install
    ///   (unless it was made with `startsForCustomers: true`), and while the package doesn't know yet which install
    ///   this is.
    @discardableResult
    func share(_ file: URL, removingAfterwards: Bool = false) -> Bool {
        share(file, removingAfterwards: removingAfterwards, show: ShareSheet.show)
    }
}

extension Shadowfax {
    /// With the sheet handed in, so that a test can close it.
    func share(
        _ file: URL,
        removingAfterwards: Bool,
        show: (URL, _ closed: @escaping @MainActor () -> Void) -> Bool,
    ) -> Bool {
        guard mayStart else { return false }
        return show(file) {
            if removingAfterwards {
                remove(handedOver: file)
            }
        }
    }
}
