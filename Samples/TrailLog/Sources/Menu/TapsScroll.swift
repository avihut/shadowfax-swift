// For the tap tests: rows to scroll the menu from, which count what they ran and what was stopped. An app that adds
// Shadowfax writes none of this.
#if TRAIL_LOG_MENU
    import Shadowfax
    import SwiftUI

    /// `-TrailLogScroll YES` puts into the menu a row of each kind that holds a button, among enough lines to scroll.
    @MainActor
    enum TapsScroll {
        static var isAsked: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogScroll")
        }
    }

    @MainActor
    @Observable
    private final class TapsTally {
        static let shared = TapsTally()
        var ran = 0
        var stopped = 0
    }

    private struct TapsRefused: Error {}

    struct TapsScrollRows: View {
        var body: some View {
            // Above, so that a row is still clear of the bar once the list has come up under the finger.
            ForEach(1 ... 4, id: \.self) { Text(verbatim: "Above \($0)") }
            Text(verbatim: "Ran \(TapsTally.shared.ran), stopped \(TapsTally.shared.stopped)")
                .accessibilityIdentifier("menu.tally")
            ActionRow("Count a run", id: "menu.counted") {
                TapsTally.shared.ran += 1
            }
            ActionRow("Count and fail", id: "menu.refused") {
                TapsTally.shared.ran += 1
                throw TapsRefused()
            }
            ActionRow("Count and wait", id: "menu.waiting", running: "Waiting") { progress in
                TapsTally.shared.ran += 1
                progress.update(1, of: 2) // a bar that stands still: a spinner keeps the app from ever being idle
                do {
                    try await Task.sleep(for: .seconds(600))
                } catch {
                    TapsTally.shared.stopped += 1
                    throw error
                }
                return .done
            }
            ActionRow("Count and write a file", id: "menu.written", running: "Writing") { _ in
                TapsTally.shared.ran += 1
                let file = FileManager.default.temporaryDirectory.appending(path: "trail-log-scroll.csv")
                try Data("a line of the trail log\n".utf8).write(to: file)
                return .done(file: file)
            }
            ForEach(1 ... 20, id: \.self) { Text(verbatim: "Below \($0)") }
        }
    }
#endif
