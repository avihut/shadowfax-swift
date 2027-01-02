import Foundation
import IOKit
import Shadowfax
@testable import ShadowfaxReports
import Testing

struct Listing: Decodable {
    struct Entry: Decodable {
        let title: String
        let kind: String
        let file: String
        let size: Int
    }

    let format: Int
    let created: String
    let message: String
    let kind: String?
    let cause: String?
    let system: [String: String]
    let device: [String: String]
    let parts: [Entry]
}

/// A report that was packed and then opened with the system's own unzip.
struct Opened {
    let folder: URL
    let listing: Listing

    init(_ report: Report, into scratch: URL) throws {
        let unpacked = scratch.appending(path: "unpacked-\(UUID().uuidString)")
        let unzip = try run(URL(filePath: "/usr/bin/unzip"), ["-q", report.archive.path, "-d", unpacked.path])
        try #require(unzip.code == 0, "\(unzip.output)")
        let name = report.archive.deletingPathExtension().lastPathComponent
        #expect(try FileManager.default.contentsOfDirectory(atPath: unpacked.path) == [name])
        folder = unpacked.appending(path: name)
        listing = try JSONDecoder().decode(Listing.self, from: Data(contentsOf: folder.appending(path: "report.json")))
    }

    func text(_ file: String) throws -> String {
        try String(contentsOf: folder.appending(path: file), encoding: .utf8)
    }
}

/// The smallest PNG there is: one pixel.
let onePixel = Data(
    base64Encoded:
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==",
)!

private let day = Date(timeIntervalSince1970: 1_798_710_065)

/// A report with one part of every kind, and the app's own files it was made from.
@MainActor
private func fullReport(in scratch: URL) async throws -> (assembly: ReportAssembly, sources: [URL]) {
    let picture = scratch.appending(path: "Screenshot.png")
    try onePixel.write(to: picture)
    let recording = scratch.appending(path: "Voice note.m4a")
    try Data("not really sound".utf8).write(to: recording)
    let file = scratch.appending(path: "Trip store.sqlite")
    try Data("412 trips".utf8).write(to: file)
    // What the system keeps about a file, such as where it was downloaded from, must not travel with it.
    let note = Array(NSFullUserName().utf8)
    try #require(setxattr(picture.path, "com.apple.metadata:kMDItemWhereFroms", note, note.count, 0, 0) == 0)

    let smoothing = 4.5
    var draft = ReportDraft()
    draft.add("Screenshot", picture)
    draft.add("Voice note", recording)
    draft.add("Map", ["smoothing": smoothing, "raw points": true, "tiles": 14])
    draft.add("Log since this launch", "09:41:07 Error Tile failed\n09:41:05 Notice Pull started\n")
    draft.offer("Trip store") { file }

    let assembly = try ReportAssembly(draft, in: scratch.appending(path: "reports"))
    await assembly.makeAttached()
    try await assembly.make(5)
    return (assembly, [picture, recording, file])
}

@MainActor
struct ReportArchiveTests {
    @Test func `a report with every kind of part opens with unzip and prints with read-report`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let (assembly, sources) = try await fullReport(in: scratch)

        let report = try await assembly.archive(
            message: "The map stays grey after I open a trip from the list.", kind: .issue, cause: "shake", date: day,
        )
        #expect(report.archive.lastPathComponent == "report-20261231T094105Z.zip")

