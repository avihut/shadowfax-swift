import CoreGraphics

/// Whether every pixel of a picture is black, which is what the renderer starts from and what a drawing that failed
/// leaves: a see-through window over the app's, drawn into an opaque context, made the whole picture black. A picture
/// of any other single colour is a screen of that colour.
///
/// It reads the picture whole only when it is black, and otherwise as far as the first pixel that isn't.
func isAllBlack(_ image: CGImage) -> Bool {
    // A context of its own, so that the order of the bytes is known: the renderer's differs from screen to screen.
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
          let context = CGContext(
              data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
              bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue,
          )
    else { return false }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    guard let data = context.data else { return false }
    let pixels = UnsafeRawBufferPointer(start: data, count: context.bytesPerRow * image.height)
    // Red, green and blue, and a fourth byte that says nothing.
    return pixels.bindMemory(to: UInt32.self).allSatisfy { UInt32(bigEndian: $0) & 0xFFFF_FF00 == 0 }
}
