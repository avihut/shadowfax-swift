import notify
import XCTest

/// A share sheet that the person backs out of an action of: the sheet stays, and closing it later has to leave the
/// app as it was, with nothing of the package's over it.
@MainActor
extension ParityTaps {
    func testTheAppTakesATapAfterABackOutFromARowsShareSheet() {
        let app = launchedToExport()
        let share = app.buttons["menu.export.share"]
        XCTAssertTrue(share.waitForExistence(timeout: 30))
        share.tap()
        backOutOfSavingToFiles(app)

        app.buttons["menu.close"].tap()
        XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 10), "the tap on the menu didn't land")
        expectTheAppTakesATap(app)
    }

    func testTheAppTakesATapAfterABackOutFromAnEndingSaidOverIt() {
        let app = launchedToExport()
        app.buttons["menu.close"].tap()
        XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 20))
        let share = app.buttons["menu.export.alert.share"].firstMatch
        XCTAssertTrue(share.waitForExistence(timeout: 40))
        share.tap()
        backOutOfSavingToFiles(app)

        expectTheAppTakesATap(app)
    }

    func testAFileThatAnActionSharesIsSavedWholeBeforeOursIsRemoved() {
        let app = sharingByItself(.menuUp)
        chooseSaveToFiles(app)
        saveThere(app)
        app.buttons["menu.close"].tap()
        XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 10), "the tap on the menu didn't land")
        expectTheFile(app, "ours: gone; saved: whole")
        expectTheAppTakesATap(app)
    }

    func testAFileSharedWithTheMenuClosedIsSavedWhole() {
        let app = sharingByItself(.menuClosed)
        chooseSaveToFiles(app)
        saveThere(app)
        expectTheFile(app, "ours: gone; saved: whole")
        expectTheAppTakesATap(app)
    }

    func testAFileSharedAsTheAppComesBackIsSavedWhole() {
        let app = sharingByItself(.appAway)
        chooseSaveToFiles(app)
        saveThere(app)
        expectTheFile(app, "ours: gone; saved: whole")
        expectTheAppTakesATap(app)
    }

    func testASecondActionAfterABackOutWorksAndEndsTheShareSheet() {
        let app = sharingByItself(.menuClosed)
        chooseSaveToFiles(app)
        cancelThere(app)
        chooseSaveToFiles(app)
        saveThere(app)
        expectTheFile(app, "ours: gone; saved: whole")
        expectTheAppTakesATap(app)
    }

    /// Red on the file alone means that UIKit told of no end as the sheet closed, and the file was kept.
    func testAFileIsRemovedWhenTheShareSheetIsClosedAfterABackOut() {
        let app = sharingByItself(.menuClosed)
        backOutOfSavingToFiles(app)
        expectTheFile(app, "ours: gone; saved: none")
        expectTheAppTakesATap(app)
    }

    /// What the app is doing when an action shares its file.
    private enum Meanwhile {
        case menuUp, menuClosed, appAway
    }

    private func sharingByItself(_ meanwhile: Meanwhile) -> XCUIApplication {
        let app = launched("-TrailLogShareRow", "YES")
        openByShake(app)
        pressRow("menu.shareByItself", in: app)
        // Its action is handed no progress, so the row has no Stop: while it runs it is a spinner by the row's id.
        XCTAssertTrue(app.activityIndicators["menu.shareByItself"].waitForExistence(timeout: 10))
        if meanwhile != .menuUp {
            app.buttons["menu.close"].tap()
            XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 20))
        }
        pause() // for the action to be listening
        if meanwhile == .appAway {
            XCUIDevice.shared.press(.home)
            pause()
            app.activate()
        }
        notify_post("TrailLog.share")
        return app
    }

    private func launchedToExport() -> XCUIApplication {
        let app = launched("-TrailLogExportSeconds", "2")
        openByShake(app)
        pressRow("menu.export", in: app)
        return app
    }

    /// Where an earlier test ended the app while the row's action ran, the row says so and is no button: its Try again
    /// is pressed then.
    private func pressRow(_ id: String, in app: XCUIApplication) {
        let row = element(app, id)
        scroll(app, to: row)
        let retry = app.buttons["\(id).retry"]
        if retry.exists {
            retry.tap()
        } else {
            row.tap()
        }
    }

    private func saveThere(_ app: XCUIApplication) {
        let save = saveInFiles(app)
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 30), "Save to Files is still up")
        closeShareSheetIfItStayed(app)
    }

    /// What `trips.fileNow` says of the file, asked for a while: the Files app copies it in its own time.
    private func expectTheFile(_ app: XCUIApplication, _ words: String) {
        let check = app.buttons["trips.fileNow"]
        XCTAssertTrue(check.waitForExistence(timeout: 10))
        for _ in 1 ... 10 {
            check.tap()
            if check.label == words {
                break
            }
            pause()
        }
        XCTAssertEqual(check.label, words)
    }

    private func expectTheAppTakesATap(_ app: XCUIApplication) {
        picture("before-the-tap-on-the-app")
        app.buttons["trips.row.3"].tap()
        XCTAssertTrue(
            app.navigationBars["Quillwort Marsh"].waitForExistence(timeout: 10), "the tap on the app didn't land",
        )
    }
}

