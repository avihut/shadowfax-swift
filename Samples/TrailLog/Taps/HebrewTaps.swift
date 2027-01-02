import XCTest

/// The package's words in an app that runs in Hebrew. All of them are the package's own but one, which Trail Log
/// replaces under an empty menu. The pictures, `hebrew-…`, are for a person to look at: this is the second way of
/// docs/keeping-it-out.md, with the package linked by its object file.
final class HebrewTaps: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }
}

@MainActor
extension HebrewTaps {
    func testTheMenuBuildAndDeviceAndAQuestionInHebrew() {
        let app = inHebrew("-openDebugMenu", "YES")
        let close = app.buttons["menu.close"]
        XCTAssertLessThan(close.frame.midX, app.frame.midX, "the menu reads left to right")
        pullUp(app, "כלי שביל")

        XCTAssertTrue(app.staticTexts["גרסה ומכשיר"].exists)
        let values = [("version", "גרסה"), ("number", "מספר Build"), ("model", "דגם"), ("system", "iOS")]
        for (id, word) in values {
            let row = element(app, "menu.build.\(id)")
            XCTAssertTrue(says(row, word), row.label)
        }
        XCTAssertTrue(says(app.switches["menu.slowAnimations"], "אנימציות איטיות"))
        let copy = app.buttons["menu.build.copy"]
        XCTAssertEqual(copy.label, "העתקת פרטי הגרסה והמכשיר")
        picture("hebrew-menu-build-and-device")
        copy.tap()
        XCTAssertTrue(says(copy, "הועתק"), copy.label)

        // A switch of the app's own that the reset puts back, so that the reset can be seen to have run.
        let markers = app.switches["tools.markers"]
        scroll(app, to: markers)
        flip(markers)
        let reset = app.buttons["menu.reset"]
        scroll(app, to: reset)
        XCTAssertTrue(says(reset, "איפוס הכול"), reset.label)
        reset.tap()
        let confirm = app.buttons["menu.reset.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 20))
        XCTAssertEqual(confirm.label, "איפוס")
        XCTAssertTrue(app.staticTexts["לאפס הכול?"].exists)
        XCTAssertTrue(app.staticTexts["המתגים של התפריט ייכבו, והאפליקציה תאפס את מה ששייך לה."].exists)
        pause()
        picture("hebrew-question")
        confirm.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 20))
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 20))

        let again = inHebrew("-openDebugMenu", "YES")
        pullUp(again, "כלי שביל")
        let off = again.switches["tools.markers"]
        scroll(again, to: off)
        XCTAssertEqual(off.value as? String, "0", "the reset didn't put the switch back")
    }

    func testAValueBelowZeroAFailedRowAndAnEndingOverTheAppInHebrew() {
        let app = inHebrew("-TrailLogHebrew", "YES", "-TrailLogNoRows", "YES", "-TrailLogExportSeconds", "2")
        openByShake(app)
        pullUp(app, "ניפוי באגים")
        XCTAssertTrue(says(app.staticTexts["menu.offset.value"], "-12 m"))

        let send = element(app, "menu.send"), retry = app.buttons["menu.send.retry"]
        send.tap()
        XCTAssertTrue(retry.waitForExistence(timeout: 20))
        XCTAssertEqual(retry.label, "ניסיון חוזר")
        XCTAssertTrue(app.staticTexts["השרת סירב."].exists)
        pause()
        picture("hebrew-failed-row-and-value-below-zero")
        retry.tap()
        // It is let through the second time: the row is done, and says so to VoiceOver.
        XCTAssertTrue(retry.waitForNonExistence(timeout: 20))
        XCTAssertTrue(says(send, "הסתיים"), send.label)

        let export = element(app, "menu.export"), stop = app.buttons["menu.export.stop"]
        let share = app.buttons["menu.export.share"]
        export.tap()
        XCTAssertTrue(stop.waitForExistence(timeout: 20))
        XCTAssertEqual(stop.label, "עצירה")
        picture("hebrew-progress")
        stop.tap()
        XCTAssertTrue(stop.waitForNonExistence(timeout: 20))
        XCTAssertFalse(share.exists)

        export.tap()
        XCTAssertTrue(share.waitForExistence(timeout: 40))
        XCTAssertEqual(share.label, "שיתוף")
        XCTAssertTrue(says(export, "מה חסר"), export.label)
        picture("hebrew-done-with-a-file")
        share.tap()
        closeShareSheet(app)
        XCTAssertTrue(share.waitForNonExistence(timeout: 20))

        sayOverTheApp(app, thenPress: "ok")
        openByShake(app)
        pullUp(app, "ניפוי באגים") // the row that shows the ending is taller than half the screen holds
        sayOverTheApp(app, thenPress: "share")
        closeShareSheet(app)
    }

    /// Runs the export, closes the menu on it and presses the button of the ending that is said over the app.
    private func sayOverTheApp(_ app: XCUIApplication, thenPress button: String) {
        element(app, "menu.export").tap()
        XCTAssertTrue(app.buttons["menu.export.stop"].waitForExistence(timeout: 20))
        app.buttons["menu.close"].tap()
        let pressed = app.buttons["menu.export.alert.\(button)"].firstMatch
        XCTAssertTrue(pressed.waitForExistence(timeout: 40))
        XCTAssertEqual(pressed.label, button == "ok" ? "אישור" : "שיתוף")
        if button == "ok" {
            pause()
            picture("hebrew-said-over-the-app")
        }
        pressed.tap()
        XCTAssertTrue(pressed.waitForNonExistence(timeout: 20))
    }

    /// Trail Log's own line takes the place of the package's, and the heading over it stays the package's: the app's
    /// words win one by one.
    func testAnEmptyMenuAndTheCopyActionInHebrew() {
        let app = inHebrew("-TrailLogNoRows", "YES")
        openByShake(app)
        XCTAssertTrue(app.navigationBars["ניפוי באגים"].exists)
        XCTAssertTrue(app.staticTexts["אין עדיין שורות"].exists)
        XCTAssertTrue(app.staticTexts["האפליקציה Trail Log לא הוסיפה שורות לתפריט."].exists)
        pause()
        picture("hebrew-no-rows")
        app.buttons["menu.close"].tap()
        XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 10))

        // The long press that copies a value. The row that reads the pasteboard is at the top of the same menu.
        let tools = inHebrew("-openDebugMenu", "YES", "-TrailLogPaste", "YES")
        pullUp(tools, "כלי שביל")
        let server = element(tools, "tools.server")
        scroll(tools, to: server)
        server.press(forDuration: 1.2)
        let copy = tools.buttons["menu.copy"]
        XCTAssertTrue(copy.waitForExistence(timeout: 10))
        XCTAssertEqual(copy.label, "העתקה")
        copy.tap()
        XCTAssertTrue(copy.waitForNonExistence(timeout: 10))
        let paste = tools.buttons["menu.paste"]
        scroll(tools, to: paste, from: 0.5, to: 0.8)
        paste.tap()
        XCTAssertTrue(says(paste, "staging.example.com"), paste.label)
    }

    /// The composer: its parts under their Hebrew names, and the line with the model and the system in brackets.
    func testTheComposerInHebrew() {
        removeReportFolders()
        let app = inHebrew()
        openByShake(app)
        pullUp(app, "ניפוי באגים")
        let report = element(app, "menu.report")
        scroll(app, to: report)
        XCTAssertTrue(says(report, "דיווח על בעיה"), report.label)
        report.tap()
        let send = element(app, "composer.send")
        XCTAssertTrue(send.waitForExistence(timeout: 20))
        pause() // for the sheet to come to rest, and the parts to be made
        XCTAssertTrue(app.navigationBars["דיווח חדש"].exists)
        XCTAssertTrue(app.staticTexts["המסך כפי שצולם"].exists, "the picture's title, with no marks for VoiceOver")
        checkThePicture(app)
        picture("hebrew-composer")

        let footer = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'דגם המכשיר ('")).firstMatch
        for _ in 1 ... 6 where !(footer.exists && isClear(footer, in: app)) {
            app.swipeUp(velocity: .slow)
        }
        // Foundation sets each value of a Hebrew line apart, and the package writes no marks of its own: one pair round
        // the size, one round the model and one round the system with its version. A number has none.
        let line = footer.label
        XCTAssertEqual(line.unicodeScalars.count { $0 == "\u{2068}" }, 3, line)
        XCTAssertEqual(line.unicodeScalars.count { $0 == "\u{2069}" }, 3, line)
        XCTAssertFalse(line.contains("\u{2068}\u{2068}"), line)
        XCTAssertTrue(line.contains("\u{2068}iOS "), line)
        pause()
        picture("hebrew-composer-footer")
    }

    /// Trail Log in Hebrew with the menu up or about to be shaken up.
    private func inHebrew(_ arguments: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(he)", "-AppleLocale", "he_IL"] + arguments
        app.launch()
        if arguments.contains("-openDebugMenu") {
            XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 30))
            pause() // for the sheet to come to rest
        } else {
            XCTAssertTrue(app.navigationBars["טיולים"].waitForExistence(timeout: 30))
        }
        return app
    }
}
