import Foundation
import ImageIO
import Shadowfax
@testable import ShadowfaxReports
import Testing
import UniformTypeIdentifiers

/// Which pictures the composer shows as pictures.
@MainActor
struct StillPictureTests {
    @Test func `only a still picture that can be drawn is shown as a picture, and the rest stay pictures in the report`(
    )
        async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let frame = try #require(CGImageSourceCreateWithData(onePixel as CFData, nil).flatMap {
            CGImageSourceCreateImageAtIndex($0, 0, nil)
        })
        let moving = NSMutableData()
        let gif = try #require(CGImageDestinationCreateWithData(moving, UTType.gif.identifier as CFString, 2, nil))
        CGImageDestinationAddImage(gif, frame, nil)
        CGImageDestinationAddImage(gif, frame, nil)
        try #require(CGImageDestinationFinalize(gif))

        var draft = ReportDraft()
        for (name, data) in [
            ("still.png", onePixel), ("words.png", Data("no picture".utf8)),
            ("empty.png", Data()), ("drawing.svg", Data("<svg xmlns='http://www.w3.org/2000/svg'/>".utf8)),
            ("moving.gif", moving as Data),
        ] {
            let file = scratch.appending(path: name)
            try data.write(to: file)
            draft.add(name, file)
        }
        let assembly = try ReportAssembly(draft, in: scratch.appending(path: "reports"))
        await assembly.makeAttached()

        let made = assembly.items.compactMap(\.state.made)
        #expect(made.map(\.isStill) == [true, false, false, false, false])
        #expect(made.map(\.kind) == Array(repeating: .picture, count: 5))
    }
}
