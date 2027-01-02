import notify
import UIKit
import XCTest

/// The composer, pressed by a finger: every control of it once, and the archive it makes looked into.
///
/// The tests read the app's temporary folder, which a test in the simulator can: nothing keeps one app's files from
/// another there.
final class ReportTaps: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
        removeReportFolders() // one left by a test that ended in the middle of a report would be taken for this one's
    }

    @MainActor
    func testAReportFromTheMenuIsShownWholeSharedAndLeavesNothing() throws {
        let app = launched(["-TrailLogMarkedFile", "YES"], environment: modalEnvironment)
        let atLaunch = windowClasses() ?? "no answer"
        XCTAssertNotEqual(atLaunch, "no answer")
        openComposer(app)
        let up = windowClasses() ?? "no answer"
        XCTAssertTrue(up.contains("ShadowfaxReports.ReportWindow"), "a window the check knows: \(up)")
        XCTAssertFalse(app.buttons["menu.close"].exists, "the menu has left")
        picture("composer")

        let words = element(app, "composer.words")
        type("The map stays grey", into: words, of: app)

        // A list of lines and a picture, each opened whole. The list is the last part, reached with the keyboard up:
        // the page has to have room for the keyboard.
        noteTheRoom(app, "typed")
        let last = reveal(element(app, "composer.part.4.open"), in: app)
        noteTheRoom(app, "scrolled")
        last.tap()
        XCTAssertTrue(app.navigationBars["Trip names"].waitForExistence(timeout: 10))
        picture("composer-text-whole")
        back(app, from: "Trip names")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "the keyboard came back with the page")

        reveal(element(app, "composer.part.1.open"), in: app).tap()
        XCTAssertTrue(element(app, "part.picture").waitForExistence(timeout: 10))
        pause()
        picture("composer-picture-whole")
        back(app, from: "As captured")

        let remove = reveal(element(app, "composer.part.3.remove"), in: app)
        remove.tap()
        XCTAssertTrue(remove.waitForNonExistence(timeout: 10))

        send(app)
        XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 30))
        try readArchive(message: "The map stays grey", titles: ["As captured", "Marked file", "Trip names"])

        // Closing the share sheet is no send: the report is still there, as it was.
        closeShareSheet(app)
        XCTAssertTrue(element(app, "composer.send").waitForExistence(timeout: 10))
        XCTAssertFalse(element(app, "composer.part.3.open").exists, "what was removed stays removed")

        send(app)
        XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 30))
        pause() // for the sheet to come to rest
        app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Copy'")).firstMatch.tap()
        let done = element(app, "sent.done")
        XCTAssertTrue(done.waitForExistence(timeout: 20))
        picture("composer-sent")
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 10))
        XCTAssertTrue(waitForNoReportFolders(), "nothing is left: \(reportFolders())")
        expectNoStrangeWindow(atLaunch: atLaunch, composerUp: up)
    }

    @MainActor
    func testWithEveryPartRemovedThereIsNothingToSendUntilALineIsWrittenAndCancelLeavesNothing() {
        let app = launched()
        openComposer(app)

        // A picture and a text whose copies are gone say so on their own pages, rather than opening empty.
        let isAllMade = holds(
            NSPredicate(format: "isEnabled == true"), of: element(app, "composer.send"), within: 30,
        )
        XCTAssertTrue(isAllMade)
        for folder in reportFolders() {
            try? FileManager.default.removeItem(at: folder.appending(path: "made"))
        }
        for (part, title) in [(1, "As captured"), (3, "Trip names")] {
            reveal(element(app, "composer.part.\(part).open"), in: app).tap()
            XCTAssertTrue(app.staticTexts["“\(title)” couldn’t be read."].waitForExistence(timeout: 10), title)
            picture("composer-part-unreadable-\(part)")
            back(app, from: title)
        }

        for part in 1 ... 3 {
            let remove = reveal(element(app, "composer.part.\(part).remove"), in: app)
            remove.tap()
            XCTAssertTrue(remove.waitForNonExistence(timeout: 10))
        }
        let send = element(app, "composer.send")
        XCTAssertTrue(holds(NSPredicate(format: "isEnabled == false"), of: send, within: 10), "nothing to send")
        XCTAssertTrue(app.staticTexts["There is nothing to send yet. Write a line."].exists)
        picture("composer-nothing")

        let words = element(app, "composer.words")
        type("a line", into: words, of: app)
        XCTAssertTrue(holds(NSPredicate(format: "isEnabled == true"), of: send, within: 10), "a line to send")

        element(app, "composer.cancel").tap()
        XCTAssertTrue(send.waitForNonExistence(timeout: 10))
        XCTAssertTrue(waitForNoReportFolders(), "nothing is left: \(reportFolders())")
    }

    @MainActor
    func testAReportFromCodeHasItsWordsItsTextAndAPicture() {
        let app = launched("-TrailLogReport", "YES")
        app.buttons["trips.report"].tap()

        XCTAssertTrue(element(app, "composer.words").waitForExistence(timeout: 20))
        XCTAssertEqual(element(app, "composer.words").value as? String, "It stopped on this screen")
        checkThePicture(app)
        reveal(element(app, "composer.part.2.open"), in: app).tap()
        XCTAssertTrue(app.staticTexts["trip: Otterglass Loop"].waitForExistence(timeout: 10))
        back(app, from: "Details")
        picture("composer-from-code")

        element(app, "composer.cancel").tap()
        XCTAssertTrue(element(app, "composer.cancel").waitForNonExistence(timeout: 10))
        XCTAssertTrue(waitForNoReportFolders(), "nothing is left: \(reportFolders())")

        // The same page right to left, to be looked at.
        app.terminate()
        let turned = launched(
            "-TrailLogReport", "YES", "-AppleTextDirection", "YES", "-NSForceRightToLeftWritingDirection", "YES",
        )
        turned.buttons["trips.report"].tap()
        XCTAssertTrue(element(turned, "composer.part.2.open").waitForExistence(timeout: 20))
        checkThePicture(turned)
        pause()
        picture("composer-right-to-left")
        element(turned, "composer.cancel").tap()
        XCTAssertTrue(waitForNoReportFolders(), "nothing is left: \(reportFolders())")
    }

    /// The preview is the system's and loads what it shows on its own time: its content is waited for, and what it
    /// was handed is said before that, so that a run in which nothing shows still says which side failed.
    @MainActor
    func testAFileIsOpenedByTheSystemsPreview() {
        let app = launched("-TrailLogMarkedFile", "YES")
        openComposer(app)

        reveal(element(app, "composer.part.2.open"), in: app).tap()
        let close = app.buttons["QLOverlayDoneButtonAccessibilityIdentifier"]
        XCTAssertTrue(close.waitForExistence(timeout: 20))
        note("preview-file", previewed())
        let content = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS 'Kettlewick' OR value CONTAINS 'Kettlewick'")).firstMatch
        let isShown = content.waitForExistence(timeout: 60)
        note("preview-tree", app.debugDescription)
        picture("composer-file-preview")
        XCTAssertTrue(isShown, "the preview shows what the file holds: \(previewed())")
        XCTAssertTrue(
            app.navigationBars.matching(NSPredicate(format: "identifier CONTAINS 'Marked file'")).firstMatch.exists,
            "under the part's title",
        )
        close.tap()

        XCTAssertTrue(element(app, "composer.send").waitForExistence(timeout: 10))
    }

    @MainActor
    func testSendingCanBeStopped() {
        // A file large enough that packing it takes a while.
        let app = launched("-TrailLogLargePart", "YES")
        openComposer(app)
        XCTAssertTrue(reveal(element(app, "composer.part.2.open"), in: app).waitForExistence(timeout: 20))

        send(app)
        let stop = element(app, "sending.stop")
        XCTAssertTrue(stop.waitForExistence(timeout: 10))
        picture("composer-sending")
        stop.tap()

        XCTAssertTrue(element(app, "composer.send").waitForExistence(timeout: 10))
        pause()
        XCTAssertFalse(app.otherElements["ActivityListView"].exists, "nothing is handed over")
        element(app, "composer.cancel").tap()
        XCTAssertTrue(waitForNoReportFolders(), "nothing is left: \(reportFolders())")
    }

    @MainActor
    func testAReportThatCantBePackedSaysSoAndStays() throws {
        let app = launched()
        openComposer(app)
        XCTAssertTrue(reveal(element(app, "composer.part.3.open"), in: app).waitForExistence(timeout: 20))
        // The report's own copies, gone from under it.
        for folder in reportFolders() {
            let made = folder.appending(path: "made")
            for file in try FileManager.default.contentsOfDirectory(at: made, includingPropertiesForKeys: nil) {
                try FileManager.default.removeItem(at: file)
            }
        }

        send(app)
        let again = element(app, "notSent.tryAgain")
        XCTAssertTrue(again.waitForExistence(timeout: 20))
        picture("composer-not-sent")
        again.tap()
        XCTAssertTrue(again.waitForExistence(timeout: 20))

        element(app, "notSent.back").tap()
        XCTAssertTrue(element(app, "composer.send").waitForExistence(timeout: 10))
        element(app, "composer.cancel").tap()
        XCTAssertTrue(waitForNoReportFolders(), "nothing is left: \(reportFolders())")
    }

    /// An ending no row has shown is said as the menu closes, and "Report an issue" closes it: the ending and the
    /// composer come at once, and neither is lost.
    @MainActor
    func testAnEndingNoRowHasShownIsSaidOverTheComposerAndBothStay() {
        let app = launched("-TrailLogSlow", "YES", "-TrailLogFailWhenTold", "YES")
        openByShake(app)
        app.buttons["menu.failLater"].tap()
        // It says that it runs: the action listens from then on, so the word to fail isn't lost.
        XCTAssertTrue(says(element(app, "menu.failLater"), "Waiting to fail"), "the row does not say that it runs")
        let row = app.descendants(matching: .any).matching(identifier: "menu.failLater")
        let bar = app.navigationBars["Debug"]
        // All of the row just out of sight, and no further: the report's row, a little below it, has to stay.
        for _ in 1 ... 20 {
            if row.allElementsBoundByIndex.allSatisfy({ $0.frame.maxY < bar.frame.minY - 20 }) {
                break
            }
            drag(app, from: 0.6, to: 0.55)
        }
        let failed = XCTDarwinNotificationExpectation(notificationName: "TrailLog.failed")
        notify_post("TrailLog.fail")
        wait(for: [failed], timeout: 30)
        pause()
        element(app, "menu.report").tap()

        let ok = app.buttons["menu.failLater.alert.ok"].firstMatch
        XCTAssertTrue(ok.waitForExistence(timeout: 20), "the ending is said")
        pause()
        picture("composer-under-an-ending")
        ok.tap()

        let words = element(app, "composer.words")
        XCTAssertTrue(words.waitForExistence(timeout: 20), "and the report is still there")
        checkThePicture(app)
        type("a line", into: words, of: app)
        XCTAssertEqual(words.value as? String, "a line")
        element(app, "composer.cancel").tap()
        XCTAssertTrue(waitForNoReportFolders(), "nothing is left: \(reportFolders())")
    }

    /// What the picture shows over a sheet, over an alert, with the keyboard up and of a password field is looked
    /// at, in the pictures: each screen, and beside it what the composer holds of it.
    @MainActor
    func testThePictureOverASheetAnAlertTheKeyboardAndAPasswordField() {
        for over in ["sheet", "alert", "keyboard", "password"] {
            let app = switch over {
            case "keyboard": launched("-TrailLogField", "YES")
            case "password": launched("-TrailLogSecure", "YES")
            default: launched("-TrailLogOver", over)
            }
            if over == "keyboard" || over == "password" {
                let field = over == "keyboard" ? app.textFields["trips.field"] : app.secureTextFields["trips.secure"]
                type("abc", into: field, of: app)
                // Something is in the field, so that an empty one in the picture is iOS hiding it.
                XCTAssertEqual((field.value as? String)?.count, 3, over)
            }
            picture("screen-\(over)")
            let screen = XCUIScreen.main.screenshot().image.cgImage
            openComposer(app)
            if over == "sheet" {
                checkThePicture(app, against: screen)
            }
            element(app, "composer.part.1.open").tap()
            XCTAssertTrue(element(app, "part.picture").waitForExistence(timeout: 10))
            pause()
            picture("captured-\(over)")
            app.terminate()
        }
    }

    /// A row paints the app red behind the menu, and only a menu with the app live behind it takes the picture anew.
    @MainActor
    func testThePictureIsTheOpeningsAndInALiveMenuTheRowsPress() {
        XCTAssertFalse(capturedAfterPainting(launched("-TrailLogPaint", "YES"), name: "captured-ordinary"))
        XCTAssertTrue(
            capturedAfterPainting(
                launched("-TrailLogPaint", "YES", "-TrailLogLow", "YES"), name: "captured-live", isPaintedRed: true,
            ),
        )
    }

    /// The number is in the test's notes. It is not judged here, since a busy runner would decide it.
    @MainActor
    func testHowLongTheOpeningTakesForTheReportsPicture() {
        let app = launched("-TrailLogStopwatch", "YES")
        var times: [String] = []
        for _ in 1 ... 3 {
            openByShake(app)
            let said = element(app, "menu.stopwatch")
            times.append("\(said.label) \(said.value as? String ?? "")")
            app.buttons["menu.close"].tap()
            XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 10))
        }
        note("reports-at-the-opening", times.joined(separator: "\n"))
        XCTAssertTrue(times.allSatisfy { $0.contains(" ms") }, "\(times)")
    }
}