        let opened = try Opened(report, into: scratch)
        #expect(files(under: opened.folder) == [
            "parts/1-picture.png", "parts/2-recording.m4a", "parts/3-values.json", "parts/4-text.txt",
            "parts/5-file.sqlite", "report.json", "summary.txt",
        ])
        let listing = opened.listing
        #expect(listing.format == 1)
        #expect(listing.created == "2026-12-31T09:41:05Z")
        #expect(listing.message == "The map stays grey after I open a trip from the list.")
        #expect(listing.kind == "issue")
        #expect(listing.cause == "shake")
        #expect(listing.system["name"] == "macOS")
        #expect(listing.system["version"]?.isEmpty == false)
        #expect(listing.device["model"]?.isEmpty == false)
        #expect(listing.parts.map(\.title) == [
            "Screenshot", "Voice note", "Map", "Log since this launch", "Trip store",
        ])
        #expect(listing.parts.map(\.kind) == ["picture", "recording", "values", "text", "file"])
        for part in listing.parts {
            let data = try Data(contentsOf: opened.folder.appending(path: part.file))
            #expect(data.count == part.size, "\(part.file)")
        }
        #expect(try Data(contentsOf: opened.folder.appending(path: "parts/1-picture.png")) == onePixel)
        let summary = try opened.text("summary.txt")
        #expect(summary.hasPrefix("The map stays grey"))
        #expect(summary.contains("Log since this launch (text, "))

        // The app's files are still there: the package deletes only its own copies.
        #expect(sources.allSatisfy { FileManager.default.fileExists(atPath: $0.path) })

        let printed = try run(readReport, [report.archive.path])
        #expect(printed.code == 0)
        for expected in [
            "Format 1, made 2026-12-31T09:41:05Z", "kind: issue, cause: shake", "The map stays grey", "Parts: 5",
            "5. Trip store", "smoothing = 4.5", "raw points = true", "tiles = 14",
        ] {
            #expect(printed.output.contains(expected), "\(expected)")
        }
        let listed = try run(URL(filePath: "/usr/bin/unzip"), ["-l", report.archive.path])
        print(listed.output)
        print(printed.output)
    }

    @Test func `no name or id of the device or the person is anywhere in the archive`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let (assembly, _) = try await fullReport(in: scratch)
        let report = try await assembly.archive(message: "Nothing about me", kind: .feedback, date: day)
        let opened = try Opened(report, into: scratch)

        let expert = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPlatformExpertDevice"))
        defer { IOObjectRelease(expert) }
        func property(_ key: String) -> String? {
            IORegistryEntryCreateCFProperty(expert, key as CFString, nil, 0)?.takeRetainedValue() as? String
        }
        // Named, so that a failure says which one without writing it into a log.
        let secrets: [(String, String?)] = [
            ("device's name", Host.current().localizedName),
            ("host's name", ProcessInfo.processInfo.hostName),
            ("hardware UUID", property(kIOPlatformUUIDKey)),
            ("serial number", property(kIOPlatformSerialNumberKey)),
            ("user's short name", NSUserName()),
            ("user's full name", NSFullUserName()),
            ("home folder", NSHomeDirectory()),
        ]
        #expect(secrets.count(where: { $0.1?.isEmpty == false }) >= 5)

        var everything = try [("the zip itself", Data(contentsOf: report.archive))]
        for file in files(under: opened.folder) {
            try everything.append((file, Data(file.utf8) + Data(contentsOf: opened.folder.appending(path: file))))
        }
        var found: [String] = []
        for (label, secret) in secrets {
            // A name of three letters would turn up by chance.
            guard let secret, secret.count > 3 else { continue }
            for (place, data) in everything where data.range(of: Data(secret.utf8)) != nil {
                found.append("\(label) in \(place)")
            }
        }
        #expect(found.isEmpty)
    }

    @Test func `the files inside have the package's names, whatever the parts are called`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let odd = scratch.appending(path: "שלום 🐎.ex\u{202E}e")
        let noEnding = scratch.appending(path: "Makefile")
        try Data("x".utf8).write(to: odd)
        try Data("y".utf8).write(to: noEnding)
        let titles = ["Same", "Same", "", "a/b", "..", "../../etc/passwd", "🐎 مرحبا", "report.json", "two\nlines"]

        var draft = ReportDraft()
        for title in titles.dropLast(2) {
            draft.add(title, "text")
        }
        draft.add(titles[7], odd)
        draft.add(titles[8], noEnding)
        let assembly = try ReportAssembly(draft, in: scratch)
        await assembly.makeAttached()
        let opened = try await Opened(assembly.archive(message: "", date: day), into: scratch)

        #expect(opened.listing.parts.map(\.title) == titles)
        #expect(opened.listing.parts.map(\.file) == [
            "parts/1-text.txt", "parts/2-text.txt", "parts/3-text.txt", "parts/4-text.txt", "parts/5-text.txt",
            "parts/6-text.txt", "parts/7-text.txt", "parts/8-file", "parts/9-file",
        ])
        #expect(try opened.text("summary.txt").contains("- two lines (file, 1 bytes): parts/9-file"))
        #expect(try opened.text("summary.txt").hasPrefix("No words were written."))
        #expect(opened.listing.kind == nil)
    }

    @Test func `a link is followed, and what isn't a file fails and stays out`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let real = scratch.appending(path: "real.txt")
        let link = scratch.appending(path: "link.txt")
        try Data("the real words".utf8).write(to: real)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: real)

        var draft = ReportDraft()
        draft.add("Linked", link)
        draft.add("Missing", scratch.appending(path: "missing.txt"))
        draft.add("A folder", scratch)
        try draft.add("The web", #require(URL(string: "https://example.com/a.png")))
        let assembly = try ReportAssembly(draft, in: scratch.appending(path: "reports"))
        await assembly.makeAttached()

        #expect(assembly.items.map { $0.state.made != nil } == [true, false, false, false])
        for item in assembly.items.dropFirst() {
            guard case .failed = item.state else {
                Issue.record("\(item.title) didn't say it failed")
                continue
            }
        }
        let opened = try await Opened(assembly.archive(message: "m", date: day), into: scratch)
        #expect(opened.listing.parts.map(\.title) == ["Linked"])
        #expect(try opened.text("parts/1-file.txt") == "the real words")
    }

    @Test func `an offered part is made on request, can fail and be asked again, and can be removed`() async throws {
        struct Refused: Error {}
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        var tries = 0
        var draft = ReportDraft()
        draft.offer("Traffic") { () -> String in
            tries += 1
            if tries == 1 {
                throw Refused()
            }
            return "62 requests"
        }
        draft.add("Note", "n")
        let assembly = try ReportAssembly(draft, in: scratch)
        await assembly.makeAttached()
        #expect(tries == 0)

        await #expect(throws: Refused.self) { try await assembly.make(1) }
        guard case .failed = assembly.items[0].state else {
            Issue.record("it didn't say it failed")
            return
        }
        #expect(files(under: assembly.folder).count == 1)

        try await assembly.make(1)
        try await assembly.make(1)
        #expect(tries == 2)
        #expect(assembly.items[0].state.made?.size == 11)
        #expect(files(under: assembly.folder).count == 2)

        assembly.remove(1)
        assembly.remove(2)
        #expect(files(under: assembly.folder).isEmpty)
        #expect(assembly.items.map(\.title) == ["Traffic"])
        guard case .offered = assembly.items[0].state else {
            Issue.record("it isn't offered any more")
            return
        }
    }

    @Test func `nothing is left in the temporary folder, also after a failure`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let reports = scratch.appending(path: "reports")

        // Discarded after it was packed.
        let (assembly, _) = try await fullReport(in: scratch)
        _ = try await assembly.archive(message: "m", date: day)
        // The zip, in the packing's own folder, and beside it only the parts that were made.
        let packed = files(under: assembly.folder).filter { !$0.hasPrefix("made/") }
        #expect(packed.count == 1)
        #expect(packed.allSatisfy { $0.hasSuffix("/report-20261231T094105Z.zip") })
        assembly.discard()
        #expect(try FileManager.default.contentsOfDirectory(atPath: reports.path).isEmpty)

        // Packing fails half way: the parts that were made stay, and nothing of the archive does.
        let (broken, _) = try await fullReport(in: scratch)
        let lost = try #require(broken.items[3].state.made).url
        try FileManager.default.removeItem(at: lost)
        await #expect(throws: (any Error).self) { try await broken.archive(message: "m", date: day) }
        #expect(files(under: broken.folder).allSatisfy { $0.hasPrefix("made/") })

        // Let go of without a word.
        var forgotten: ReportAssembly? = try ReportAssembly(ReportDraft(), in: reports)
        let folder = try #require(forgotten).folder
        forgotten = nil
        #expect(!FileManager.default.fileExists(atPath: folder.path))
    }

    @Test func `a part removed or a report dropped while it is being made leaves nothing`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        for drop in [false, true] {
            var assembly: ReportAssembly?
            var late: Task<Void, Never>?
            var draft = ReportDraft()
            draft.offer("Slow") { () -> String in
                if drop {
                    assembly?.discard()
                } else {
                    late = assembly?.remove(1)
                }
                return "too late"
            }
            assembly = try ReportAssembly(draft, in: scratch)
            let made = try #require(assembly)
            // After a discard there is nowhere to write to, so it may throw.
            try? await made.make(1)
            await late?.value
            #expect(made.items.allSatisfy { $0.state.made == nil })
            #expect(files(under: made.folder).isEmpty)
            if drop {
                #expect(!FileManager.default.fileExists(atPath: made.folder.path))
            }
        }
    }
}

