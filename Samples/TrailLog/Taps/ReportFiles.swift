import UIKit
import XCTest

/// What the composer's taps read of what a report leaves on the phone: its folders, and the zip itself.
@MainActor
extension ReportTaps {
    /// Reads the zip the share sheet was handed: the list in it, and that nothing in it says whose phone this is.
    /// The zip is kept with the test's results, for `tools/read-report`.
    func readArchive(message: String, titles: [String]) throws {
        let packings = try reportFolders().flatMap {
            try FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil)
        }
        let zips = try packings.flatMap {
            try FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil)
        }.filter { $0.pathExtension == "zip" }
        XCTAssertEqual(zips.count, 1, "\(zips)")
        let zip = try XCTUnwrap(zips.first)

        let kept = XCTAttachment(contentsOfFile: zip)
        kept.name = zip.lastPathComponent
        kept.lifetime = .keepAlways
        add(kept)

        let bytes = try Data(contentsOf: zip)
        let entries = try unzipped(bytes)
        let list = try XCTUnwrap(entries.first { $0.key.hasSuffix("/report.json") }?.value)
        let report = try XCTUnwrap(try JSONSerialization.jsonObject(with: list) as? [String: Any])
        XCTAssertEqual(report["message"] as? String, message)
        XCTAssertEqual(report["kind"] as? String, "issue")
        XCTAssertEqual((report["parts"] as? [[String: Any]])?.compactMap { $0["title"] as? String }, titles)
        XCTAssertEqual((report["system"] as? [String: String])?["name"], "iOS")

        // Named, so that a failure says which one without writing it into a log.
        let environment = ProcessInfo.processInfo.environment
        let host = environment["SIMULATOR_HOST_HOME"]
        let secrets: [(String, String?)] = [
            ("simulator's id", environment["SIMULATOR_UDID"]),
            ("simulator's name", environment["SIMULATOR_DEVICE_NAME"]),
            ("vendor id", UIDevice.current.identifierForVendor?.uuidString),
            ("host's name", ProcessInfo.processInfo.hostName),
            ("host user's home", host),
            ("host user's name", host.map { URL(filePath: $0).lastPathComponent }),
            ("the app's folder", packings.first?.pathComponents.dropLast(3).last),
            ("a file's side note", "trail-log-side-note"),
        ]
        XCTAssertGreaterThanOrEqual(secrets.count(where: { $0.1?.isEmpty == false }), 6)
        var found: [String] = []
        for (label, secret) in secrets {
            // A name of three letters would turn up by chance.
            guard let secret, secret.count > 3 else { continue }
            for (place, data) in [("the zip itself", bytes)] + entries.map({ ($0.key, Data($0.key.utf8) + $0.value) })
                where data.range(of: Data(secret.utf8)) != nil {
                found.append("\(label) in \(place)")
            }
        }
        XCTAssertEqual(found, [])
    }

    /// Every file in a zip without a comment, as the system writes it, unpacked, by its name.
    func unzipped(_ zip: Data) throws -> [String: Data] {
        func number(_ at: Int, _ bytes: Int) -> Int {
            (0 ..< bytes).reduce(0) { $0 + Int(zip[at + $1]) << (8 * $1) }
        }
        let end = zip.count - 22
        XCTAssertEqual(number(end, 4), 0x0605_4B50, "the zip's last record")
        var at = number(end + 16, 4)
        var files: [String: Data] = [:]
        for _ in 0 ..< number(end + 10, 2) {
            let method = number(at + 10, 2), packed = number(at + 20, 4), name = number(at + 28, 2)
            let local = number(at + 42, 4)
            let start = local + 30 + number(local + 26, 2) + number(local + 28, 2)
            let path = String(bytes: zip[at + 46 ..< at + 46 + name], encoding: .utf8) ?? ""
            let stored = zip.subdata(in: start ..< start + packed)
            if !path.hasSuffix("/") {
                files[path] = method == 0 ? stored : try (stored as NSData).decompressed(using: .zlib) as Data
            }
            at += 46 + name + number(at + 30, 2) + number(at + 32, 2)
        }
        return files
    }

    /// The files the system's preview was handed, and whether each can be read.
    func previewed() -> String {
        let said = reportFolders().flatMap { folder in
            let shown = folder.appending(path: "shown")
            return (FileManager.default.subpaths(atPath: shown.path(percentEncoded: false)) ?? []).compactMap { path in
                let file = shown.appending(path: path)
                guard !file.hasDirectoryPath, let data = try? Data(contentsOf: file) else { return "\(path): unread" }
                return "\(path): \(data.count) bytes, \(String(data: data, encoding: .utf8) ?? "not text")"
            }
        }
        return said.isEmpty ? "no file was handed over" : said.joined(separator: "; ")
    }

    func waitForNoReportFolders() -> Bool {
        for _ in 1 ... 20 {
            if reportFolders().isEmpty {
                return true
            }
            pause()
        }
        return false
    }
}

