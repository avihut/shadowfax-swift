import Foundation
import Shadowfax
@testable import ShadowfaxReports
import Testing

/// Stands in for the share sheet: reads what it was handed, and answers as the test says.
@MainActor
private final class Destination {
    var answer: @MainActor () async throws -> Bool = { true }
    private(set) var reports: [Listing] = []
    private let scratch: URL

    init(_ scratch: URL) {
        self.scratch = scratch
    }

    func deliver(_ report: Report) async throws -> Bool {
        // Read while it is there: the composer deletes it when it closes.
        try reports.append(Opened(report, into: scratch).listing)
        return try await answer()
    }
}

@MainActor
private struct Bench {
    let scratch: URL
    let destination: Destination
    /// Where the composer makes its reports.
    let folder: URL

    init() throws {
        scratch = try scratchFolder()
        destination = Destination(scratch)
        folder = scratch.appending(path: "reports")
    }

    func composer(
        words: String = "",
        picture: Picture? = nil,
        attached: String? = nil,
        collect: @MainActor (ReportDraft) -> ReportDraft = { $0 },
    ) throws -> Composer {
        try Composer(
            words: words, picture: picture, attached: attached, collect: collect, in: folder,
            deliver: destination.deliver,
        )
    }

    func end() {
        try? FileManager.default.removeItem(at: scratch)
    }
}

/// Adds one part of text.
@MainActor
private func note(_ draft: ReportDraft) -> ReportDraft {
    var draft = draft
    draft.add("Note", "n")
    return draft
}

/// Suspends a delivery until the test answers it.
@MainActor
private final class Held {
    private var waiting: CheckedContinuation<Bool, Never>?

    func wait() async -> Bool {
        await withCheckedContinuation { waiting = $0 }
    }

    func asked() async {
        while waiting == nil {
            await Task.yield()
        }
    }

    func answer(_ went: Bool) {
        waiting?.resume(returning: went)
        waiting = nil
    }
}

private extension Composer {
    var now: String {
        switch phase {
        case .writing: "writing"
        case .sending: "sending"
        case .sent: "sent"
        case .notSent: "not sent"
        }
    }

    /// As a reporter does it: once the parts are there to be seen.
    func sendAndWait() async {
        await making?.value
        send()
        await sending?.value
    }
}

@MainActor
struct ComposerTests {
    @Test func `the words, the picture, what was attached and what extensions add go, in that order`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(
            words: "The map stays grey", picture: { onePixel }, attached: "trip 4",
            collect: { draft in
                var draft = draft
                draft.add("Map", ["tiles": 14])
                return draft
            },
        )

        await composer.sendAndWait()

