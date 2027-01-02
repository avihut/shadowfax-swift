import Foundation

/// The end of a share sheet, as the composer is told it: once. The sheet may say it twice, or not at all.
@MainActor
final class ShareEnd {
    /// Nil once it has run.
    var answer: (@MainActor (Result<Bool, any Error>) -> Void)?
    /// What an action ended in while the sheet stayed up.
    private var failure: (any Error)?

    /// What UIKit's handler was told.
    ///
    /// - Returns: Whether it was a back-out from an action, with the sheet still up: nothing has ended, and the
    ///   handler is to be set again.
    func told(chose: Bool, completed: Bool, error: (any Error)?, isUp: Bool) -> Bool {
        // An action that tells its own Cancel as an error is the person changing their mind, and no failure.
        let error = (error as? CocoaError)?.code == .userCancelled ? nil : error
        if chose, !completed, isUp {
            failure = error ?? failure
            return true
        }
        if let error = error ?? (completed ? nil : failure) {
            give(.failure(error))
        } else {
            give(.success(completed))
        }
        return false
    }

    /// The sheet has left the screen. Where no end was told, nothing is known to have been sent.
    ///
    /// - Parameter showingAnother: Whether what the sheet was shown from shows another screen by then. An action may
    ///   take the sheet away to show its own: the end is waited for then.
    func sheetWent(showingAnother: Bool) {
        if !showingAnother {
            give(failure.map { .failure($0) } ?? .success(false))
        }
    }

    /// Answers, where that hasn't been done.
    func give(_ result: Result<Bool, any Error>) {
        let answer = answer
        self.answer = nil
        answer?(result)
    }
}
