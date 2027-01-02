import notify
import XCTest

/// How these tests move about and read the screen.
@MainActor
extension XCTestCase {
    /// A shake as the Simulator's menu sends it. The test runner is inside the simulator, so this reaches the
    /// app in front.
    func shake() {
        notify_post("com.apple.UIKit.SimulatorShake")
    }

    /// Time for something that must not happen to have happened.
    func pause() {
        _ = XCTWaiter.wait(for: [expectation(description: "a pause")], timeout: 1.5)
    }

    /// Pulls the sheet up by its bar, where the grabber is.
    func pullUp(_ app: XCUIApplication, _ title: String) {
        let bar = app.navigationBars[title]
        bar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).press(
            forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.05)),
        )
        pause()
    }

    /// Whether a tap at `element` lands on it. `isHittable` alone also says yes to a row of which only two points show
    /// at the foot of the screen, and the tap at the middle of that sliver is the home indicator's: seen on iOS 18.6.
    func isClear(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        // shortcut: the home indicator's 34 points, as on the iPhones the taps run on. The real thing asks the app for
        // its window's safe area.
        element.exists && element.isHittable && element.frame.midY < app.frame.maxY - 34
    }

    /// Down a low menu, by a drag that stays inside it.
    func scroll(_ app: XCUIApplication, to element: XCUIElement, from: Double, to: Double) {
        // It stops at the first yes: a `for … where` would ask all 20 times, and drag only on a no.
        for _ in 1 ... 20 {
            if isClear(element, in: app) {
                break
            }
            drag(app, from: from, to: to)
        }
        XCTAssertTrue(isClear(element, in: app), "\(element) is not on the screen")
    }

    /// For a launch whose test asks `menuIsModal()`: where the app is to write its answer.
    var modalEnvironment: [String: String] {
        ["TRAIL_LOG_MODAL": NSTemporaryDirectory() + "menu-is-modal"]
    }

    /// What the menu's window itself answers to `accessibilityViewIsModal`: "yes", "no" or "no menu", and nil where
    /// the app gives no answer. The window is asked, since the tap test finds the app's rows behind every menu, the
    /// ordinary one too, so that finding them says nothing.
    func menuIsModal() -> String? {
        asked("TrailLog.sayModal")
    }

    /// Every window the app has, a line each, by its class, and nil where the app gives no answer. The app is asked,
    /// since a tap test sees a window but not what kind it is.
    func windowClasses() -> String? {
        asked("TrailLog.sayWindows")
    }

    private func asked(_ question: String) -> String? {
        let file = NSTemporaryDirectory() + "menu-is-modal"
        try? FileManager.default.removeItem(atPath: file) // an older answer is no answer
        notify_post(question)
        for _ in 1 ... 50 {
            Thread.sleep(forTimeInterval: 0.1)
            if let answer = try? String(contentsOfFile: file, encoding: .utf8) {
                return answer
            }
        }
        return nil
    }

    /// Closes the system's share sheet, as a person does.
    func closeShareSheet(_ app: XCUIApplication) {
        let sheet = app.otherElements["ActivityListView"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 20))
        pause() // for the sheet to come to rest
        if #available(iOS 26, *) {
            // It comes as a floating panel with no close button: a tap outside it closes it. A point of the app's, and
            // not of a "PopoverDismissRegion": one can be several screens large, and a point of it off the screen.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)).tap()
        } else {
            // It has a close button of its own, in the language of the app. The menu's says the same, and is not it.
            // shortcut: English and the two likely Hebrew words for it. The Hebrew tests were not run on iOS 18.
            let notTheMenus = NSPredicate(format: "label IN {'Close', 'סגור', 'סגירה'} AND identifier != 'menu.close'")
            app.buttons.matching(notTheMenus).firstMatch.tap()
        }
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 20))
    }

    /// A kept switch outlives its test: with slow animations left on, every test after it would crawl.
    func turnSlowAnimationsOffShouldThisFail() {
        addTeardownBlock { @MainActor in
            guard self.testRun?.hasSucceeded == false else { return }
            let app = self.launched("-openDebugMenu", "YES")
            XCTAssertTrue(app.buttons["menu.close"].waitForExistence(timeout: 60))
            self.pause()
            self.pullUp(app, "Trail tools")
            let slow = app.switches["menu.slowAnimations"]
            if slow.value as? String == "1" {
                self.flip(slow)
            }
        }
    }

    /// Every window's speed is a fifth.
    func isSlowed(_ speeds: XCUIElement) -> Bool {
        reads(speeds, "0.2")
    }

    /// Every window's speed is the system's.
    func isAsUsual(_ speeds: XCUIElement) -> Bool {
        reads(speeds, "1")
    }

    private func reads(_ speeds: XCUIElement, _ speed: String) -> Bool {
        let read = speeds.label.split(separator: " ").dropFirst()
        return !read.isEmpty && read.allSatisfy { $0 == speed }
    }

    /// The image's pixels from black, 0, to white, row by row from the top.
    func grays(_ image: CGImage) -> [UInt8] {
        let width = image.width, height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height)
        pixels.withUnsafeMutableBytes { bytes in
            CGContext(
                data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue,
            )?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return pixels
    }

    /// How far the black square has come along the white track, in hundredths of its way, as the screen shows it
    /// now, taken of the whole screen. Minus one where the square is not seen.
    func howFarAcross(_ track: CGRect, screenWidth: CGFloat) -> Int {
        guard let screen = XCUIScreen.main.screenshot().image.cgImage else { return -1 }
        let scale = CGFloat(screen.width) / screenWidth
        let line = CGRect(x: track.minX * scale, y: track.midY * scale, width: track.width * scale, height: 1)
        guard let row = screen.cropping(to: line), let first = grays(row).firstIndex(where: { $0 < 60 }) else {
            return -1
        }
        // The square is 20 points of the track's 220.
        return Int((CGFloat(first) / scale / (track.width - 20) * 100).rounded())
    }

    /// Whether the text drawn in `element` ends, at its right, in a mark that stands only in the upper part of the
    /// line, such as a degree sign, and begins with one that reaches its foot.
    func endsInASmallSign(_ element: XCUIElement) -> Bool {
        guard let image = element.screenshot().image.cgImage else { return false }
        let width = image.width, height = image.height
        let pixels = grays(image)
        // The first pixel is the row's own background.
        let ink = (0 ..< width * height).filter { abs(Int(pixels[$0]) - Int(pixels[0])) > 60 }
        let columns = ink.map { $0 % width }, lines = ink.map { $0 / width }
        guard let left = columns.min(), let right = columns.max(), let top = lines.min(), let foot = lines.max(),
              right > left
        else { return false }
        func lowest(_ columns: ClosedRange<Int>) -> Int {
            ink.filter { columns.contains($0 % width) }.map { $0 / width }.max() ?? 0
        }
        let edge = (right - left) / 6
        let middle = top + (foot - top) * 3 / 4
        return lowest(left ... left + edge) > middle && lowest(right - edge ... right) < middle
    }
}
