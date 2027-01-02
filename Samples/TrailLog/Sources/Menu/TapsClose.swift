// For the tap tests: a close with steps to run after it, asked for while something of a row's is still on its way
// out. An app that adds Shadowfax writes none of this.
#if TRAIL_LOG_MENU
    import Shadowfax
    import SwiftUI

    /// How often the steps that were handed to `close` have run, and whether the menu waited before the last run.
    @MainActor
    @Observable
    private final class TapsSteps {
        static let shared = TapsSteps()
        var ran = 0
        var waited: Duration?
    }

    /// `-TrailLogCloseSteps YES` puts into the menu a row with a question, whose action closes the menu at once and
    /// goes on only when its steps have run, and a button whose sheet closes the menu a moment after its own button.
    struct TapsCloseRows: View {
        let host: @MainActor () -> Shadowfax?
        @State private var isSheet = false

        var body: some View {
            ActionRow(
                "Close, then the steps", id: "menu.closeSteps",
                ask: { .init("Close and run the steps?", confirm: "Run") },
                action: {
                    await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
                        host()?.close {
                            TapsSteps.shared.ran += 1
                            done.resume()
                        }
                    }
                },
            )
            Text(verbatim: "Steps ran \(TapsSteps.shared.ran) times")
                .accessibilityIdentifier("menu.closeSteps.count")
            // A menu that waited for the sheet to go takes over half a second, and one that didn't takes next to none.
            if let waited = TapsSteps.shared.waited {
                Text(verbatim: waited > .milliseconds(300) ? "The menu waited" : "The menu did not wait")
                    .accessibilityIdentifier("menu.closeSteps.waited")
            }
            Button("Close from a sheet, a moment later") { isSheet = true }
                .accessibilityIdentifier("menu.closeLater")
                .sheet(isPresented: $isSheet) { TapsCloseSheet(host: host) }
        }
    }

    /// Its button closes the sheet, and the menu a tenth of a second later, while the sheet is still on its way out.
    private struct TapsCloseSheet: View {
        let host: @MainActor () -> Shadowfax?
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            Button("Close and run the steps") {
                dismiss()
                Task {
                    try? await Task.sleep(for: .milliseconds(100))
                    let asked = ContinuousClock.now
                    host()?.close {
                        TapsSteps.shared.ran += 1
                        TapsSteps.shared.waited = ContinuousClock.now - asked
                    }
                }
            }
            .accessibilityIdentifier("closeLater.go")
        }
    }
#endif
