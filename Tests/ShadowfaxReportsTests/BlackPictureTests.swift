import CoreGraphics
@testable import ShadowfaxReports
import Testing

/// What tells a drawing that failed from a picture of the app.
struct BlackPictureTests {
    /// A picture of one colour, with one pixel of another where `dot` is given.
    private func picture(
        red: CGFloat, green: CGFloat, blue: CGFloat, dot: CGFloat? = nil,
    ) throws -> CGImage {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(
            data: nil, width: 37, height: 61, bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue,
        ))
        context.setFillColor(red: red, green: green, blue: blue, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 37, height: 61))
        if let dot {
            context.setFillColor(red: dot, green: dot, blue: dot, alpha: 1)
            context.fill(CGRect(x: 36, y: 0, width: 1, height: 1))
        }
        return try #require(context.makeImage())
    }

    @Test func `a picture that is black all over is told`() throws {
        #expect(try isAllBlack(picture(red: 0, green: 0, blue: 0)))
    }

    @Test func `one pixel that is not black, or any other one colour, is a picture`() throws {
        #expect(try !isAllBlack(picture(red: 0, green: 0, blue: 0, dot: 1)))
        let dim = 1.0 / 255
        #expect(try !isAllBlack(picture(red: 0, green: 0, blue: 0, dot: dim)))
        #expect(try !isAllBlack(picture(red: dim, green: dim, blue: dim)))
        #expect(try !isAllBlack(picture(red: 1, green: 0, blue: 0)))
        #expect(try !isAllBlack(picture(red: 0, green: 0, blue: 1)))
        #expect(try !isAllBlack(picture(red: 1, green: 1, blue: 1)))
    }
}
