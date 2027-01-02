import Foundation
@testable import Shadowfax
@testable import ShadowfaxReports

// The one name and no more: all of SwiftUI brings a second `Picture`.
import struct SwiftUI.EnvironmentValues
import Testing

/// A picture as the fake screen takes it, so that a test can see whether anything still holds it.
private final class Shot: Sendable {
    let number: Int

    init(_ number: Int) {
        self.number = number
    }
}

/// Stands in for the phone's screen: numbers each picture it takes, and keeps what it was asked to open.
@MainActor
private final class FakeScreen {
    private(set) var pictures = 0
    private(set) weak var last: Shot?
    var isFree = true
    private(set) var opened: [ReportRequest] = []

    var stage: ReportStage {
        ReportStage(
            take: { [unowned self] in
                pictures += 1
                let shot = Shot(pictures)
                last = shot
                return { Data("\(shot.number)".utf8) }
            },
            isFree: { [unowned self] in isFree },
            open: { [unowned self] _, request in opened.append(request) },
        )
    }
}

private func number(_ picture: Picture?) async -> String? {
    await picture?().flatMap { String(bytes: $0, encoding: .utf8) }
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
struct ReportsTests {
    private let screen = FakeScreen()

    /// A menu with the row, attached, whose sheet is nothing.
    private func menu(_ reports: Reports, _ kind: InstallKind? = .simulator) -> Shadowfax {
        let menu = Shadowfax(title: nil, lock: lock(kind)) { reports }
        menu.present = { _ in NSObject() }
        menu.attach()
        return menu
    }

    @Test func `the row's picture is the one from the opening, and in a live menu a new one`() async {
        let reports = Reports(stage: screen.stage)
        let menu = menu(reports)

        menu.open()
        #expect(await number(reports.held.pictureForRow()) == "1")
        menu.closed()

        menu.sheet(heights: [.medium], liveBehindLowest: true)
        menu.open()
        #expect(await number(reports.held.pictureForRow()) == "3")
    }

    @Test func `nothing is held once the menu has closed`() {
        let reports = Reports(stage: screen.stage)
        let menu = menu(reports)

        menu.open()
        #expect(screen.last?.number == 1)
        menu.closed()

        #expect(screen.last == nil)
        #expect(screen.opened.isEmpty)
    }

    @Test func `what the row sees of the app is kept only while the menu is up`() {
        let reports = Reports(stage: screen.stage)
        let menu = menu(reports)
        reports.held.saw(EnvironmentValues())
        #expect(reports.held.environment == nil)

        menu.open()
        reports.held.saw(EnvironmentValues())
        #expect(reports.held.environment != nil)

        menu.closed()
        #expect(reports.held.environment == nil)
        // The row, drawn once more on its way out.
        reports.held.saw(EnvironmentValues())
        #expect(reports.held.environment == nil)
    }

    @Test(arguments: [InstallKind.appStore, nil])
    func `where the second lock has not opened, report does nothing and takes nothing`(kind: InstallKind?) {
        let menu = menu(Reports(stage: screen.stage), kind)

        #expect(!menu.report("x"))

        #expect(screen.pictures == 0)
        #expect(screen.opened.isEmpty)
    }

    @Test func `a menu that doesn't list the row opens no composer`() {
        let menu = Shadowfax(startsForCustomers: true) {}
        menu.attach()

        #expect(!menu.report("x"))
    }

    @Test func `report opens the composer with the words, the text and a picture of now`() async throws {
        let menu = menu(Reports(stage: screen.stage))

        #expect(menu.report("Too long", attaching: "trip 4"))

        let request = try #require(screen.opened.first)
        #expect(request.message == "Too long")
        #expect(request.attached == "trip 4")
        #expect(await number(request.picture) == "1")

        screen.isFree = false // a composer is up
        #expect(!menu.report())
        #expect(screen.pictures == 1)
        #expect(screen.opened.count == 1)
    }

    @Test func `with the menu up, the picture is taken at the call, and the composer opens once it has closed`() async {
        let reports = Reports(stage: screen.stage)
        let menu = menu(reports)
        menu.open() // the first picture

        #expect(menu.report())
        #expect(screen.pictures == 2)
        #expect(screen.opened.isEmpty)
        menu.closed()

        #expect(screen.opened.count == 1)
        #expect(await number(screen.opened.first?.picture) == "2")
        #expect(await number(reports.held.picture) == nil)
    }
}
