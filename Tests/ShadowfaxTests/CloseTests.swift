@testable import Shadowfax
import Testing

/// Stands in for the limit of a wait, which passes when the test says so.
@MainActor
private final class Limit {
    private(set) var started = 0
    private(set) var running = 0
    private var end: AsyncStream<Void>.Continuation?

    func wait() async {
        let (stream, end) = AsyncStream.makeStream(of: Void.self)
        self.end = end
        started += 1
        running += 1
        for await _ in stream {
            break
        }
        running -= 1
    }

    func pass() async {
        await settle()
        end?.yield()
        await settle()
    }
}

/// Stands in for the menu's window while a question is still closing. What UIKit's transition was handed to run at
/// its end is kept until the test ends the transition, or never does.
@MainActor
private final class Closing: MenuOnScreen {
    let limit = Limit()
    let departure: Departure
    let isLeaving = false
    /// How often the menu was taken off the screen.
    private(set) var left = 0
    private var isInTransition = true
    private var completions: [@Sendable () -> Void] = []

    init(_ menu: Shadowfax) {
        departure = Departure { [limit] in await limit.wait() }
        departure.steps = { [weak self, weak menu] in
            self?.left += 1
            menu?.closed()
        }
        menu.present = { [unowned self] _ in self }
        menu.attach()
        menu.open()
    }

    func close() {
        guard isInTransition else { return departure.leave() }
        departure.wait { done in
            completions.append(done)
        } then: { [weak self] in
            self?.close()
        }
    }

    /// The transition ends, and UIKit runs what it was handed.
    func endTransition() async {
        isInTransition = false
        for completion in completions {
            completion()
        }
        completions = []
        await settle()
    }
}

@MainActor
struct CloseTests {
    private let stage = Stage()

    @Test func `with no menu up, what was given runs before close returns`() {
        let menu = Shadowfax(startsForCustomers: true) {}
        stage.attach(menu)
        var ran = 0

        menu.close { ran += 1 }

        #expect(ran == 1)
        #expect(stage.asked == 0)
    }

    @Test func `with the menu up, it runs once the menu has left the screen, and not before`() {
        let menu = Shadowfax(startsForCustomers: true) {}
        stage.attach(menu)
        menu.open()
        var ran: [Int] = []

        menu.close { ran.append(1) }
        menu.close { ran.append(2) }

        #expect(ran.isEmpty)
        #expect(stage.asked == 2)
        stage.gone()
        #expect(ran == [1, 2])
        stage.gone() // and never again
        #expect(ran == [1, 2])
    }

    @Test func `what runs after the close may open the menu again`() {
        let menu = Shadowfax(startsForCustomers: true) {}
        stage.attach(menu)
        menu.open()

        menu.close { menu.open() }
        stage.gone()

        #expect(stage.shown == 2)
        #expect(menu.presented != nil)
    }

    @Test func `close alone asks the menu to leave`() {
        let menu = Shadowfax(startsForCustomers: true) {}
        stage.attach(menu)
        menu.open()

        menu.close()

        #expect(stage.asked == 1)
    }

    @Test func `the completion closes the menu, and the limit is put away`() async {
        let menu = Shadowfax(startsForCustomers: true) {}
        let window = Closing(menu)
        var ran: [Int] = []

        menu.close { ran.append(1) }
        menu.close { ran.append(2) }
        await settle()

        #expect(window.left == 0)
        #expect(window.limit.started == 1) // a second close starts no second limit
        await window.endTransition()
        #expect(window.left == 1)
        #expect(ran == [1, 2])
        #expect(menu.presented == nil)
        #expect(window.limit.running == 0)
    }

    @Test func `with no completion, the menu closes at the limit`() async {
        let menu = Shadowfax(startsForCustomers: true) {}
        let window = Closing(menu)
        var ran: [Int] = []

        menu.close { ran.append(1) }
        menu.close { ran.append(2) }
        await window.limit.pass()

        #expect(window.left == 1)
        #expect(ran == [1, 2])
        #expect(menu.presented == nil)
        #expect(window.limit.running == 0)
    }

    @Test func `a completion that comes after the limit does nothing`() async {
        let menu = Shadowfax(startsForCustomers: true) {}
        let window = Closing(menu)
        var ran = 0

        menu.close { ran += 1 }
        await window.limit.pass()
        await window.endTransition()

        #expect(window.left == 1)
        #expect(ran == 1)
    }

    @Test func `a completion that comes after the person has closed the menu does nothing`() async {
        let menu = Shadowfax(startsForCustomers: true) {}
        let window = Closing(menu)
        var ran = 0

        menu.close { ran += 1 }
        await settle()
        window.departure.leave() // the sheet's own dismissal
        await settle()
        #expect(window.limit.running == 0)
        await window.endTransition()

        #expect(window.left == 1)
        #expect(ran == 1)
    }
}