/// Packing while something else goes on: a cancel, a second packing, a part asked for again.
@MainActor
struct ReportPackingTests {
    @Test func `a packing that is cancelled leaves nothing, not even a folder`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let (assembly, _) = try await fullReport(in: scratch)

        let packing = Task { try await assembly.archive(message: "m", date: day) }
        packing.cancel()

        await #expect(throws: CancellationError.self) { try await packing.value }
        #expect(try FileManager.default.contentsOfDirectory(atPath: assembly.folder.path) == ["made"])
    }

    @Test func `two packings of the same second don't touch each other`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let (assembly, _) = try await fullReport(in: scratch)

        async let first = assembly.archive(message: "first", date: day)
        async let second = assembly.archive(message: "second", date: day)
        let (one, two) = try await (first, second)

        #expect(one.archive != two.archive)
        #expect(try Opened(one, into: scratch).listing.message == "first")
        #expect(try Opened(two, into: scratch).listing.message == "second")
        #expect(try Opened(two, into: scratch).listing.parts.count == 5)
    }

    @Test func `a part asked for again while it is still being made takes the newer answer`() async throws {
        struct Refused: Error {}
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        var waiting: [CheckedContinuation<String, any Error>] = []
        var draft = ReportDraft()
        draft.offer("Slow") { () -> String in
            try await withCheckedThrowingContinuation { waiting.append($0) }
        }
        let assembly = try ReportAssembly(draft, in: scratch)

        let first = Task { try? await assembly.make(1) }
        while waiting.count < 1 {
            await Task.yield()
        }
        assembly.remove(1)
        let second = Task { try? await assembly.make(1) }
        while waiting.count < 2 {
            await Task.yield()
        }
        waiting[0].resume(throwing: Refused())
        await first.value
        #expect(!assembly.items[0].state.isFailed)
        waiting[1].resume(returning: "the second")
        await second.value

        #expect(assembly.items[0].state.made?.size == 10)
    }

    @Test func `packing again after a failed send gives the same report`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let (assembly, _) = try await fullReport(in: scratch)
        _ = try await assembly.archive(message: "first", date: day)
        let again = try await assembly.archive(message: "second", date: day)
        #expect(try Opened(again, into: scratch).listing.message == "second")
    }
}
