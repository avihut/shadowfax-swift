@testable import ShadowfaxReports
import Testing

struct PageDragTests {
    @Test func `a press is a drag's while the finger is on the page and just after, and no longer`() {
        var drag = PageDrag()
        let start = ContinuousClock.now
        #expect(!drag.tookThePress(at: start))

        drag.began()
        #expect(drag.tookThePress(at: start + .seconds(5)))

        drag.ended(at: start)
        #expect(drag.tookThePress(at: start + .milliseconds(100)))
        #expect(!drag.tookThePress(at: start + .milliseconds(400)))
    }
}