@MainActor
private extension ReportTaps {
    /// Paints the app from its menu, reports, and says whether the middle of the picture is red.
    func capturedAfterPainting(_ app: XCUIApplication, name: String, isPaintedRed: Bool = false) -> Bool {
        removeReportFolders() // the last app's, ended with its composer up
        openByShake(app)
        element(app, "menu.paint").tap()
        pause()
        element(app, "menu.report").tap()
        XCTAssertTrue(element(app, "composer.part.1.open").waitForExistence(timeout: 20))
        checkThePicture(app, isPaintedRed: isPaintedRed)
        pause()
        element(app, "composer.part.1.open").tap()
        XCTAssertTrue(element(app, "part.picture").waitForExistence(timeout: 10))
        pause()
        picture(name)
        let isRed = isRedInTheMiddle(element(app, "part.picture"))
        app.terminate()
        return isRed
    }

    func isRedInTheMiddle(_ element: XCUIElement) -> Bool {
        guard let image = element.screenshot().image.cgImage,
              let middle = image.cropping(to: CGRect(x: image.width / 2, y: image.height / 2, width: 1, height: 1))
        else { return false }
        var pixel = [UInt8](repeating: 0, count: 4)
        pixel.withUnsafeMutableBytes { bytes in
            CGContext(
                data: bytes.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
            )?.draw(middle, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        return pixel[0] > 180 && pixel[1] < 120 && pixel[2] < 120
    }
}
