import Foundation
import Shadowfax
import Testing

private struct Track: CustomStringConvertible {
    var description: String {
        "a track"
    }
}

@MainActor
struct ReportDraftTests {
    @Test func `the app's values keep their order and what they are`() {
        let smoothing = 4.5
        let rawPoints = true
        let values: ReportValues = [
            "smoothing": smoothing,
            "raw points": rawPoints,
            "zoom": 14,
            "float": Float(0.1),
            "not a number": Double.nan,
            "too large": UInt64.max,
            "since": Date(timeIntervalSince1970: 0),
            "track": Track(),
            "zoom": "written twice", // swiftlint:disable:this duplicated_key_in_dictionary_literal
        ]

        #expect(values.entries.map(\.name) == [
            "smoothing", "raw points", "zoom", "float", "not a number", "too large", "since", "track", "zoom",
        ])
        #expect(values.entries.map(\.value) == [
            .number(4.5), .flag(true), .whole(14), .number(0.1), .text("nan"), .text("18446744073709551615"),
            .text("1970-01-01T00:00:00Z"), .text("a track"), .text("written twice"),
        ])
    }

    @Test func `values known only at run time keep their order, and a name that comes twice`() {
        // A stored array of one type of value, which is what an app that counts things has.
        let counts: [(String, Int)] = [("walks", 3), ("rides", 0), ("walks", 5)]

        let values = ReportValues(counts)

        #expect(values.entries.map(\.name) == ["walks", "rides", "walks"])
        #expect(values.entries.map(\.value) == [.whole(3), .whole(0), .whole(5)])
        #expect(ReportValues([(String, Int)]()).entries.isEmpty)
    }

    @Test func `an NSNumber stays the number or the Boolean it is`() {
        // What saved settings give back.
        let saved: [(String, NSNumber)] = [
            ("one", 1), ("zero", 0), ("fourteen", 14), ("yes", true), ("no", false), ("half", 0.5),
            ("float", NSNumber(value: Float(0.1))), ("huge", 1e300), ("too large", NSNumber(value: UInt64.max)),
            ("not a number", NSNumber(value: Double.nan)), ("endless", NSNumber(value: Double.infinity)),
        ]
        let swift: ReportValues = ["one": 1, "yes": true]

        #expect(ReportValues(saved).entries.map(\.value) == [
            .whole(1), .whole(0), .whole(14), .flag(true), .flag(false), .number(0.5),
            .number(0.1), .number(1e300), .text("18446744073709551615"), .text("nan"), .text("inf"),
        ])
        #expect(swift.entries.map(\.value) == [.whole(1), .flag(true)])
    }

    @Test func `a part keeps its title, and the name it is shown under only if it was given one`() {
        var draft = ReportDraft()
        let file = URL(filePath: "/nowhere/log.txt")
        draft.add("A", ["smoothing": 4.5])
        draft.add("B", "text")
        draft.add("C", file)
        draft.offer("D") { ["trips": 412] }
        draft.offer("E") { "62 requests" }
        draft.offer("F") { file }
        draft.add("G", ["smoothing": 4.5], shownAs: "g")
        draft.add("H", "text", shownAs: "h")
        draft.add("I", file, shownAs: "i")
        draft.offer("J", shownAs: "j") { ["trips": 412] }
        draft.offer("K", shownAs: "k") { "62 requests" }
        draft.offer("L", shownAs: "l") { file }

        #expect(draft.parts.map(\.title) == ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L"])
        let shown = draft.parts.map { part in part.shownAs.map { String(localized: $0) } }
        #expect(shown == [nil, nil, nil, nil, nil, nil, "g", "h", "i", "j", "k", "l"])
    }

    @Test func `what is offered is not made until it is asked for`() async throws {
        var made = 0
        var draft = ReportDraft()
        draft.add("Map", ["smoothing": 4.5])
        draft.add("Note", "all fine")
        draft.add("Log", URL(filePath: "/nowhere/log.txt"))
        draft.offer("Traffic") {
            made += 1
            return "62 requests"
        }
        draft.offer("Store") { URL(filePath: "/nowhere/store.db") }
        draft.offer("Counts") { ["trips": 412] }

        #expect(draft.parts.map(\.title) == ["Map", "Note", "Log", "Traffic", "Store", "Counts"])
        #expect(draft.parts.map(\.isOffered) == [false, false, false, true, true, true])
        #expect(made == 0)

        guard case .text("62 requests") = try await draft.parts[3].content() else {
            Issue.record("the offered text didn't come")
            return
        }
        #expect(made == 1)
    }
}
