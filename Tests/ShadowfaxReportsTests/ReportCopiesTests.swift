import Foundation
@testable import Shadowfax
@testable import ShadowfaxReports
import Testing

/// What the report's own copies are called where the reporter can see a name.
@MainActor
struct ReportCopiesTests {
    @Test func `a part whose copy is gone is named by its title, not by the package's file`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        var draft = ReportDraft()
        draft.add("As captured", "some words")
        let assembly = try ReportAssembly(draft, in: scratch)
        await assembly.makeAttached()
        let lost = try #require(assembly.items[0].state.made).url
        try FileManager.default.removeItem(at: lost)

        let error = await #expect(throws: PartUnreadable.self) { try await assembly.archive(message: "m") }

        #expect(error?.localizedDescription == "“As captured” couldn’t be read.")
    }

    @Test func `a part shown under another name is read under it, and written under its title`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        var draft = ReportDraft()
        draft.add("Log", "a line", shownAs: "Journal")
        draft.add("Map", "tiles")
        draft.offer("Traffic", shownAs: "Requests") { "62 requests" }
        let assembly = try ReportAssembly(draft, in: scratch.appending(path: "reports"))
        await assembly.makeAttached()
        try await assembly.make(3)

        #expect(assembly.items.map(\.title) == ["Log", "Map", "Traffic"])
        #expect(assembly.items.map(\.shownTitle) == ["Journal", "Map", "Requests"])
        // The system's preview names what it shows by the file's name, which the reporter reads.
        #expect(try assembly.titled(1)?.lastPathComponent == "Journal.txt")
        let opened = try await Opened(assembly.archive(message: "m"), into: scratch)
        #expect(opened.listing.parts.map(\.title) == ["Log", "Map", "Traffic"])

        try FileManager.default.removeItem(at: #require(assembly.items[0].state.made).url)
        let error = await #expect(throws: PartUnreadable.self) { try await assembly.archive(message: "m") }
        #expect(error?.localizedDescription == "“Journal” couldn’t be read.")
    }

    @Test func `the preview is handed a copy under the part's title, which goes with the part`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let source = scratch.appending(path: "store.sqlite")
        try Data("412 trips".utf8).write(to: source)
        var draft = ReportDraft()
        draft.add(".Trips: 3/4", source)
        draft.add("Notes.sqlite", source)
        draft.add(String(repeating: "👨‍👩‍👧‍👦", count: 40), source)
        let assembly = try ReportAssembly(draft, in: scratch.appending(path: "reports"))
        #expect(try assembly.titled(1) == nil) // not made yet
        await assembly.makeAttached()

        let copy = try #require(try assembly.titled(1))

        #expect(copy.lastPathComponent == "Trips- 3-4.sqlite")
        #expect(try Data(contentsOf: copy) == Data("412 trips".utf8))
        #expect(try assembly.titled(1) == copy)
        #expect(try assembly.titled(2)?.lastPathComponent == "Notes.sqlite")
        let long = try #require(try assembly.titled(3)).lastPathComponent
        #expect(long.utf8.count <= 255 && long.hasSuffix(".sqlite"))
        assembly.remove(1)
        #expect(!FileManager.default.fileExists(atPath: copy.path))
        assembly.discard()
        #expect(!FileManager.default.fileExists(atPath: assembly.folder.path))
    }
}

/// Taking a part out while it is being made: the report doesn't wait for it.
@MainActor
struct ReportRemovalTests {
    @Test func `a part removed while it is made is cancelled, and those behind it are made at once`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        var started: [String] = []
        var isCancelled = false
        var deaf: CheckedContinuation<Void, Never>?
        let assembly = try ReportAssembly(parts: [
            // Ends by a cancel, or after a minute, which fails the test.
            ReportPart(title: "Endless", isOffered: false) {
                started.append("Endless")
                do {
                    try await Task.sleep(for: .seconds(60))
                } catch {
                    isCancelled = true
                    throw error
                }
                return .text("never")
            },
            // Doesn't heed a cancel, as a copy can't.
            ReportPart(title: "Deaf", isOffered: false) {
                started.append("Deaf")
                await withCheckedContinuation { deaf = $0 }
                return .text("too late")
            },
            ReportPart(title: "Next", isOffered: false) { .text("next") },
        ], in: scratch)
        let making = Task { await assembly.makeAttached() }
        while started.isEmpty {
            await Task.yield()
        }

        let endless = assembly.remove(1)
        while deaf == nil {
            await Task.yield()
        }
        await endless?.value
        #expect(isCancelled)

        let late = assembly.remove(2)
        // With "Deaf" still at it. A wait with an end, so that a report that waits for it fails and doesn't hang.
        for _ in 1 ... 1000 where assembly.items.last?.state.made == nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(assembly.items.map(\.title) == ["Next"])
        #expect(assembly.items[0].state.made?.size == 4)

        deaf?.resume()
        await late?.value
        await making.value
        #expect(files(under: assembly.folder).count == 1)
    }

    @Test func `cancelling the making of a report cancels the part that is being made`() async throws {
        let scratch = try scratchFolder()
        defer { try? FileManager.default.removeItem(at: scratch) }
        var hasStarted = false
        var isCancelled = false
        let assembly = try ReportAssembly(parts: [
            ReportPart(title: "Endless", isOffered: false) {
                hasStarted = true
                do {
                    try await Task.sleep(for: .seconds(60))
                } catch {
                    isCancelled = true
                    throw error
                }
                return .text("never")
            },
        ], in: scratch)
        let making = Task { await assembly.makeAttached() }
        while !hasStarted {
            await Task.yield()
        }

        making.cancel()
        await making.value
        await assembly.remove(1)?.value

        #expect(isCancelled)
    }
}
