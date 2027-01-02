import Foundation
import Observation
import Shadowfax

/// A picture of the screen, held in memory and asked for its bytes only once there is a report.
typealias Picture = @Sendable () async -> Data?

/// The report being written: what the composer shows and what its controls do. It has no screen in it, so it is
/// tested on macOS.
@MainActor
@Observable
final class Composer {
    enum Phase {
        case writing, sending, sent
        case notSent(any Error)
    }

    var words: String
    private(set) var phase: Phase = .writing
    let assembly: ReportAssembly
    /// Hands the report over. False when the reporter backed out.
    @ObservationIgnored private let deliver: @MainActor (Report) async throws -> Bool
    @ObservationIgnored private(set) var making: Task<Void, Never>?
    @ObservationIgnored private(set) var sending: Task<Void, Never>?

    /// - Parameters:
    ///   - picture: The screen as it was. It is the first part.
    ///   - attached: Text the app's code attached, the part after the picture.
    ///   - collect: Adds the parts of the menu's extensions.
    init(
        words: String = "",
        picture: Picture? = nil,
        attached: String? = nil,
        collect: @MainActor (ReportDraft) -> ReportDraft = { $0 },
        in directory: URL = .temporaryDirectory,
        deliver: @escaping @MainActor (Report) async throws -> Bool,
    ) throws {
        self.words = words
        self.deliver = deliver
        let screen = directory.appending(path: "shadowfax-screen-\(UUID().uuidString).png")
        var draft = ReportDraft()
        if picture != nil {
            draft.add("As captured", screen, shownAs: ReportsWords.asCaptured)
        }
        if let attached, !attached.isEmpty {
            draft.add("Details", attached, shownAs: ReportsWords.details)
        }
        let assembly = try ReportAssembly(collect(draft), in: directory)
        self.assembly = assembly
        // The picture is written here and not before: nothing is on the disk until there is a report.
        making = Task {
            if let picture {
                await Self.write(picture, to: screen)
            }
            await assembly.makeAttached()
            if picture != nil {
                // The report has its own copy.
                try? FileManager.default.removeItem(at: screen)
            }
        }
    }

    // shortcut: the composer has no way to ask for an offered part yet, so one never goes. The task that adds to a
    // report puts the offered parts and their button here.

    /// The parts in the report, or on their way into it. What is only offered and not asked for is not among them.
    var parts: [ReportAssembly.Item] {
        assembly.items.filter { item in
            if case .offered = item.state {
                !item.isOffered
            } else {
                true
            }
        }
    }

    /// A part is still being made, so the report can't be seen whole yet.
    var isMaking: Bool {
        parts.contains { $0.state.made == nil && !$0.state.isFailed }
    }

    /// What goes has all been shown, and there is something of it.
    var canSend: Bool {
        !isMaking && !hasNothing
    }

    /// No words, and no part that is made or may yet be.
    var hasNothing: Bool {
        words.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parts.allSatisfy(\.state.isFailed)
    }

    /// The bytes of what was made.
    var size: Int {
        parts.compactMap(\.state.made?.size).reduce(0, +)
    }

    var isWriting: Bool {
        if case .writing = phase {
            true
        } else {
            false
        }
    }

    /// True while a destination has a sheet of its own up over the composer.
    var isCovered = false

    /// A swipe down closes the composer only where nothing written would be lost, or where another sheet is in the
    /// way of the swipe. Without the second, UIKit holds the composer's sheet modal under that other one, and by its
    /// header such a sheet ignores events outside its bounds. Whether that would keep a tap beside the other sheet from
    /// closing it is not known.
    var maySwipeAway: Bool {
        switch phase {
        case .writing: words.isEmpty
        case .sent: true
        case .sending: isCovered
        case .notSent: false
        }
    }

    /// Takes a part out. Closed while the report is on its way: what is being packed can't change.
    func remove(_ id: ReportAssembly.Item.ID) {
        guard isWriting else { return }
        assembly.remove(id)
    }

    /// Packs what is here now and hands it over. It does nothing while a part is still being made, since every part
    /// is shown before it goes.
    func send() {
        switch phase {
        case .writing, .notSent: break
        case .sending, .sent: return
        }
        guard canSend else { return }
        phase = .sending
        sending = Task {
            do {
                // Packed anew each time, so that what was removed since the last try is not in it.
                let report = try await assembly.archive(message: words, kind: .issue)
                try Task.checkCancellation()
                let went = try await deliver(report)
                guard !Task.isCancelled else { return }
                phase = went ? .sent : .writing
            } catch {
                guard !Task.isCancelled else { return }
                phase = .notSent(error)
            }
        }
    }

    /// Ends a sending that is under way, and goes back to the report.
    func stop() {
        guard case .sending = phase else { return }
        sending?.cancel()
        phase = .writing
    }

    /// From "Not sent" back to the report, which is as it was.
    func back() {
        guard case .notSent = phase else { return }
        phase = .writing
    }

    /// The composer has closed: its work stops and everything made for the report is deleted.
    func close() {
        making?.cancel()
        sending?.cancel()
        assembly.discard()
    }

    /// Off the main actor: encoding a screen's worth of picture takes a while.
    @concurrent
    private nonisolated static func write(_ picture: Picture, to url: URL) async {
        // A failure leaves no file, and the part then says that it couldn't be made.
        try? await picture()?.write(to: url)
    }
}
