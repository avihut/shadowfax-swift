import Foundation
@testable import Shadowfax
import Testing

/// Writes down what the core tells an extension.
@MainActor
private final class Heard: DebugExtension {
    var calls: [String] = []
    var whileOpening: @MainActor () -> Void = {}

    func menuWillOpen() {
        calls.append("will open")
        whileOpening()
    }

    func menuDidClose() {
        calls.append("did close")
    }

    func collect(into report: inout ReportDraft) {
        report.add("Heard", "\(calls.count) calls")
    }
}

/// A lock that has its answer at once, from a phone that says `kind`. With none, the answer never comes.
@MainActor
private func lock(_ kind: InstallKind?) -> SecondLock {
    SecondLock(startsForCustomers: false, source: SecondLock.Source(
        atOnce: { kind },
        asked: { nil },
        center: NotificationCenter(),
        cameToFront: Notification.Name("test.cameToFront"),
        log: ShutLog { _ in },
    ))
}

@MainActor
struct MenuCallsTests {
    private let heard = Heard()

    private func menu(_ kind: InstallKind? = .simulator) -> Shadowfax {
        Shadowfax(title: nil, lock: lock(kind)) { heard }
    }

    @Test func `it hears that the menu will open before it is up, and that it closed before what close was given`() {
        let menu = menu()
        menu.present = { [heard] _ in
            heard.calls.append("up")
            return NSObject()
        }
        menu.attach()

        menu.open()
        menu.open() // one is up already
        menu.close { [heard] in heard.calls.append("then") }
        menu.closed()

        #expect(heard.calls == ["will open", "up", "did close", "then"])
    }

    @Test func `where no menu comes up, it hears both`() {
        let menu = menu()
        menu.present = { _ in nil }
        menu.attach()

        menu.open()

        #expect(heard.calls == ["will open", "did close"])
    }

    @Test(arguments: [InstallKind.appStore, nil])
    func `where nothing may open, it hears neither`(kind: InstallKind?) {
        let menu = menu(kind)
        menu.present = { _ in NSObject() }

        menu.open() // not attached
        menu.attach()
        menu.open() // a customer's install, or no answer

        #expect(heard.calls.isEmpty)
    }

    @Test func `an open asked for while it is told of one opens no second menu`() {
        let menu = menu()
        var shown = 0
        menu.present = { _ in
            shown += 1
            return NSObject()
        }
        heard.whileOpening = { [weak menu] in menu?.open() }
        menu.attach()

        menu.open()

        #expect(shown == 1)
        #expect(heard.calls == ["will open"])
    }

    @Test func `a report gets what it starts with and then each extension's, nothing in a customer's install`() {
        var start = ReportDraft()
        start.add("First", "1")
        let open = menu()
        let shut = menu(.appStore)
        open.attach()
        shut.attach()

        #expect(open.reportDraft(startingWith: start).parts.map(\.title) == ["First", "Heard"])
        #expect(shut.reportDraft(startingWith: start).parts.map(\.title) == ["First"])
    }
}
