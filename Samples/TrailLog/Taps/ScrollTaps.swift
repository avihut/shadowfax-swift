// iOS 18 presses a button in a sheet's scroll view that a scroll began on. So the menu is scrolled from each kind of
// button a row has: the list moves, nothing is run, stopped or opened, and a plain press still works.
import XCTest

final class ScrollTaps: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }
}

@MainActor
extension XCTestCase {
    /// A slow drag up the page from the middle of `element`, as the report is dragged (`ReportHands`): no hold, so
    /// that the finger ends on what it began on, which has come up with it.
    func dragUp(_ app: XCUIApplication, from element: XCUIElement) {
        let frame = element.frame
        let start = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX, dy: frame.midY))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -150)),
            withVelocity: .slow, thenHoldForDuration: 0,
        )
        pause() // for what the drag would set off
    }
}

@MainActor
extension ScrollTaps {
    func testAScrollFromARowDoesNotRunIt() {
        let app = launchedToScroll()
        let row = app.buttons["menu.counted"]
        scrollMenu(app, from: row, "a row")
        row.tap()
        expectTally(app, "Ran 1, stopped 0")
    }

    func testAScrollFromADoneRowDoesNotRunItAgain() {
        let app = launchedToScroll()
        let row = app.buttons["menu.counted"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        expectTally(app, "Ran 1, stopped 0")
        scrollMenu(app, from: row, "a done row")
        row.tap()
        expectTally(app, "Ran 2, stopped 0")
    }

    func testAScrollFromTryAgainDoesNotTryAgain() {
        let app = launchedToScroll()
        let row = app.buttons["menu.refused"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        let again = app.buttons["menu.refused.retry"]
        XCTAssertTrue(again.waitForExistence(timeout: 20))
        scrollMenu(app, from: again, "Try again")
        again.tap()
        expectTally(app, "Ran 2, stopped 0")
    }

    func testAScrollFromStopDoesNotStop() {
        let app = launchedToScroll()
        let row = app.buttons["menu.waiting"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        let stop = app.buttons["menu.waiting.stop"]
        XCTAssertTrue(stop.waitForExistence(timeout: 20))
        scrollMenu(app, from: stop, "Stop")
        stop.tap()
        expectTally(app, "Ran 1, stopped 1")
    }

    func testAScrollFromShareOpensNothing() {
        let app = launchedToScroll()
        let row = app.buttons["menu.written"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        let share = app.buttons["menu.written.share"]
        XCTAssertTrue(share.waitForExistence(timeout: 20))
        scrollMenu(app, from: share, "Share")
        share.tap()
        closeShareSheet(app) // which holds that it came
    }

    private func launchedToScroll() -> XCUIApplication {
        let app = launched("-TrailLogScroll", "YES", "-TrailLogNoRows", "YES")
        openByShake(app)
        return app
    }

    private func expectTally(_ app: XCUIApplication, _ words: String) {
        let tally = app.staticTexts["menu.tally"]
        XCTAssertTrue(says(tally, words), tally.label)
    }

    /// Scrolls the menu from `control`, writes down what that did, and holds that the list moved and that nothing
    /// else happened.
    private func scrollMenu(_ app: XCUIApplication, from control: XCUIElement, _ what: String) {
        XCTAssertTrue(control.waitForExistence(timeout: 10))
        let tally = app.staticTexts["menu.tally"]
        let before = tally.label, top = tally.frame.minY
        dragUp(app, from: control)
        if app.otherElements["ActivityListView"].exists {
            note("scroll-menu", "from \(what): a share sheet opened")
            picture("scroll-opened-a-sheet")
            XCTFail("the scroll from \(what) opened a share sheet")
        }
        let moved = Int(top - tally.frame.minY), after = tally.label
        note("scroll-menu", "from \(what): the list moved \(moved) points; before: \(before); after: \(after)")
        XCTAssertGreaterThan(moved, 50, "the list didn't scroll, so this shows nothing")
        XCTAssertEqual(after, before, "the scroll from \(what) pressed it")
    }
}

@MainActor
extension ScrollTaps {
    /// The control: the same drag from a button in a sheet's scroll view presses it on iOS 18, which is what shows
    /// that the tests above would have seen a press.
    func testTheSameDragPressesAButtonInASheetsScrollViewOnIOS18() throws {
        if #available(iOS 26, *) {
            throw XCTSkip("the fault is iOS 18's own")
        }
        let app = launched("-TrailLogScrollSheet", "YES")
        let card = app.buttons["scrollPage.card"]
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        pause() // for the sheet to come to rest
        let pressed = app.staticTexts["scrollPage.pressed"]
        XCTAssertEqual(pressed.label, "Pressed 0")
        let top = pressed.frame.minY
        dragUp(app, from: card)
        let moved = Int(top - pressed.frame.minY)
        note("scroll-control", "from a button in a sheet: the page moved \(moved) points; \(pressed.label)")
        picture("scroll-control")
        XCTAssertEqual(pressed.label, "Pressed 1", "the drag didn't press, so the tests above show nothing")
    }
}
