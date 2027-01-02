import XCTest

/// The second menu and what an app with a menu of its own needs. A class of their own, so that they run in a job
/// beside the others (tools/taps-part.sh).
final class ParityTaps: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }
}

@MainActor
extension ParityTaps {
    /// At the lowest height the app is live behind the sheet, a scroll scrolls the menu, and only the grabber makes it
    /// taller. Above that height and under a question the menu's window says that it alone is to be read.
    func testALowMenuScrollsAndItsGrabberMakesItTaller() {
        let app = launched(["-openDebugMenu", "YES"], environment: modalEnvironment)
        let close = app.buttons["menu.close"], trip = app.buttons["trips.row.1"]
        XCTAssertTrue(close.waitForExistence(timeout: 10), "the launch argument opens it")
        XCTAssertTrue(app.navigationBars["Trail tools"].exists)
        pause()
        let top = close.frame.minY
        XCTAssertGreaterThan(top, app.frame.height * 0.35)
        XCTAssertEqual(menuIsModal(), "no", "low, with nothing over it")
        let whereTheTripIs = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: trip.frame.midX, dy: trip.frame.midY))
        picture("tools-low")

        let ask = app.buttons["tools.startOver"]
        scroll(app, to: ask, from: 0.9, to: 0.65)
        XCTAssertEqual(close.frame.minY, top, accuracy: 2, "a scroll made it taller")
        picture("tools-low-scrolled")

        ask.tap()
        let confirm = app.buttons["tools.startOver.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        pause()
        XCTAssertEqual(menuIsModal(), "yes", "under a question")
        picture("tools-question")
        // A touch where the trip is puts the question away, and does no more.
        whereTheTripIs.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 5))
        pause()
        XCTAssertEqual(menuIsModal(), "no", "the question gone")
        XCTAssertTrue(app.navigationBars["Trips"].exists, "a touch under a question opened the trip")

        pullUp(app, "Trail tools")
        XCTAssertLessThan(close.frame.minY, app.frame.height * 0.2)
        XCTAssertEqual(menuIsModal(), "yes", "above the lowest height")
        picture("tools-pulled-up")
    }

    func testBuildAndDeviceIsCopiedSaysSoAndTheAppsOwnLookReachesTheRows() {
        let app = launched("-openDebugMenu", "YES", "-TrailLogPaste", "YES")
        XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 10))
        pause()
        pullUp(app, "Trail tools")

        XCTAssertTrue(says(element(app, "menu.build.version"), "1.0.0"))
        XCTAssertTrue(says(element(app, "menu.build.number"), "1"))
        XCTAssertTrue(says(element(app, "menu.build.model"), "iPhone"))
        XCTAssertTrue(element(app, "menu.build.system").exists)
        picture("tools-build")

        let copy = app.buttons["menu.build.copy"]
        XCTAssertEqual(copy.label, "Copy build and device")
        copy.tap()
        XCTAssertTrue(says(copy, "Copied"), copy.label)
        picture("tools-copied")
        let isBack = NSPredicate(format: "label == 'Copy build and device'")
        XCTAssertTrue(holds(isBack, of: copy, within: 8), copy.label)

        let paste = app.buttons["menu.paste"]
        paste.tap()
        XCTAssertTrue(says(paste, "Version: 1.0.0"), paste.label)
        XCTAssertTrue(says(paste, "Build: 1"), paste.label)
        XCTAssertTrue(says(paste, "App: Trail Log"), paste.label)

        let wrapped = element(app, "tools.wrapped")
        scroll(app, to: wrapped)
        XCTAssertTrue(says(wrapped, "On"), wrapped.label)
    }

    /// The switches are kept across a launch: the screens follow one, and every window the other, the menu's own too,
    /// which opens later.
    func testKeptSwitchesLastAcrossALaunch() {
        turnSlowAnimationsOffShouldThisFail()
        let arguments = ["-openDebugMenu", "YES", "-TrailLogSpeeds", "YES"]
        var app = launched(arguments)
        XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 10))
        pause()
        pullUp(app, "Trail tools")
        let speeds = app.buttons["tools.speeds"]
        speeds.tap()
        XCTAssertTrue(isAsUsual(speeds), speeds.label)

        // The other switch first: everything after the slow one takes five times as long.
        let markers = app.switches["tools.markers"]
        scroll(app, to: markers)
        flip(markers)
        XCTAssertTrue(says(markers, "1"))
        app.terminate()
        app = launched(arguments)
        XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 30))
        pause()
        pullUp(app, "Trail tools")
        // Nothing more while it is on: XCTest waits a minute before and after nearly each step.
        flip(app.switches["menu.slowAnimations"])

        app.terminate()
        app = launched(arguments)
        XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 60))
        pause()
        pullUp(app, "Trail tools")
        app.buttons["tools.speeds"].tap()
        XCTAssertTrue(isSlowed(app.buttons["tools.speeds"]), app.buttons["tools.speeds"].label)
        picture("tools-slowed")

        // Left as it was found.
        flip(app.switches["menu.slowAnimations"])
        app.buttons["tools.speeds"].tap()
        XCTAssertTrue(isAsUsual(app.buttons["tools.speeds"]), app.buttons["tools.speeds"].label)
        let kept = app.switches["tools.markers"]
        scroll(app, to: kept)
        XCTAssertTrue(says(kept, "1"), "the markers switch wasn't kept")
        flip(kept)
    }

    func testOneResetPutsAnAppsOwnSwitchBack() {
        let app = launched("-openDebugMenu", "YES")
        XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 10))
        pause()
        pullUp(app, "Trail tools")
        let markers = app.switches["tools.markers"]
        scroll(app, to: markers)
        flip(markers)
        XCTAssertTrue(says(markers, "1"))

        resetEverything(app)

        app.buttons["menu.close"].tap()
        XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 10))
        XCTAssertFalse(app.buttons["trips.row.1"].label.contains("Flagged"), app.buttons["trips.row.1"].label)
    }

    /// With slow animations on, every window's speed goes back to 1 and the switch off.
    func testOneResetPutsKeptSwitchesBack() {
        turnSlowAnimationsOffShouldThisFail()
        let arguments = ["-openDebugMenu", "YES", "-TrailLogSpeeds", "YES"]
        var app = launched(arguments)
        XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 10))
        pause()
        pullUp(app, "Trail tools")
        flip(app.switches["menu.slowAnimations"])

        // In the run of the app that flipped it, XCTest waits a minute before and after each step for an animation
        // it never hears the end of. The next run finds the switch kept, and waits no such thing.
        app.terminate()
        app = launched(arguments)
        XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 60))
        pause()
        pullUp(app, "Trail tools")
        app.buttons["tools.speeds"].tap()
        XCTAssertTrue(isSlowed(app.buttons["tools.speeds"]), app.buttons["tools.speeds"].label)

        resetEverything(app)

        app.buttons["menu.close"].tap()
        XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 30))
        app.buttons["trips.openTools"].tap()
        XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 30))
        pause()
        pullUp(app, "Trail tools")
        app.buttons["tools.speeds"].tap()
        XCTAssertTrue(isAsUsual(app.buttons["tools.speeds"]), app.buttons["tools.speeds"].label)
        XCTAssertTrue(says(app.switches["menu.slowAnimations"], "0"))
    }

    /// The reset is the menu's last row: swiped to, asked about and done.
    private func resetEverything(_ app: XCUIApplication) {
        let reset = app.buttons["menu.reset"]
        for _ in 1 ... 5 {
            if isClear(reset, in: app) {
                break
            }
            app.swipeUp(velocity: .fast)
        }
        XCTAssertTrue(isClear(reset, in: app), "the reset is not on the screen")
        reset.tap()
        let confirm = app.buttons["menu.reset.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 30))
        picture("tools-reset-question")
        confirm.tap()
        XCTAssertTrue(says(reset, "Done"), reset.label)
    }

    /// The speed of a window's layer is what slow animations sets. How far that reaches into an animation of
    /// SwiftUI's own, only the screen says: it is noted, with the switch on and off, to be read.
    func testHowFarSlowAnimationsHoldsBackAnAnimationOfTheAppsOwn() {
        turnSlowAnimationsOffShouldThisFail()
        var lines: [String] = []
        // On first, so that the second round leaves it off again.
        for isSlow in [true, false] {
            let app = launched("-openDebugMenu", "YES", "-TrailLogGlide", "YES")
            XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 60))
            pause()
            pullUp(app, "Trail tools")
            let slow = app.switches["menu.slowAnimations"]
            if (slow.value as? String == "1") != isSlow {
                flip(slow)
            }
            XCTAssertTrue(says(slow, isSlow ? "1" : "0"))
            app.buttons["menu.close"].tap()
            XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 60))

            let track = element(app, "trips.glideTrack").frame, width = app.frame.width
            app.buttons["trips.glide"].tap()
            Thread.sleep(forTimeInterval: 7) // past the two seconds before it sets off and the four it takes
            lines.append("slow animations \(isSlow ? "on" : "off"): the square has come "
                + "\(howFarAcross(track, screenWidth: width)) percent of its way, 5 seconds after it set off")
            picture("glide-\(isSlow ? "slowed" : "usual")")
        }
        note("glide", lines.joined(separator: "\n"))
    }

    func testAScreenFollowsAKeptSwitchWhileItIsUp() {
        let app = launched("-openDebugMenu", "YES")
        XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 10))
        pause()
        let trip = app.buttons["trips.row.1"]
        XCTAssertFalse(trip.label.contains("Flagged"), trip.label)
        let markers = app.switches["tools.markers"]
        scroll(app, to: markers, from: 0.9, to: 0.65)

        flip(markers)

        // With the app live behind the low sheet, its list is seen to follow while the menu is up.
        XCTAssertTrue(says(trip, "Flagged"), trip.label)
        picture("tools-markers-behind")
        flip(markers)
        let unflagged = NSPredicate(format: "exists == true AND NOT label CONTAINS %@", "Flagged")
        XCTAssertTrue(holds(unflagged, of: trip, within: 20), trip.label)
    }

    /// Each closes the menu and then makes the app's screens anew: from a question that is still closing, and from a
    /// sheet of a row's that is.
    func testTheMenuClosesAndThenTheAppStartsItsScreensOver() {
        let app = launched()
        for way in ["question", "sheet"] {
            app.buttons["trips.row.3"].tap()
            XCTAssertTrue(app.navigationBars["Quillwort Marsh"].waitForExistence(timeout: 5))
            app.buttons["trips.openTools"].tap()
            XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 10))
            pause()
            pullUp(app, "Trail tools")
            let start = app.buttons[way == "question" ? "tools.startOver" : "tools.sheet"]
            scroll(app, to: start)
            if way == "sheet" {
                // The row of the round before ended by closing the menu: no check mark is left on it.
                let before = app.buttons["tools.startOver"]
                XCTAssertTrue(before.exists)
                XCTAssertFalse(before.label.contains("Done"), before.label)
            }
            start.tap()
            let go = app.buttons[way == "question" ? "tools.startOver.confirm" : "sheet.startOver"].firstMatch
            XCTAssertTrue(go.waitForExistence(timeout: 5))

            go.tap()

            XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 10), way)
            XCTAssertTrue(app.navigationBars["Trips"].waitForExistence(timeout: 10), way)
            picture("started-over-from-a-\(way)")
        }
        // The app is all there after it: its button opens the menu again.
        app.buttons["trips.openTools"].tap()
        XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 10))
    }

    func testAShakeIsHeldOffOnAScreenButNotUnderWhatLiesOverIt() {
        let app = launched()
        let close = app.buttons["menu.close"]
        app.buttons["trips.row.3"].tap()
        XCTAssertTrue(app.navigationBars["Quillwort Marsh"].waitForExistence(timeout: 5))
        shake()
        XCTAssertFalse(close.waitForExistence(timeout: 3), "held off on a trip's page")

        app.buttons["trip.note"].tap()
        XCTAssertTrue(app.buttons["note.done"].waitForExistence(timeout: 5))
        openByShake(app)
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 10))
        app.buttons["note.done"].tap()
        XCTAssertTrue(app.buttons["note.done"].waitForNonExistence(timeout: 5))
        shake()
        XCTAssertFalse(close.waitForExistence(timeout: 3), "held off again once the sheet is gone")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Trips"].waitForExistence(timeout: 5))
        openByShake(app)

        for over in ["alert", "cover"] {
            let held = launched("-TrailLogHeld", "YES", "-TrailLogOver", over)
            openByShake(held)
        }
        let held = launched("-TrailLogHeld", "YES")
        shake()
        XCTAssertFalse(held.buttons["menu.close"].waitForExistence(timeout: 3))
    }

    /// Trail Log's own words for its rows and the package's own, in Hebrew, which reads right to left.
    func testTheMenuSpeaksTheAppsLanguageRightToLeft() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(he)", "-AppleLocale", "he_IL", "-openDebugMenu", "YES"]
        app.launch()
        let close = app.buttons["menu.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 30))
        pause()
        XCTAssertLessThan(close.frame.midX, app.frame.midX)
        XCTAssertTrue(app.navigationBars["כלי שביל"].exists)
        pullUp(app, "כלי שביל")

        // The package's words are the app's, and the app's identifiers are as it wrote them.
        XCTAssertEqual(app.buttons["menu.build.copy"].label, "העתקת פרטי הגרסה והמכשיר")
        picture("tools-right-to-left")
        let markers = app.switches["tools.markers"]
        scroll(app, to: markers)
        XCTAssertTrue(says(markers, "דגל לכל טיול"), markers.label)
        picture("tools-right-to-left-rows")
    }

    /// The longest the main thread stands still while the long menu is scrolled from top to bottom, and the same for
    /// its rows in a plain list of the app's own. Both are noted, to be compared: a slow Mac slows both.
    func testScrollingTheLongMenuBesideAPlainList() {
        let app = launched("-TrailLogStalls", "YES")
        let stalls = app.buttons["trips.stalls"]
        func scrolled() -> String {
            pause()
            stalls.tap() // what was before the scroll is not asked about
            return stalls.label
        }
        func swipes(_ app: XCUIApplication) {
            for _ in 1 ... 5 {
                drag(app, from: 0.85, to: 0.2)
            }
        }

        var lines: [String] = []
        for round in 1 ... 2 {
            _ = scrolled()
            openByShake(app)
            swipes(app)
            app.buttons["menu.close"].tap()
            XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 10))
            lines.append("round \(round), the menu: \(scrolled())")

            app.buttons["trips.plain"].tap()
            XCTAssertTrue(app.buttons["plain.done"].waitForExistence(timeout: 10))
            pause()
            swipes(app)
            app.buttons["plain.done"].tap()
            XCTAssertTrue(app.buttons["plain.done"].waitForNonExistence(timeout: 10))
            lines.append("round \(round), the plain list: \(scrolled())")
        }
        note("stalls", lines.joined(separator: "\n"))
    }

    /// A range of no length, which an app's values can come to by themselves, is a row like any other.
    func testASliderWithARangeOfNoLengthDoesNotStopTheApp() {
        let app = launched("-TrailLogFlatSlider", "YES")
        openByShake(app)

        let value = app.staticTexts["menu.flat.value"]
        XCTAssertTrue(value.waitForExistence(timeout: 5))
        XCTAssertTrue(says(value, "5.0"), value.label)
        XCTAssertFalse(app.sliders["menu.flat"].isEnabled, "the slider can be moved")
        picture("flat-slider")
        app.buttons["menu.close"].tap()
        XCTAssertTrue(app.buttons["menu.close"].waitForNonExistence(timeout: 10))
    }
}
