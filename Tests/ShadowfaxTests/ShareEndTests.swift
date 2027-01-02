@testable import Shadowfax
import Testing

/// What a share sheet's end does to its window and to the file.
@MainActor
struct ShareEndTests {
    private final class Count {
        var windows = 0
        var closed = 0
    }

    private let count = Count()

    private func end() -> ShareEnd {
        ShareEnd(removeWindow: { [count] in count.windows += 1 }, closed: { [count] in count.closed += 1 })
    }

    /// Closed with nothing chosen, an action done, and an action given up that took the sheet with it.
    @Test(arguments: [
        (chose: false, completed: false, isUp: true),
        (true, true, true),
        (true, false, false),
    ])
    func `an end that is told takes the window and runs closed, once`(chose: Bool, completed: Bool, isUp: Bool) {
        let end = end()

        #expect(!end.told(chose: chose, completed: completed, isUp: isUp))
        end.sheetWent(showingAnother: false)
        _ = end.told(chose: chose, completed: completed, isUp: isUp)

        #expect(count.windows == 1)
        #expect(count.closed == 1)
    }

    @Test func `a back-out ends nothing, and the handler is to be set again`() {
        let end = end()

        #expect(end.told(chose: true, completed: false, isUp: true))

        #expect(count.windows == 0)
        #expect(count.closed == 0)
    }

    @Test func `after a back-out, a second action ends it`() {
        let end = end()
        _ = end.told(chose: true, completed: false, isUp: true)

        _ = end.told(chose: true, completed: true, isUp: true)

        #expect(count.windows == 1)
        #expect(count.closed == 1)
    }

    @Test func `a sheet that leaves with no end told takes the window and leaves the file`() {
        let end = end()
        _ = end.told(chose: true, completed: false, isUp: true)

        end.sheetWent(showingAnother: false)

        #expect(count.windows == 1)
        #expect(count.closed == 0)
    }

    @Test func `an action that shows its own screen in the sheet's place keeps the window until the end`() {
        let end = end()

        end.sheetWent(showingAnother: true)
        #expect(count.windows == 0)
        _ = end.told(chose: true, completed: true, isUp: false)

        #expect(count.windows == 1)
        #expect(count.closed == 1)
    }

    @Test func `an end told after the sheet has left runs closed, and takes no window again`() {
        let end = end()
        end.sheetWent(showingAnother: false)

        _ = end.told(chose: true, completed: true, isUp: false)

        #expect(count.windows == 1)
        #expect(count.closed == 1)
    }
}
