import Foundation
import Shadowfax

/// What a part holds, as text to read. It is read from the report's own copy, so it is what goes.
enum PartText {
    /// The lines of a part's own page, or nil where its copy can't be read: no lines would look like an empty part.
    @concurrent
    static func lines(_ made: ReportAssembly.Made) async -> [Substring]? {
        // Any line end: a log with Windows ones would be one line, and laid out whole.
        await (try? read(made))?.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    }

    /// Empty for a part that isn't text or values.
    ///
    /// - Parameters:
    ///   - limit: The most bytes read of a text part, for a card that shows its first lines.
    ///   - isRightToLeft: Whether a line of values, which begins with a name, is to start from the right.
    @concurrent
    static func read(
        _ made: ReportAssembly.Made, limit: Int? = nil, isRightToLeft: Bool = Language.appReadsRightToLeft,
    ) async throws -> String {
        switch made.kind {
        case .values:
            let values = try JSONDecoder().decode([Value].self, from: Data(contentsOf: made.url))
            let lines = values.map { "\($0.name): \($0.value.description)" }
            return lines.map { Ending.line([$0], isRightToLeft: isRightToLeft) }.joined(separator: "\n")
        case .text:
            let file = try FileHandle(forReadingFrom: made.url)
            defer { try? file.close() }
            let data = if let limit {
                try file.read(upToCount: limit)
            } else {
                try file.readToEnd()
            }
            // A limit can cut a letter in two, which this shows as one odd mark. `String(bytes:)` would give nothing.
            // swiftlint:disable:next optional_data_string_conversion
            return String(decoding: data ?? Data(), as: UTF8.self)
        case .picture, .file, .recording:
            return ""
        }
    }

    /// One entry of a values file, as `docs/report-format.md` has it.
    private struct Value: Decodable {
        let name: String
        let value: Said
    }

    private struct Said: Decodable, CustomStringConvertible {
        let description: String

        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let flag = try? container.decode(Bool.self) {
                description = "\(flag)"
            } else if let whole = try? container.decode(Int.self) {
                description = "\(whole)"
            } else if let number = try? container.decode(Double.self) {
                description = "\(number)"
            } else {
                description = try container.decode(String.self)
            }
        }
    }
}