/// A report's folders and its picture, for any test that takes a picture.
extension XCTestCase {
    /// The folders reports are made in, in whichever app's temporary folder.
    nonisolated func reportFolders() -> [URL] {
        let manager = FileManager.default
        let apps = URL(filePath: NSHomeDirectory()).deletingLastPathComponent()
        let all = (try? manager.contentsOfDirectory(at: apps, includingPropertiesForKeys: nil)) ?? []
        return all.flatMap { app in
            let inside = try? manager.contentsOfDirectory(
                at: app.appending(path: "tmp"), includingPropertiesForKeys: nil,
            )
            return (inside ?? []).filter { $0.lastPathComponent.hasPrefix("shadowfax-") }
        }
    }

    nonisolated func removeReportFolders() {
        for folder in reportFolders() {
            try? FileManager.default.removeItem(at: folder)
        }
    }

    /// Reads the report's own copy of the picture, once every part is made. A drawing that failed is one colour all
    /// over, which no screen of Trail Log is, and a screen has no pixel that is see-through.
    ///
    /// - Parameter screen: A screenshot from before the composer: down the middle of the top of it, what the screen
    ///   shows lit is not to be black in the picture. A drawing that failed behind a sheet is black there only.
    /// - Parameter isPaintedRed: The app is red all over, so the picture may be one colour: red is asked of it then.
    @MainActor
    func checkThePicture(_ app: XCUIApplication, against screen: CGImage? = nil, isPaintedRed: Bool = false) {
        let send = element(app, "composer.send")
        XCTAssertTrue(holds(NSPredicate(format: "isEnabled == true"), of: send, within: 30), "every part is made")
        let pictures = reportFolders().flatMap { folder in
            let made = folder.appending(path: "made")
            let inside = try? FileManager.default.contentsOfDirectory(at: made, includingPropertiesForKeys: nil)
            return (inside ?? []).filter { $0.pathExtension == "png" }
        }
        XCTAssertEqual(pictures.count, 1, "one picture was made: \(pictures)")
        guard let file = pictures.first,
              let image = UIImage(contentsOfFile: file.path(percentEncoded: false))?.cgImage
        else { return XCTFail("the picture can't be read") }
        let pixels = pixels(of: image)
        if isPaintedRed {
            let middle = pixels[image.height / 2 * image.width + image.width / 2]
            let (red, green, blue) = (middle & 0xFF, middle >> 8 & 0xFF, middle >> 16 & 0xFF)
            XCTAssertTrue(red > 180 && green < 120 && blue < 120, "the picture of the red app isn't red")
        } else {
            XCTAssertFalse(pixels.allSatisfy { $0 == pixels.first }, "the picture is one colour all over")
        }
        // The fourth byte of a pixel, and so the highest of its number, is how opaque it is.
        XCTAssertTrue(pixels.allSatisfy { $0 >> 24 == 0xFF }, "some of the picture is see-through")
        guard let screen else { return }
        // On iOS 18.6 a screenshot has been a pixel narrower than the screen and the picture of it.
        XCTAssertLessThanOrEqual(abs(screen.width - image.width), 1, "the picture is the screen's width")
        XCTAssertLessThanOrEqual(abs(screen.height - image.height), 1, "the picture is the screen's height")
        let shown = self.pixels(of: screen)
        let black = (0 ..< min(image.height, screen.height) / 10).filter { row in
            // Each by the length of its own rows.
            let lit = shown[row * screen.width + screen.width / 2]
            let drawn = pixels[row * image.width + image.width / 2]
            // Red alone, and well above black: an edge that is drawn soft is not taken for a lit one.
            return lit & 0xFF > 64 && drawn & 0x00FF_FFFF == 0
        }
        XCTAssertEqual(black, [], "black in the picture where the screen is lit")
    }

    /// A number for each pixel, row by row from the top: how opaque it is in the highest byte, its red in the lowest.
    private func pixels(of image: CGImage) -> [UInt32] {
        var pixels = [UInt32](repeating: 0, count: image.width * image.height)
        pixels.withUnsafeMutableBytes { bytes in
            CGContext(
                data: bytes.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
            )?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        }
        return pixels
    }
}
