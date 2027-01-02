// For the tap tests: rows to scroll the menu from, which count what they ran and what was stopped, and a sheet of
// Trail Log's own to try the same drag on. An app that adds Shadowfax writes none of this.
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

    extension View {
        /// `-TrailLogScrollSheet YES` puts up a sheet of Trail Log's own at launch: a button that counts its presses,
        /// on a page that scrolls. It is the control of `ScrollTaps`.
        func tapsForScrolling() -> some View {
            modifier(TapsScrollSheet())
        }
    }

    private struct TapsScrollSheet: ViewModifier {
        @State private var isUp = false

        func body(content: Content) -> some View {
            content
                .onAppear { isUp = UserDefaults.standard.bool(forKey: "TrailLogScrollSheet") }
                .sheet(isPresented: $isUp) { TapsScrollPage() }
        }
    }

    /// Built as the report's page is: a stack, a scroll view, and a button of no style with text in it.
    private struct TapsScrollPage: View {
        @State private var pressed = 0

        var body: some View {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 16) {
                        Text(verbatim: "Pressed \(pressed)")
                            .accessibilityIdentifier("scrollPage.pressed")
                        ForEach(1 ... 3, id: \.self) { line("Above \($0)") }
                        Button {
                            pressed += 1
                        } label: {
                            line("A card that counts its presses")
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("scrollPage.card")
                        ForEach(1 ... 12, id: \.self) { line("Below \($0)") }
                    }
                    .padding()
                }
                .navigationTitle(Text(verbatim: "Scroll"))
            }
        }

        private func line(_ words: String) -> some View {
            Text(verbatim: words)
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(.quaternary, in: .rect(cornerRadius: 12))
        }
    }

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
