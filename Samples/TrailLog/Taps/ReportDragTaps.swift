import XCTest

/// Drags that begin on a button of the report's page: they scroll it, and press nothing.
@MainActor
extension ReportTaps {
    func testADragThatBeginsOnAButtonOfTheReportPressesNothing() {
        let app = launched("-TrailLogMarkedFile", "YES")
        openComposer(app)
        // With a line written a pull down can't close the composer.
        type("abc", into: element(app, "composer.words"), of: app)

        // The picture, the x on it, a card that opens in the system's preview, its x, and a card of lines.
        let picture = element(app, "composer.part.1.open")
        let before = picture.frame.minY
        drag(from: reveal(picture, in: app), by: -120)
        expectNothingPressed(app, by: "a drag up from the picture")
        XCTAssertLessThan(picture.frame.minY, before, "the drag did not scroll, so it shows nothing")
        for id in ["1.remove", "2.open", "2.remove", "3.open"] {
            drag(from: reveal(element(app, "composer.part.\(id)"), in: app), by: -120)
            expectNothingPressed(app, by: "a drag up from \(id)")
        }
        // Down too, from the top of the page, where the sheet itself may take the drag.
        drag(from: reveal(element(app, "composer.part.1.open"), in: app), by: 150)
        expectNothingPressed(app, by: "a pull down from the picture")

        for part in 1 ... 4 {
            XCTAssertTrue(element(app, "composer.part.\(part).open").exists, "part \(part) is gone")
        }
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
