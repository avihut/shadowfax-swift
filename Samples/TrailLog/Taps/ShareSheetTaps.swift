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
        let row = element(app, "menu.shareByItself")
        scroll(app, to: row)
        row.tap()
        XCTAssertTrue(app.buttons["menu.shareByItself.stop"].waitForExistence(timeout: 10))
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
        let export = element(app, "menu.export")
        scroll(app, to: export)
        export.tap()
        return app
    }

    /// The Files sheet's own buttons. They are another process's, so they are looked for by their words.
    private func button(_ app: XCUIApplication, saying words: String) -> XCUIElement {
        let button = app.buttons.matching(NSPredicate(format: "label == %@", words)).firstMatch
        let isThere = button.waitForExistence(timeout: 30)
        picture("save-to-files")
        XCTAssertTrue(isThere, "no \(words) in Save to Files")
        pause()
        return button
    }

    private func saveThere(_ app: XCUIApplication) {
        let save = button(app, saying: "Save")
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
        closeShareSheetIfItStayed(app)
    }

    /// The share sheet may go by itself after an action, and if it hasn't, the person closes it.
    func closeShareSheetIfItStayed(_ app: XCUIApplication) {
        pause()
        if app.otherElements["ActivityListView"].exists {
            closeShareSheet(app)
        }
        pause()
    }

    func chooseSaveToFiles(_ app: XCUIApplication) {
        let sheet = app.otherElements["ActivityListView"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 30))
        pause()
        let save = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Save to Files'")).firstMatch
        for _ in 1 ... 4 where !(save.exists && save.isHittable) {
            sheet.swipeUp()
        }
        XCTAssertTrue(save.waitForExistence(timeout: 10), "no Save to Files in the share sheet")
        save.tap()
    }

    /// Backs out of Save to Files. On iOS 18 its first page has no Cancel: the page behind its Browse is tried, and
    /// then the sheet is swiped down by its bar.
    func cancelThere(_ app: XCUIApplication) {
        let cancel = app.buttons.matching(NSPredicate(format: "label == 'Cancel'")).firstMatch
        if !cancel.waitForExistence(timeout: 15) {
            picture("save-to-files-without-cancel")
            let browse = app.buttons.matching(NSPredicate(format: "label == 'Browse'")).firstMatch
            if browse.exists {
                browse.tap()
            }
        }
        if cancel.waitForExistence(timeout: 5) {
            pause()
            cancel.tap()
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.11)).press(
                forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)),
            )
        }
        pause()
        picture("after-the-back-out")
        // A swipe that took the whole share sheet with it would be no back-out.
        let isUp = app.otherElements["ActivityListView"].waitForExistence(timeout: 5)
        if #available(iOS 26, *) {
            XCTAssertTrue(isUp, "the share sheet went with Save to Files")
        } else {
            note("share-sheet-after-the-back-out", isUp ? "still up" : "gone")
        }
    }
}
