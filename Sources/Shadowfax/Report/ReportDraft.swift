import Foundation

/// The report being collected: what an extension puts into it.
///
/// Each part is either in the report from the start (`add`), or only offered (`offer`), and then it is made when
/// the reporter asks for it and not before.
/// The title is the part's name in the report's files, and what the reporter reads beside the part, so write it for
/// them. An app in more than one language gives `shownAs:` as well: the reporter reads that, and the files keep the
/// title, so that the part has one name in every report. The reporter then never sees the title, and it goes with
/// the report all the same: put nothing of a person's in it.
public struct ReportDraft: Sendable {
    package private(set) var parts: [ReportPart] = []

    package init() {}

    /// Puts named values in the report. They keep the order you write them in.
    public mutating func add(
        _ title: String, _ values: ReportValues, shownAs: LocalizedStringResource? = nil,
    ) {
        attach(title, shownAs, .values(values))
    }

    /// Puts text in the report.
    public mutating func add(
        _ title: String, _ text: String, shownAs: LocalizedStringResource? = nil,
    ) {
        attach(title, shownAs, .text(text))
    }

    /// Puts a file in the report: a picture, a recording or any other, told apart by the file name's extension.
    ///
    /// The package copies the file right after the report is collected, and sends the copy, so leave the file in
    /// place until then. It stays yours: the package never changes or deletes it.
    public mutating func add(_ title: String, _ file: URL, shownAs: LocalizedStringResource? = nil) {
        attach(title, shownAs, .file(file))
    }

    /// Offers named values. `make` runs when the reporter asks for them, and may throw.
    /// The composer neither shows nor sends an offered part yet.
    ///
    /// `make` runs on the main actor. Slow work belongs in an `async` function that runs off it, such as a
    /// `@concurrent` one, which `make` awaits.
    public mutating func offer(
        _ title: String, shownAs: LocalizedStringResource? = nil,
        _ make: @escaping @MainActor () async throws -> ReportValues,
    ) {
        parts.append(ReportPart(title: title, shownAs: shownAs, isOffered: true) { try await .values(make()) })
    }

    /// Offers text. `make` runs when the reporter asks for it, and may throw.
    /// The composer neither shows nor sends an offered part yet.
    ///
    /// `make` runs on the main actor. Slow work belongs in an `async` function that runs off it, such as a
    /// `@concurrent` one, which `make` awaits.
    public mutating func offer(
        _ title: String, shownAs: LocalizedStringResource? = nil,
        _ make: @escaping @MainActor () async throws -> String,
    ) {
        parts.append(ReportPart(title: title, shownAs: shownAs, isOffered: true) { try await .text(make()) })
    }

    /// Offers a file. `make` runs when the reporter asks for it, and may throw.
    /// The composer neither shows nor sends an offered part yet.
    ///
    /// The package sends a copy of the file that `make` returns, and deletes only its own copy. A file that `make`
    /// writes for this is yours to delete.
    ///
    /// `make` runs on the main actor. Slow work belongs in an `async` function that runs off it, such as a
    /// `@concurrent` one, which `make` awaits.
    public mutating func offer(
        _ title: String, shownAs: LocalizedStringResource? = nil,
        _ make: @escaping @MainActor () async throws -> URL,
    ) {
        parts.append(ReportPart(title: title, shownAs: shownAs, isOffered: true) { try await .file(make()) })
    }

    private mutating func attach(_ title: String, _ shownAs: LocalizedStringResource?, _ content: ReportContent) {
        parts.append(ReportPart(title: title, shownAs: shownAs, isOffered: false) { content })
    }
}

/// One part of a draft, and how to get what is in it.
package struct ReportPart: Sendable {
    package let title: String
    /// What the reporter reads in the title's place. Nil shows the title.
    package var shownAs: LocalizedStringResource?
    /// Whether it waits for the reporter to ask for it.
    package let isOffered: Bool
    package let content: @MainActor @Sendable () async throws -> ReportContent
}

/// What is in a part.
package enum ReportContent: Sendable {
    case values(ReportValues)
    case text(String)
    case file(URL)
}
