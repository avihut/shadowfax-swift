import Foundation
import ImageIO
import Observation
import Shadowfax
import UniformTypeIdentifiers

// shortcut: a folder left by an app that was ended in the middle of a report stays until iOS empties the temporary
// directory. The outbox's task can sweep it.
/// A report being put together. It has a folder of its own in the temporary directory, with a copy of every part
/// that was made. ``discard()`` removes the folder, and so does letting go of the assembly: the archive goes too.
@MainActor
@Observable
package final class ReportAssembly {
    package enum Kind: String, Sendable {
        case picture, text, file, recording, values
    }

    /// A part that was made: what it is, where the report's copy of it is, and how large.
    package struct Made: Equatable, Sendable {
        package let kind: Kind
        package let url: URL
        package let size: Int
        /// A picture that is one still image the phone can draw: the composer shows it as a picture. Any other, such
        /// as an SVG, an animated GIF or a damaged file, is a card that the system's preview opens.
        package let isStill: Bool
    }

    package enum State {
        /// Offered, and not asked for.
        case offered
        case making
        case made(Made)
        /// It could not be made. ``make(_:)`` tries again.
        case failed(any Error)

        package var isFailed: Bool {
            if case .failed = self {
                true
            } else {
                false
            }
        }

        package var made: Made? {
            if case let .made(made) = self {
                made
            } else {
                nil
            }
        }
    }

    package struct Item: Identifiable {
        /// The part's place in the draft, counted from 1. It names the part's file in the archive.
        package let id: Int
        /// The part's name in the report's files.
        package let title: String
        /// What the reporter reads: the title, unless the part is shown under another.
        package let shownTitle: String
        package let isOffered: Bool
        package fileprivate(set) var state: State = .offered
        /// Counts the times it was asked for, so that only the latest making decides how it ends.
        fileprivate var run = 0
        /// The last making of the part: its task, and the end of the wait for it.
        fileprivate var work: (task: Task<Void, Never>, end: AsyncThrowingStream<Never, any Error>.Continuation)?
        fileprivate let content: @MainActor @Sendable () async throws -> ReportContent
    }

    package private(set) var items: [Item]
    let folder: URL

    package convenience init(_ draft: ReportDraft, in directory: URL = .temporaryDirectory) throws {
        try self.init(parts: draft.parts, in: directory)
    }

    /// For the tests, which can make a part that takes its time: a draft attaches only what is ready.
    init(parts: [ReportPart], in directory: URL) throws {
        items = parts.enumerated().map {
            Item(
                id: $0.offset + 1,
                title: $0.element.title,
                shownTitle: $0.element.shownAs.map { String(localized: $0) } ?? $0.element.title,
                isOffered: $0.element.isOffered,
                content: $0.element.content,
            )
        }
        folder = directory.appending(path: "shadowfax-report-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder.appending(path: "made"), withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }

    /// Makes every part that is in the report from the start. One that fails says so in its state.
    /// Once its task is cancelled it starts no further part.
    package func makeAttached() async {
        for item in items where !item.isOffered {
            if Task.isCancelled {
                return
            }
            try? await make(item.id)
        }
    }

    /// Makes one part: what an offered one does when the reporter asks for it. It returns once the part is made, and at
    /// once when the part is taken out: the making is then cancelled, and what it still hands back is thrown away.
    package func make(_ id: Item.ID) async throws {
        guard let index = items.firstIndex(where: { $0.id == id }), items[index].state.made == nil,
              !isMaking(id)
        else { return }
        items[index].run += 1
        items[index].state = .making
        let (run, content) = (items[index].run, items[index].content)
        // In a task of its own, waited for through a stream that a removal can end: content that doesn't heed a cancel,
        // and a copy, which can't be stopped, are left behind.
        let (ended, end) = AsyncThrowingStream.makeStream(of: Never.self)
        let task = Task {
            do {
                let made = try await Self.write(content(), into: folder.appending(path: "made"))
                // The reporter may have removed the part, or dropped the report, while it was being made.
                if isMaking(id, run: run) {
                    set(id, .made(made))
                } else {
                    try? FileManager.default.removeItem(at: made.url)
                }
                end.finish()
            } catch {
                if isMaking(id, run: run) {
                    set(id, .failed(error))
                }
                end.finish(throwing: error)
            }
        }
        // Whatever ends the wait, a removal or the caller's own cancel too, cancels the making.
        end.onTermination = { _ in task.cancel() }
        items[index].work = (task, end)
        for try await _ in ended {}
    }

    /// Takes a part out of the report. An offered one can be asked for again.
    ///
    /// - Returns: The part's last making, which is cancelled and may still be ending. Nil where it was never asked for.
    @discardableResult
    package func remove(_ id: Item.ID) -> Task<Void, Never>? {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return nil }
        let work = items[index].work
        work?.end.finish()
        if let made = items[index].state.made {
            try? FileManager.default.removeItem(at: made.url)
            try? FileManager.default.removeItem(at: shown(id))
        }
        if items[index].isOffered {
            items[index].state = .offered
        } else {
            items.remove(at: index)
        }
        return work?.task
    }

    /// A copy of a made part under its title, for the system's preview, which names what it shows by the file's name.
    /// It goes when the part is removed, and with the report. Nil for a part that isn't made.
    package func titled(_ id: Item.ID) throws -> URL? {
        guard let item = items.first(where: { $0.id == id }), let made = item.state.made else { return nil }
        let directory = shown(id)
        let name = Self.fileName(item.shownTitle, ending: made.url.pathExtension)
        let copy = directory.appending(path: name, directoryHint: .notDirectory)
        if !FileManager.default.fileExists(atPath: copy.path(percentEncoded: false)) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: made.url, to: copy)
        }
        return copy
    }

    /// Ends the report: everything that was made for it is deleted.
    package func discard() {
        for item in items {
            item.work?.end.finish()
        }
        items = []
        try? FileManager.default.removeItem(at: folder)
    }

    private func shown(_ id: Item.ID) -> URL {
        folder.appending(path: "shown/\(id)", directoryHint: .isDirectory)
    }

    /// A title as the name of a file: nothing that parts folders, not hidden, and short enough for the disk.
    private static func fileName(_ title: String, ending: String) -> String {
        let plain = String(title.map { $0 == "/" || $0 == ":" || $0.isNewline ? "-" : $0 })
        var name = String(plain.trimmingCharacters(in: .whitespaces).drop { $0 == "." })
        while name.utf8.count > 200 {
            name.removeLast()
        }
        if name.isEmpty {
            name = "part"
        }
        return ending.isEmpty || name.lowercased().hasSuffix(".\(ending)") ? name : "\(name).\(ending)"
    }

    /// Whether the part is being made, and, with a run given, by that run.
    private func isMaking(_ id: Item.ID, run: Int? = nil) -> Bool {
        guard let item = items.first(where: { $0.id == id }), case .making = item.state else { return false }
        return run == nil || item.run == run
    }

    private func set(_ id: Item.ID, _ state: State) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].state = state
    }

    /// Writes one part's content to a new file. Off the main actor: a video is large.
    @concurrent
    private nonisolated static func write(_ content: ReportContent, into directory: URL) async throws -> Made {
        let kind: Kind
        let suffix: String
        let source: URL?
        let data: Data?
        switch content {
        case let .values(values):
            (kind, suffix, source, data) = try (.values, ".json", nil, ReportArchive.json(values.entries))
        case let .text(text):
            (kind, suffix, source, data) = (.text, ".txt", nil, Data(text.utf8))
        case let .file(file):
            // A copy of a link would be a link: the file it points to is what goes.
            let file = file.resolvingSymlinksInPath()
            guard try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
                throw CocoaError(.fileReadUnknown, userInfo: [NSURLErrorKey: file])
            }
            // The only piece of the file's name that reaches the archive, so it is held to a few plain characters.
            let ending = file.pathExtension.lowercased()
            let isPlain = ending.count <= 10 && !ending.isEmpty
                && ending.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
            (kind, suffix, source, data) = (Self.kind(ofExtension: ending), isPlain ? ".\(ending)" : "", file, nil)
        }

        let destination = directory.appending(path: UUID().uuidString + suffix)
        do {
            if let source {
                // Copies without reading the file into memory, and on the same volume without copying its bytes.
                try FileManager.default.copyItem(at: source, to: destination)
            } else {
                try data?.write(to: destination)
            }
            let size = try destination.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            let isStill = kind == .picture && Self.isStill(destination)
            return Made(kind: kind, url: destination, size: size, isStill: isStill)
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
    }

    private nonisolated static func isStill(_ url: URL) -> Bool {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), CGImageSourceGetCount(source) == 1,
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete
        else { return false }
        // Decoded, small, and not only named: a damaged file can name itself a picture.
        let small: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 64,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, small as CFDictionary) != nil
    }

    private nonisolated static func kind(ofExtension ending: String) -> Kind {
        guard let type = UTType(filenameExtension: ending) else { return .file }
        if type.conforms(to: .image) {
            return .picture
        }
        return type.conforms(to: .audiovisualContent) ? .recording : .file
    }
}