        let listing = try #require(bench.destination.reports.first)
        #expect(listing.message == "The map stays grey")
        #expect(listing.kind == "issue")
        #expect(listing.cause == nil)
        #expect(listing.parts.map(\.title) == ["As captured", "Details", "Map"])
        #expect(listing.parts.map(\.kind) == ["picture", "text", "values"])
        #expect(composer.now == "sent")
    }

    @Test func `the picture is on the disk once, as the report's own copy`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(picture: { onePixel })

        await composer.making?.value

        #expect(composer.parts.map(\.state.made?.kind) == [.picture])
        #expect(composer.size == onePixel.count)
        let left = files(under: bench.folder)
        #expect(left.count == 1)
        #expect(left.allSatisfy { $0.hasPrefix("shadowfax-report-") })
    }

    @Test func `backing out goes back to the report, and what is removed then is not in the next one`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(attached: "trip 4", collect: note)
        bench.destination.answer = { false }
        await composer.sendAndWait()
        #expect(composer.now == "writing")

        composer.remove(1)
        bench.destination.answer = { true }
        await composer.sendAndWait()

        #expect(bench.destination.reports.map { $0.parts.map(\.title) } == [["Details", "Note"], ["Note"]])
    }

    @Test func `with no words and no part there is nothing to send`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(words: " \n")

        await composer.sendAndWait()

        #expect(composer.hasNothing)
        #expect(composer.now == "writing")
        #expect(bench.destination.reports.isEmpty)
        composer.words = "a line"
        #expect(!composer.hasNothing)
    }

    @Test func `nothing is removed while the report is on its way`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(collect: note)
        bench.destination.answer = { [weak composer] in
            composer?.remove(1)
            return true
        }

        await composer.sendAndWait()

        #expect(composer.parts.map(\.title) == ["Note"])
    }

    @Test func `nothing goes while a part is still being made, since it has not been seen`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(words: "w", picture: { onePixel }, attached: "trip 4")

        // Nothing has run yet: both parts are still to be made.
        #expect(!composer.canSend)
        composer.send()
        #expect(composer.now == "writing")
        #expect(composer.sending == nil)

        await composer.making?.value
        #expect(composer.canSend)
        #expect(bench.destination.reports.isEmpty)
    }

    @Test func `a part that is still being made can be removed, and then the rest goes`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(picture: { onePixel }, attached: "trip 4")

        composer.remove(1) // the picture, not yet written
        await composer.sendAndWait()

        #expect(bench.destination.reports.map { $0.parts.map(\.title) } == [["Details"]])
        #expect(files(under: bench.folder).allSatisfy { !$0.hasPrefix("shadowfax-screen-") })
    }

    @Test func `a part that couldn't be made holds nothing back, and is not in the report`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let missing = bench.scratch.appending(path: "missing.txt")
        let composer = try bench.composer(words: "w", collect: { draft in
            var draft = draft
            draft.add("Gone", missing)
            return draft
        })

        await composer.making?.value
        #expect(composer.parts.map(\.state.isFailed) == [true])

        await composer.sendAndWait()
        #expect(bench.destination.reports.map(\.parts.count) == [0])
    }

    @Test func `the Stop button goes back to the report, and nothing is handed over`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(words: "w", collect: note)

        await composer.making?.value
        composer.send()
        composer.stop()
        #expect(composer.now == "writing")
        await composer.sending?.value

        #expect(composer.now == "writing")
        #expect(bench.destination.reports.isEmpty)
    }

    @Test func `a Stop while it is being handed over stands, whatever comes back`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(words: "w")
        let held = Held()
        bench.destination.answer = { await held.wait() }

        await composer.making?.value
        composer.send()
        await held.asked()
        composer.stop()
        held.answer(true)
        await composer.sending?.value

        #expect(composer.now == "writing")
    }

    @Test func `a delivery that fails says so, and is tried again or left`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(words: "w")
        bench.destination.answer = { throw CocoaError(.fileWriteOutOfSpace) }

        await composer.sendAndWait()
        #expect(composer.now == "not sent")
        composer.back()
        #expect(composer.now == "writing")

        await composer.sendAndWait()
        bench.destination.answer = { true }
        await composer.sendAndWait() // Try again, from "Not sent"
        #expect(composer.now == "sent")
        #expect(bench.destination.reports.count == 3)
    }

    @Test func `closing stops the work, deletes what was made and leaves nothing behind`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        var composer: Composer? = try bench.composer(words: "w", picture: { onePixel }, collect: note)
        weak var kept: Composer?
        kept = composer
        let held = Held()
        bench.destination.answer = { await held.wait() }
        await composer?.making?.value
        composer?.send()
        await held.asked()

        composer?.close()
        held.answer(true)
        await composer?.sending?.value
        await composer?.making?.value
        composer = nil

        #expect(kept == nil)
        #expect(files(under: bench.folder).isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: bench.folder.path).isEmpty)
    }

    @Test func `a swipe closes it only where nothing written would be lost`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(collect: note)
        #expect(composer.maySwipeAway)

        composer.words = "a line"
        #expect(!composer.maySwipeAway)

        // A share sheet that is up takes the swipes and the taps itself, and must get them.
        await composer.making?.value
        composer.send()
        #expect(!composer.maySwipeAway)
        composer.isCovered = true
        #expect(composer.maySwipeAway)
        composer.isCovered = false

        await composer.sendAndWait()
        #expect(composer.maySwipeAway)
    }

    @Test func `a picture that couldn't be drawn says so in its place, and is not sent`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(words: "The map stays grey", picture: { nil })
        await composer.making?.value
        #expect(composer.parts.map(\.title) == ["As captured"])
        #expect(composer.parts.map(\.state.isFailed) == [true])

        await composer.sendAndWait()

        #expect(bench.destination.reports.map { $0.parts.map(\.title) } == [[]])
    }

    @Test func `a text with Windows line ends is laid out line by line`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(attached: "line one\r\nline two\r\n")
        await composer.making?.value
        let made = try #require(composer.parts.first?.state.made)

        #expect(await PartText.lines(made) == ["line one", "line two", ""])
    }

    @Test func `a part's text is what the report's own copy holds`() async throws {
        let bench = try Bench()
        defer { bench.end() }
        let composer = try bench.composer(attached: "line one\nline two", collect: { draft in
            var draft = draft
            draft.add("Map", ["smoothing": 4.5, "raw points": true, "tiles": 14, "name": "x"])
            return draft
        })
        await composer.making?.value
        let made = composer.parts.compactMap(\.state.made)
        try #require(made.count == 2)

        #expect(try await PartText.read(made[0]) == "line one\nline two")
        #expect(try await PartText.read(made[0], limit: 8) == "line one")
        #expect(try await PartText.read(made[1]) == "smoothing: 4.5\nraw points: true\ntiles: 14\nname: x")

        // A line of values begins with a name, so in an app that reads right to left it is started from the right.
        let right = try await PartText.read(made[1], isRightToLeft: true).split(separator: "\n")
        #expect(right.first == "\u{200F}\u{2068}smoothing: 4.5\u{2069}" && right.count == 4)

        // A copy that is gone is not a part with nothing in it.
        #expect(await PartText.lines(made[0]) == ["line one", "line two"])
        for part in made {
            try FileManager.default.removeItem(at: part.url)
            #expect(await PartText.lines(part) == nil)
        }
    }
}
