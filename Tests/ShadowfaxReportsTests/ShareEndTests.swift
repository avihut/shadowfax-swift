import Foundation
@testable import ShadowfaxReports
import Testing

/// What the composer is told of a share sheet's end.
@MainActor
struct ShareEndTests {
    private struct Failed: Error {}

    private final class Told {
        /// "sent", "closed" or "failed", one for each answer.
        var answers: [String] = []
    }

    private let told = Told()

    private func end() -> ShareEnd {
        let end = ShareEnd()
        end.answer = { [told] result in
            switch result {
            case .success(true): told.answers.append("sent")
            case .success(false): told.answers.append("closed")
            case .failure: told.answers.append("failed")
            }
        }
        return end
    }

    @Test(arguments: [
        (chose: false, completed: false, answer: "closed"),
        (true, true, "sent"),
    ])
    func `an end that is told is said once`(chose: Bool, completed: Bool, answer: String) {
        let end = end()

        #expect(!end.told(chose: chose, completed: completed, error: nil, isUp: true))
        end.sheetWent(showingAnother: false)

        #expect(told.answers == [answer])
    }

    @Test func `a back-out ends nothing, and a second action still does`() {
        let end = end()

        #expect(end.told(chose: true, completed: false, error: nil, isUp: true))
        #expect(told.answers.isEmpty)
        _ = end.told(chose: true, completed: true, error: nil, isUp: true)

        #expect(told.answers == ["sent"])
    }

    @Test func `a sheet that leaves with no end told sends nothing`() {
        let end = end()
        _ = end.told(chose: true, completed: false, error: nil, isUp: true)

        end.sheetWent(showingAnother: false)
        _ = end.told(chose: true, completed: true, error: nil, isUp: false)

        #expect(told.answers == ["closed"])
    }

    @Test func `an action that shows its own screen in the sheet's place is waited for`() {
        let end = end()

        end.sheetWent(showingAnother: true)
        #expect(told.answers.isEmpty)
        _ = end.told(chose: true, completed: true, error: nil, isUp: false)

        #expect(told.answers == ["sent"])
    }

    @Test(arguments: [true, false])
    func `an action's own Cancel is no failure`(isUp: Bool) {
        let end = end()
        let cancel = NSError(domain: NSCocoaErrorDomain, code: NSUserCancelledError)

        _ = end.told(chose: true, completed: false, error: cancel, isUp: isUp)
        end.sheetWent(showingAnother: false)

        #expect(told.answers == ["closed"])
    }

    @Test(arguments: [true, false])
    func `an action's error is said when the sheet ends`(byTheHandler: Bool) {
        let end = end()
        #expect(end.told(chose: true, completed: false, error: Failed(), isUp: true))

        if byTheHandler {
            _ = end.told(chose: false, completed: false, error: nil, isUp: true)
        } else {
            end.sheetWent(showingAnother: false)
        }

        #expect(told.answers == ["failed"])
    }
}
