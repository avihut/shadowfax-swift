import XCTest

/// A close with steps to run after it, asked for while something of a row's is still on its way out.
@MainActor
extension ParityTaps {
    func testCloseThenTheStepsRunOnceTenTimesInARow() {
        let app = launched("-TrailLogCloseSteps", "YES")
        let close = app.buttons["menu.close"]
        let count = app.staticTexts["menu.closeSteps.count"]
        for round in 1 ... 11 {
            openByShake(app)
            XCTAssertTrue(count.waitForExistence(timeout: 10))
            XCTAssertEqual(count.label, "Steps ran \(round - 1) times", "after round \(round - 1)")
            if round == 11 {
                break
            }
            app.buttons["menu.closeSteps"].tap()
            let run = app.buttons["menu.closeSteps.confirm"].firstMatch
            XCTAssertTrue(run.waitForExistence(timeout: 10), "round \(round): no question")
            run.tap()
            XCTAssertTrue(close.waitForNonExistence(timeout: 20), "round \(round): the menu did not close in time")
        }
    }

    /// The one case where the menu asks UIKit to wait, and UIKit answers no and tells of the end all the same.
    func testACloseJustAfterASheetsButtonWaitsForTheSheetAndRunsTheStepsOnce() {
        let app = launched("-TrailLogCloseSteps", "YES")
        openByShake(app)
        let row = app.buttons["menu.closeLater"]
        scroll(app, to: row)
        row.tap()
        let go = app.buttons["closeLater.go"]
        XCTAssertTrue(go.waitForExistence(timeout: 10))
        pause() // for the sheet to come to rest

        go.tap()

        XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 20), "the menu did not close")
        pause() // a second run of the steps would have come by now
        openByShake(app)
        let count = app.staticTexts["menu.closeSteps.count"]
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        XCTAssertEqual(count.label, "Steps ran 1 times")
        let waited = app.staticTexts["menu.closeSteps.waited"].label
        note("close-from-a-sheet", waited)
        // No wait for the sheet is next to no time. Under 5 s is well under the limit of ten, so that it still tells
        // iOS's word from the limit.
        let milliseconds = Int(waited.filter(\.isNumber)) ?? 0
        XCTAssertGreaterThan(milliseconds, 300, "the menu did not wait for the sheet")
        XCTAssertLessThan(milliseconds, 5000, "the menu left by the limit, or near it, and not by iOS's word")
    }
}
