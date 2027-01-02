import XCTest

/// How the composer's taps press: opening it, typing, scrolling to a part and sending.
@MainActor
extension ReportTaps {
    func openComposer(_ app: XCUIApplication) {
        removeReportFolders() // one of an app ended with its composer up would be taken for this one's
        openByShake(app)
        element(app, "menu.report").tap()
        XCTAssertTrue(element(app, "composer.send").waitForExistence(timeout: 20))
        pause() // for the sheet to come to rest, and the parts to be made
        // A field that had the keyboard under the menu has it back as the menu goes, and the composer takes it again.
        let keyboard = app.keyboards.firstMatch // a keyboard that is listed is not always up
        XCTAssertFalse(keyboard.exists && keyboard.frame.minY < app.frame.height * 0.8, "a keyboard over the composer")
        checkThePicture(app)
    }

    /// Of the windows Trail Log says it has, by class: those that weren't there at launch and aren't iOS's for the
    /// keyboard. One of the package's is among them, as is a class nobody knows.
    func strangers(among windows: String, atLaunch: String) -> [String] {
        func names(_ lines: String) -> [String] {
            lines.split(separator: "\n").map { $0.replacingOccurrences(of: " (hidden)", with: "") }
        }
        var left = names(windows)
        for known in names(atLaunch) {
            if let at = left.firstIndex(of: known) {
                left.remove(at: at)
            }
        }
        return left.filter { !["UITextEffectsWindow", "UIRemoteKeyboardWindow"].contains($0) }
    }

    /// The run's notes keep every window by its class, at launch, with the composer up and after it, green or red.
    func expectNoStrangeWindow(atLaunch: String, composerUp up: String) {
        var left = windowClasses() ?? "no answer"
        for _ in 1 ... 5 where !strangers(among: left, atLaunch: atLaunch).isEmpty {
            pause()
            left = windowClasses() ?? "no answer"
        }
        note("windows-of-the-report", "at launch:\n\(atLaunch)\ncomposer up:\n\(up)\nafter Done:\n\(left)")
        XCTAssertNotEqual(left, "no answer")
        XCTAssertEqual(strangers(among: left, atLaunch: atLaunch), [], "a window is left behind")
    }

    /// Send is off while a part is still being made.
    func send(_ app: XCUIApplication) {
        let send = element(app, "composer.send")
        XCTAssertTrue(holds(NSPredicate(format: "isEnabled == true"), of: send, within: 30), "every part is made")
        send.tap()
    }

    func type(_ text: String, into field: XCUIElement, of app: XCUIApplication) {
        field.tap()
        field.typeText(text)
        putAwayTheKeyboardIntroduction(app)
    }

    /// A fresh simulator lays iOS's introduction to its keyboard over the lower half of the screen, one of the times
    /// the keyboard comes up: not always the first. Seen to come only as the composer got its keyboard back from a
    /// part's page. So it is looked for before each thing that it could cover, and noted, so a run says it came.
    func putAwayTheKeyboardIntroduction(_ app: XCUIApplication) {
        let button = app.buttons["Continue"]
        guard button.exists else { return }
        note("keyboard-introduction", "it was up in \(name)")
        button.tap()
        XCTAssertTrue(button.waitForNonExistence(timeout: 10))
    }

    /// Notes where the scroll bars end and where the keyboard begins, its bar of suggested words 44 points above the
    /// keys. With room for the keyboard, the page's scroll bar ends at that bar, and without, near the screen's edge.
    func noteTheRoom(_ app: XCUIApplication, _ when: String) {
        let bars = app.otherElements.matching(NSPredicate(format: "label BEGINSWITH 'Vertical scroll bar'"))
        let ends = bars.allElementsBoundByIndex.map { Int($0.frame.maxY) }
        let keyboard = app.keyboards.firstMatch
        let keys = keyboard.exists ? "the keys start at \(Int(keyboard.frame.minY))" : "no keyboard"
        note("keyboard-room-\(when)", "scroll bars end at \(ends), \(keys)")
    }

    /// Scrolls the report until `element` can be pressed. `isHittable` says yes under the keyboard too, so its middle
    /// has to be above the keyboard and the bar of suggested words over it.
    func reveal(_ element: XCUIElement, in app: XCUIApplication) -> XCUIElement {
        let keyboard = app.keyboards.firstMatch
        for _ in 1 ... 6 {
            putAwayTheKeyboardIntroduction(app)
            let isUnderTheKeyboard = element.exists && keyboard.exists
                && element.frame.midY >= keyboard.frame.minY - 50
            if isClear(element, in: app), !isUnderTheKeyboard {
                return element
            }
            // A swipe from the app's middle begins on the bar of words over a small phone's keys, and scrolls nothing:
            // seen on iOS 18.6. So the page is dragged above that bar.
            let low = keyboard.exists ? keyboard.frame.minY - 60 : app.frame.maxY * 0.6
            let isAbove = element.exists && element.frame.midY < app.navigationBars["New report"].frame.maxY
            let high = low - 200
            drag(page: app, from: isAbove ? high : low, to: isAbove ? low : high)
        }
        XCTFail("the report doesn't scroll this to where a finger reaches it, above the keyboard: \(element)")
        return element
    }

    /// A slow drag up or down the middle of the screen, between two heights in points.
    private func drag(page app: XCUIApplication, from: CGFloat, to: CGFloat) {
        let top = app.coordinate(withNormalizedOffset: .zero)
        top.withOffset(CGVector(dx: app.frame.midX, dy: from)).press(
            forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: app.frame.midX, dy: to)),
            withVelocity: .slow, thenHoldForDuration: 0,
        )
    }

    func back(_ app: XCUIApplication, from title: String) {
        app.navigationBars[title].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["New report"].waitForExistence(timeout: 10))
    }
}
