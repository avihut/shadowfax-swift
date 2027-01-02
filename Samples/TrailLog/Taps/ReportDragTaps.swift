import XCTest

/// Drags that begin on a button of the report's page: they scroll it, and press nothing.
@MainActor
extension ReportTaps {
    func testADragThatBeginsOnAButtonOfTheReportPressesNothing() {
        let app = launched("-TrailLogMarkedFile", "YES")
        openComposer(app)
        // With a line written a pull down can't close the composer.
        type("abc", into: element(app, "composer.words"), of: app)

        // Down first, while the page is at its top, where the sheet itself may take the drag. What gives way here
        // springs back, so nothing is held to have moved: where things stand is written down.
        let picture = element(app, "composer.part.1.open"), bar = app.navigationBars["New report"]
        XCTAssertTrue(picture.isHittable, "no picture to pull at")
        let stood = (picture.frame.minY, bar.frame.minY)
        drag(from: picture, by: 100)
        note(
            "drag-down",
            "a pull down from the picture at the top: the picture stood at \(Int(stood.0)), "
                + "now \(position(of: picture)); the bar stood at \(Int(stood.1)), now \(position(of: bar))",
        )
        expectNothingPressed(app, by: "a pull down from the picture")

        // The picture, the x on it, a card that opens in the system's preview, its x, and a card of lines.
        for id in ["1.open", "1.remove", "2.open", "2.remove", "3.open"] {
            dragFromPart(app, id)
        }

        for part in 1 ... 4 {
            XCTAssertTrue(element(app, "composer.part.\(part).open").exists, "part \(part) is gone")
        }
        tapAfterAFling(app)
    }

    /// A drag up from a button of the page: the button comes up with it, and nothing is pressed.
    private func dragFromPart(_ app: XCUIApplication, _ id: String) {
        let button = reveal(element(app, "composer.part.\(id)"), in: app)
        makeRoom(app, 130) // a drag at the page's end moves nothing and shows nothing
        let before = button.frame.minY
        drag(from: button, by: -120)
        note("drag-up-\(id)", "the button stood at \(Int(before)), now \(position(of: button))")
        expectNothingPressed(app, by: "a drag up from \(id)")
        XCTAssertLessThan(button.frame.minY, before - 30, "the drag from \(id) did not scroll, so it shows nothing")
    }

    private func position(of element: XCUIElement) -> String {
        element.exists ? "\(Int(element.frame.minY))" : "gone"
    }

    /// Pulls the page back where less than `points` of it are left under the keyboard, by a drag at its edge, where
    /// there is no button.
    private func makeRoom(_ app: XCUIApplication, _ points: CGFloat) {
        let end = app.staticTexts.matching(NSPredicate(format: "label CONTAINS ' parts'")).firstMatch
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(end.exists && keyboard.exists, "no foot of the page, or no keyboard")
        let room = end.frame.maxY - (keyboard.frame.minY - 44)
        guard room < points else { return }
        let from = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: 6, dy: keyboard.frame.minY - 200))
        from.press(
            forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: points - room + 15)),
            withVelocity: .slow, thenHoldForDuration: 0,
        )
        pause()
        note("drag-room", "\(Int(room)) points were left under the keyboard, and the page was pulled back")
    }

    // shortcut: written down and not held. XCUITest waits for the app to be still before it taps, so the tap may come
    // after the glide. The real thing taps while the page still moves, on a phone.
    private func tapAfterAFling(_ app: XCUIApplication) {
        let card = reveal(element(app, "composer.part.3.open"), in: app)
        makeRoom(app, 130)
        let keyboard = app.keyboards.firstMatch
        let from = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: 6, dy: keyboard.frame.minY - 80))
        let began = Date(), before = position(of: card)
        from.press(
            forDuration: 0.01, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -100)),
            withVelocity: .fast, thenHoldForDuration: 0,
        )
        let flung = position(of: card)
        card.tap()
        let took = Date().timeIntervalSince(began)
        pause()
        let opened = !element(app, "composer.send").isHittable
        note(
            "drag-fling",
            "the card stood at \(before), at \(flung) after the fling; tapped within "
                + "\(String(format: "%.1f", took)) s of it: \(opened ? "the card opened" : "nothing opened")",
        )
    }

    private func drag(from element: XCUIElement, by points: CGFloat) {
        let start = element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: points)),
            withVelocity: .slow, thenHoldForDuration: 0,
        )
        pause() // for a page that was opened to be there
    }

    private func expectNothingPressed(_ app: XCUIApplication, by what: String) {
        XCTAssertTrue(element(app, "composer.send").isHittable, "\(what) opened something")
        XCTAssertEqual(previewed(), "no file was handed over", what)
    }
}
