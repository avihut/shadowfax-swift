import Foundation
import Shadowfax

/// Whether the reporter says something is wrong, or says what they think.
package enum ReportKind: String, Sendable {
    case issue, feedback
}

package extension ReportAssembly {
    /// Packs the words and every part that was made into one zip file, in the form of `docs/report-format.md`.
    /// It holds no id of the device or of the person: only the iPhone model and the iOS version are read.
    ///
    /// - Parameter cause: what set the report off, such as `shake`.
    func archive(
        message: String,
        kind: ReportKind? = nil,
        cause: String? = nil,
        date: Date = .now,
    ) async throws -> Report {
        // Which parts go is decided here. A part removed while this runs can make the packing fail.
        let parts = items.compactMap { item in
            item.state.made.map {
                ReportArchive.Part(id: item.id, title: item.title, shownTitle: item.shownTitle, made: $0)
            }
        }
        let words = ReportArchive.Words(message: message, kind: kind, cause: cause, date: date)
        return try await ReportArchive.pack(parts, with: words, in: folder)
    }
}

/// The list of everything, `report.json`. See `docs/report-format.md` before changing a field.
private struct Listing: Encodable {
    let format = 1
    let created: String
    let message: String
    let kind: String?
    let cause: String?
    let system: ListedSystem
    let device: ListedDevice
    let parts: [ListedPart]
}

private struct ListedSystem: Encodable {
    let name: String
    let version: String
}

private struct ListedDevice: Encodable {
    let model: String
}

private struct ListedPart: Encodable {
    let title: String
    let kind: String
    let file: String
    let size: Int
}

/// A part's copy can't be read any more, so the report can't be packed with it. It is named by its title, which the
/// reporter knows, and not by the file the package made for it.
struct PartUnreadable: LocalizedError {
    let title: String

    var errorDescription: String? {
        String(localized: ReportsWords.unreadable(title))
    }
}

enum ReportArchive {
    struct Part: Sendable {
        let id: Int
        let title: String
        /// What the reporter reads, and so what an error calls the part.
        let shownTitle: String
        let made: ReportAssembly.Made
    }

    /// What the report says beside its parts.
    struct Words: Sendable {
        let message: String
        let kind: ReportKind?
        let cause: String?
        let date: Date
    }

    static func json(_ value: some Encodable) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(value)
    }

    // shortcut: the zipping itself is one call of the system's, which can't be stopped. A large one goes on to its
    // end and is then deleted. The real thing writes the zip itself, which can stop at any byte.

    /// Lays the report out as a folder in `directory`, zips it there and removes the folder. Each call has a
    /// folder of its own in `directory`, so that two at once can't touch each other's. Cancelling the task stops
    /// it between one step and the next, and it leaves nothing then.
    @concurrent
    static func pack(_ parts: [Part], with words: Words, in directory: URL) async throws -> Report {
        let manager = FileManager.default
        let stamp = Date.ISO8601FormatStyle(dateSeparator: .omitted, timeSeparator: .omitted)
        let name = "report-" + words.date.formatted(stamp)
        let own = directory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let folder = own.appending(path: name, directoryHint: .isDirectory)
        let zip = own.appending(path: name + ".zip", directoryHint: .notDirectory)
        var isPacked = false
        defer { try? manager.removeItem(at: isPacked ? folder : own) }
        try manager.createDirectory(at: folder.appending(path: "parts"), withIntermediateDirectories: true)

        let entries = try parts.map { part in
            try Task.checkCancellation()
            // The package's own name, never the app's or the reporter's: the title is in the list.
            let ending = part.made.url.pathExtension
            let file = "parts/\(part.id)-\(part.made.kind.rawValue)" + (ending.isEmpty ? "" : ".\(ending)")
            do {
                try manager.copyItem(at: part.made.url, to: folder.appending(path: file))
            } catch {
                // What isn't about this part, such as a full disk, is said in the system's words.
                if manager.isReadableFile(atPath: part.made.url.path(percentEncoded: false)) {
                    throw error
                }
                throw PartUnreadable(title: part.shownTitle)
            }
            return ListedPart(title: part.title, kind: part.made.kind.rawValue, file: file, size: part.made.size)
        }
        let listing = Listing(
            created: words.date.formatted(.iso8601),
            message: words.message,
            kind: words.kind?.rawValue,
            cause: words.cause,
            system: ListedSystem(name: systemName, version: systemVersion),
            device: ListedDevice(model: model),
            parts: entries,
        )
        try json(listing).write(to: folder.appending(path: "report.json"))
        try Data(summary(listing).utf8).write(to: folder.appending(path: "summary.txt"))
        try Task.checkCancellation()
        try compress(folder, to: zip)
        try Task.checkCancellation()
        isPacked = true
        return Report(archive: zip)
    }

    // shortcut: in English, not among the words an app can replace: the developer reads this file, not the app's user.
    /// For a person to read. Its wording is not part of the format.
    private static func summary(_ listing: Listing) -> String {
        var lines = [listing.message.isEmpty ? "No words were written." : listing.message, ""]
        if let kind = listing.kind {
            lines.append("Kind: \(kind)")
        }
        if let cause = listing.cause {
            lines.append("Set off by: \(cause)")
        }
        lines.append("Made: \(listing.created)")
        lines.append("On: \(listing.device.model), \(listing.system.name) \(listing.system.version)")
        lines.append("")
        lines.append(listing.parts.isEmpty ? "No parts." : "Parts:")
        for part in listing.parts {
            let title = part.title.split(whereSeparator: \.isNewline).joined(separator: " ")
            lines.append("- \(title) (\(part.kind), \(part.size) bytes): \(part.file)")
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// The system's own zip of a folder. It streams, so a large file doesn't fill the memory, and it turns to the
    /// 64-bit form past 4 GB. It lends its result for the length of the block, so the file is moved out in there.
    private static func compress(_ folder: URL, to zip: URL) throws {
        var coordinationError: NSError?
        var moved: Result<Void, any Error>?
        NSFileCoordinator().coordinate(
            readingItemAt: folder, options: .forUploading, error: &coordinationError,
        ) { temporary in
            moved = Result { try FileManager.default.moveItem(at: temporary, to: zip) }
        }
        if let coordinationError {
            throw coordinationError
        }
        guard let moved else { throw CocoaError(.fileWriteUnknown) }
        try moved.get()
    }

    static var systemName: String {
        #if os(macOS)
            "macOS"
        #else
            "iOS"
        #endif
    }

    static var systemVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let patch = version.patchVersion == 0 ? "" : ".\(version.patchVersion)"
        return "\(version.majorVersion).\(version.minorVersion)\(patch)"
    }

    // shortcut: the identifier, not the name it is sold under. A table of names would go stale.
    /// The hardware's model, such as `iPhone18,3`: the same for every phone of that model.
    static var model: String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            return simulated
        }
        var system = utsname()
        uname(&system)
        let machine = withUnsafeBytes(of: &system.machine) { String(bytes: $0.prefix { $0 != 0 }, encoding: .utf8) }
        return machine ?? "unknown"
    }
}