/// The steps in and out of "Save to Files", for every class that has a share sheet to leave.
@MainActor
extension XCTestCase {
    /// Chooses "Save to Files" in the share sheet, cancels there, and then closes the share sheet.
    func backOutOfSavingToFiles(_ app: XCUIApplication) {
        chooseSaveToFiles(app)
        cancelThere(app)
        pause() // for a sheet that is on its way out to be gone
        closeShareSheet(app) // red where the sheet has gone by itself: after a back-out it stays until it is closed
        pause()
    }

    /// The share sheet may go by itself after an action, and if it hasn't, the person closes it.
    func closeShareSheetIfItStayed(_ app: XCUIApplication) {
        pause()
        // One on its way out still exists, and would be gone by the time it was to be closed.
        if !app.otherElements["ActivityListView"].waitForNonExistence(timeout: 5) {
            closeShareSheet(app)
        }
        pause()
    }

    func chooseSaveToFiles(_ app: XCUIApplication) {
        let sheet = app.otherElements["ActivityListView"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 30))
        pause()
        let save = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Save to Files'")).firstMatch
        // Wait before any swipe: a sheet still settling says no to hittable, and XCUITest refuses a swipe on it.
        if !holds(NSPredicate(format: "exists == true AND isHittable == true"), of: save, within: 15) {
            for _ in 1 ... 4 where !(save.exists && save.isHittable) {
                sheet.swipeUp()
            }
        }
        XCTAssertTrue(save.waitForExistence(timeout: 10), "no Save to Files in the share sheet")
        save.tap()
    }

    /// The Save of Save to Files, once it stands. Its buttons are another process's, so they are looked for by their
    /// words.
    func saveInFiles(_ app: XCUIApplication) -> XCUIElement {
        let save = app.buttons.matching(NSPredicate(format: "label == 'Save'")).firstMatch
        let stands = NSPredicate(format: "exists == true AND isHittable == true")
        if !holds(stands, of: save, within: 20) {
            // Files may open where a back-out left it, on its Browse page.
            let folder = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'On My iPhone'"))
                .firstMatch
            if folder.exists {
                folder.tap()
            }
            XCTAssertTrue(holds(stands, of: save, within: 20), "Save to Files did not come up")
        }
        pause()
        picture("save-to-files")
        return save
    }

    /// Backs out of Save to Files, by its Cancel. On iOS 18 its first page has none: the page behind its Browse is
    /// tried, and then the sheet is swiped down by its bar.
    func cancelThere(_ app: XCUIApplication) {
        let save = saveInFiles(app)
        // Not the composer's, which says the same before iOS 26.
        let notTheComposers = NSPredicate(format: "label == 'Cancel' AND identifier != 'composer.cancel'")
        let cancel = app.buttons.matching(notTheComposers).firstMatch
        if !cancel.exists {
            let browse = app.buttons.matching(NSPredicate(format: "label == 'Browse'")).firstMatch
            if browse.exists {
                browse.tap()
            }
        }
        if cancel.waitForExistence(timeout: 5) {
            pause()
            cancel.tap()
            // On iOS 18 the Browse page has no Save, whose going would say it below.
            XCTAssertTrue(cancel.waitForNonExistence(timeout: 10), "Save to Files is still up")
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.11)).press(
                forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)),
            )
        }
        XCTAssertTrue(save.waitForNonExistence(timeout: 10), "Save to Files is still up")
        pause()
        picture("after-the-back-out")
        // What took the whole share sheet with it would be no back-out.
        XCTAssertTrue(
            app.otherElements["ActivityListView"].waitForExistence(timeout: 5),
            "the share sheet went with Save to Files",
        )
    }
}
