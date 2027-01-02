/// Whether a button of the report's page was pressed by a drag that scrolled it. iOS 18, with a scroll view in a
/// sheet, doesn't take a button's touch away as the scroll begins: the page scrolls, and the button under the finger
/// is pressed as the finger lifts.
struct PageDrag {
    private var isDragging = false
    private var letGo: ContinuousClock.Instant?

    /// A finger has begun to scroll the page.
    mutating func began() {
        isDragging = true
    }

    /// The finger has left the page.
    mutating func ended(at now: ContinuousClock.Instant = .now) {
        isDragging = false
        letGo = now
    }

    /// True while a finger drags, and for a moment after: the scroll's end may be told before the press.
    func tookThePress(at now: ContinuousClock.Instant = .now) -> Bool {
        isDragging || letGo.map { now - $0 < .milliseconds(300) } ?? false
    }
}
