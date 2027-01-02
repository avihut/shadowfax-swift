// Rows that only the tap tests ask for, by a launch argument, to try what Trail Log itself has no use for. An
// app that adds Shadowfax writes none of this.
#if TRAIL_LOG_MENU
    import notify
    import Shadowfax
    import SwiftData
    import SwiftUI

    /// An extension of the app's own. Without one of its launch arguments it shows nothing.
    struct TapsRows: DebugExtension {
        /// The menu these rows are in, for the row that closes it. Two menus list them, and each has its own.
        private final class Host {
            weak var menu: Shadowfax?
        }

        private let host = Host()

        func attach(to menu: Shadowfax) {
            host.menu = menu
        }

        /// A file too large to pack at once, which takes no room on the disk, and one that carries a note the
        /// system keeps beside a file, which must not travel with it.
        func collect(into report: inout ReportDraft) {
            if TapsSetup.hasLargePart {
                report.add("Large file", TapsFiles.sparse(gigabytes: 3))
            }
            if TapsSetup.hasMarkedFile {
                report.add("Marked file", TapsFiles.marked())
            }
        }

        var rows: some View {
            if TapsHearing.asked != nil {
                Button("Take the focus") { TapsEar.current?.becomeFirstResponder() }
                    .accessibilityIdentifier("menu.takeFocus")
                Button("Close, then take the focus") {
                    host.menu?.close { TapsEar.current?.becomeFirstResponder() }
                }
                .accessibilityIdentifier("menu.closeAndTakeFocus")
                Button("Put up a sheet in the app") { TapsAppSheet.shared.isUp = true }
                    .accessibilityIdentifier("menu.putUpSheet")
            }
            if TapsScroll.isAsked {
                TapsScrollRows()
            }
            if TapsShare.isAsked {
                TapsShareRow(menu: host.menu)
            }
            if TapsSetup.hasData {
                TapsDataRow()
            }
            if TapsSetup.countsLeftovers {
                TapsHeldRow()
            }
            if TapsSetup.hasFlatSlider {
                // A range of no length, which an app's values can come to by themselves.
                SliderRow("Flat", value: .constant(5), in: 5 ... 5, step: 1, id: "menu.flat") { "\($0)" }
            }
            if TapsSetup.showsSpeeds {
                TapsSpeedsRow()
            }
            if TapsSetup.hasSlowAction {
                TapsSlowRows()
            }
            if TapsSetup.isDisabled {
                TapsRedactionRow()
            }
            if TapsSetup.readsPasteboard {
                TapsPasteRow()
            }
            if TapsSetup.canPaint {
                Button("Paint the app") { TapsPaint.shared.isOn = true }
                    .accessibilityIdentifier("menu.paint")
            }
            if TapsSetup.timesOpening {
                LabeledContent("Reports at the opening", value: TapsStopwatch.said)
                    .accessibilityIdentifier("menu.stopwatch")
            }
            if UserDefaults.standard.bool(forKey: "TrailLogCloseSteps") {
                TapsCloseRows(host: { host.menu })
            }
            if TapsSetup.canTurnDark {
                Button("Turn dark") { TapsScheme.shared.isDark = true }
                    .accessibilityIdentifier("menu.turnDark")
            }
            if TapsSetup.hasMends {
                TapsMendRows()
            }
            if UserDefaults.standard.bool(forKey: "TrailLogHebrew") {
                TapsHebrewRows()
            }
        }
    }

    private struct Refused: LocalizedError {
        var errorDescription: String? {
            String(localized: "The server said no.")
        }
    }

    // shortcut: only what these pictures show has Hebrew of Trail Log's own, with the Tools menu's rows. Much of
    // the rest of the sample reads in English when it runs in Hebrew.

    /// For the Hebrew pictures, with `-TrailLogHebrew YES -TrailLogNoRows YES`: a value below zero, a row that
    /// fails the first time, and an export that leaves one trip out.
    private struct TapsHebrewRows: View {
        @Environment(TripStore.self) private var store
        @State private var correction = -12.0
        @State private var isRefused = false

        var body: some View {
            SliderRow("Height correction", value: $correction, in: -50 ... 50, step: 1, id: "menu.offset") {
                "\(Int($0)) m"
            }
            ActionRow("Send the trips", id: "menu.send", failed: "Couldn’t send") {
                if !isRefused {
                    isRefused = true
                    throw Refused()
                }
            }
            ActionRow(
                "Export trips", id: "menu.export",
                running: "Exporting trips", done: "Export ready", failed: "Couldn’t export",
            ) { progress in
                try await TripExport.write(store.trips, to: "trail-log-trips.csv", leftOut: [3], progress: progress)
            }
        }
    }

    /// Actions that take a while, to be closed on and stopped, and a question with a message.
    private struct TapsSlowRows: View {
        @State private var awake = "not read"

        var body: some View {
            ActionRow("Count to sixty", id: "menu.count", running: "Counting", done: "Counted") { progress in
                for second in 1 ... 60 {
                    try await Task.sleep(for: .seconds(1))
                    progress.update(second, of: 60, "\(second) of 60")
                }
                return .done
            }
            // Whether the screen is being held on, as the system has it.
            Button("Screen held on: \(awake)") {
                awake = UIApplication.shared.isIdleTimerDisabled ? "yes" : "no"
            }
            .accessibilityIdentifier("menu.awake")
            ActionRow("Fail in a while", id: "menu.failLater", running: "Waiting to fail", failed: "Couldn’t send") {
                try await Self.untilItFails()
                throw Refused()
            }
            ActionRow("Finish in a while", id: "menu.doneLater", done: "Finished") {
                try await Task.sleep(for: .seconds(8))
            }
            ActionRow(
                "Ask first", id: "menu.ask", done: "Went on",
                ask: { .init("Go on?", message: "This can’t be undone.", confirm: "Go on") },
                action: {},
            )
            if UserDefaults.standard.bool(forKey: "TrailLogFailWhenTold") {
                NavigationLink("More actions") { TapsMoreActions() }
                    .accessibilityIdentifier("menu.moreActions")
            }
        }

        /// Eight seconds, as a person who presses the row waits. With `-TrailLogFailWhenTold YES` it is until the
        /// tap test says so, so that no clock decides what comes first, and the test is told just before it fails.
        fileprivate static func untilItFails() async throws {
            guard UserDefaults.standard.bool(forKey: "TrailLogFailWhenTold") else {
                return try await Task.sleep(for: .seconds(8))
            }
            for await _ in TapsWakes.asked("TrailLog.fail") {
                break
            }
            notify_post("TrailLog.failed")
        }
    }

    /// A screen of its own with a list of its own, for a row that lies under a pushed screen's title bar.
    private struct TapsMoreActions: View {
        var body: some View {
            List {
                ActionRow(
                    "Fail on this screen", id: "screen.failLater",
                    running: "Waiting to fail", failed: "Couldn’t send",
                ) {
                    try await TapsSlowRows.untilItFails()
                    throw Refused()
                }
                ForEach(1 ... 30, id: \.self) { Text("Line \($0)") }
            }
            .navigationTitle("More actions")
        }
    }

    /// Says whether what the app redacts reaches the menu's rows.
    private struct TapsRedactionRow: View {
        @Environment(\.redactionReasons) private var reasons

        var body: some View {
            Text("Redacted: \(reasons.isEmpty ? "no" : "yes")")
                .accessibilityIdentifier("menu.redaction")
        }
    }

    /// Says each window's speed, when it is pressed: 1 as the system has it, 0.2 slowed.
    private struct TapsSpeedsRow: View {
        @State private var speeds = "not read"

        var body: some View {
            Button("Speeds: \(speeds)") {
                speeds = UIApplication.shared.connectedScenes
                    .flatMap { ($0 as? UIWindowScene)?.windows ?? [] }
                    .map { $0.layer.speed.formatted() }
                    .joined(separator: " ")
            }
            .accessibilityIdentifier("tools.speeds")
        }
    }

    /// Shows what is on the pasteboard. What the app wrote there itself, it reads without a question from iOS.
    private struct TapsPasteRow: View {
        @State private var pasted = "not read"

        var body: some View {
            Button("Pasted: \(pasted)") { pasted = UIPasteboard.general.string ?? "nothing" }
                .accessibilityIdentifier("menu.paste")
        }
    }

    /// Something to keep, for `-TrailLogData YES`.
    @Model
    final class TapsNote {
        var made = Date.now

        init() {}
    }

    /// Reads and writes the app's SwiftData store from inside the menu, as any view of the app's does.
    private struct TapsDataRow: View {
        @Query private var notes: [TapsNote]
        @Environment(\.modelContext) private var context

        var body: some View {
            Button("Notes kept: \(notes.count)") { context.insert(TapsNote()) }
                .accessibilityIdentifier("menu.keepNote")
        }
    }

    /// What `-TrailLogLeft YES` watches: each is held weakly, so it is counted only while something else holds it.
    @MainActor
    enum TapsLeftovers {
        private static let objects = NSHashTable<AnyObject>.weakObjects()

        static var count: Int {
            objects.allObjects.count
        }

        static func watch(_ object: AnyObject) {
            objects.add(object)
        }
    }

    /// Hands four things to be watched: its own state, a view of its own, and the sheet and the window it is in.
    private struct TapsHeldRow: View {
        @State private var state = NSObject()
        @State private var held = 0

        var body: some View {
            Text("Held by this row: \(held)")
                .accessibilityIdentifier("menu.held")
                .background {
                    TapsProbe(state: state) { held = $0 }
                }
        }
    }

    private struct TapsProbe: UIViewRepresentable {
        let state: NSObject
        let report: (Int) -> Void

        func makeUIView(context _: Context) -> TapsProbeView {
            TapsProbeView(state: state, report: report)
        }

        func updateUIView(_: TapsProbeView, context _: Context) {}
    }

    private final class TapsProbeView: UIView {
        private let state: NSObject
        private let report: (Int) -> Void

        init(state: NSObject, report: @escaping (Int) -> Void) {
            self.state = state
            self.report = report
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder _: NSCoder) {
            fatalError("TapsProbeView is made in code")
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let window, let sheet = window.rootViewController?.presentedViewController else { return }
            for object in [state, self, sheet, window] {
                TapsLeftovers.watch(object)
            }
            let count = TapsLeftovers.count
            // Not while the view tree is still being put together.
            DispatchQueue.main.async { [report] in report(count) }
        }
    }
#endif
