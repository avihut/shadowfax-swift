import XCTest

/// The ways a report is left: out of the share sheet, and by a swipe.
@MainActor
extension ReportTaps {
    func testBackingOutOfSavingToFilesAndClosingTheShareSheetLeavesTheReportWhole() {
        let app = launched()
        openComposer(app)
        let words = element(app, "composer.words")
        type("abc", into: words, of: app)
        send(app)
        let sheet = app.otherElements["ActivityListView"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 30))
        pause()
        let save = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Save to Files'")).firstMatch
        for _ in 1 ... 4 where !(save.exists && save.isHittable) {
            sheet.swipeUp()
        }
        XCTAssertTrue(save.waitForExistence(timeout: 10), "no Save to Files in the share sheet")
        save.tap()
        // The Files sheet's own Cancel. It is another process's, so it is looked for by its words.
        let cancel = app.buttons.matching(NSPredicate(format: "label == 'Cancel'")).firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 30), "no Cancel in Save to Files")
        pause()
        cancel.tap()
        pause()
        picture("composer-after-the-back-out")
        // Some versions of iOS take the share sheet away with it.
        if sheet.waitForExistence(timeout: 5) {
            closeShareSheet(app)
        }

        XCTAssertTrue(element(app, "composer.send").waitForExistence(timeout: 20), "not back at the report")
        XCTAssertEqual(words.value as? String, "abc")
        XCTAssertTrue(element(app, "composer.part.1.open").exists, "a part is gone")
    }

    func testASwipeClosesTheComposerOnlyWhileNothingIsWritten() {
        let app = launched()
        openComposer(app)
        let send = element(app, "composer.send")
        let swipeItAway = {
            app.navigationBars["New report"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))
                .press(
                    forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)),
                )
        }
        swipeItAway()
        XCTAssertTrue(send.waitForNonExistence(timeout: 10), "a swipe did not close an empty report")
        XCTAssertTrue(waitForNoReportFolders(), "nothing is left: \(reportFolders())")

        openComposer(app)
        let words = element(app, "composer.words")
        type("abc", into: words, of: app)
        swipeItAway()
        pause() // a sheet on its way out would be gone by now
        XCTAssertTrue(send.exists, "a swipe took the report with its words")
        XCTAssertEqual(words.value as? String, "abc")
    }
}
