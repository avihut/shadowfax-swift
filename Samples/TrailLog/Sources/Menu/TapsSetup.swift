// What the tap tests ask for by a launch argument, to try the menu where Trail Log itself wouldn't take it. An
// app that adds Shadowfax writes none of this.
#if TRAIL_LOG_MENU
    import notify
    import SwiftUI

    /// `-TrailLogOver sheet|cover|alert` puts that over the trips at launch. `-TrailLogNoShake YES` and
    /// `-TrailLogNoRows YES` leave the shake or the rows out of the menu. `-TrailLogField YES` puts a text field
    /// over the trips, `-TrailLogData YES` gives the app a SwiftData store and the menu a row that uses it, and
    /// `-TrailLogLeft YES` counts what a closed menu leaves in memory. `-TrailLogWakes YES` keeps when the app
    /// wakes while nothing is going on, `-TrailLogNoMenu YES` leaves `.debugMenu` off to show what that is
    /// without the package, and `-TrailLogWakesControl YES` gives the app a timer of its own to be seen.
    /// `-TrailLogSlow YES` adds actions that take a while and a question with a message, `-TrailLogDisabled YES`
    /// turns the app's own views off and redacts them, `-TrailLogPaste YES` adds a row that reads the pasteboard,
    /// and `-TrailLogWorst YES` swaps the rows for the design's worst case. `-TrailLogExportSeconds 5` makes each
    /// trip of an export take that long, and `-TrailLogShare YES` puts buttons over the trips that share a file
    /// from outside the menu. `-TrailLogHeld YES` holds the shake off on every screen, `-TrailLogSpeeds YES` adds a
    /// row that reads each window's speed, and `-TrailLogStalls YES` keeps the longest the main thread stands still
    /// while something is scrolled, and offers the long menu's rows in a plain list of the app's own to compare.
    /// `-TrailLogFlatSlider YES` adds a slider with a range of no length, and `-TrailLogGlide YES` a square that
    /// crosses the trips by an animation of the app's own. `-TrailLogHebrew YES` adds rows for the Hebrew pictures.
    /// `TapsMends.swift`, `TapsReports.swift`, `TapsFocus.swift` and `TapsScroll.swift` hold more.
    struct TapsSetup: ViewModifier {
        static var hasNoShake: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogNoShake")
        }

        static var hasNoRows: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogNoRows")
        }

        static var hasData: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogData")
        }

        static var countsLeftovers: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogLeft")
        }

        static var holdsShake: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogHeld")
        }

        static var hasFlatSlider: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogFlatSlider")
        }

        static var showsSpeeds: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogSpeeds")
        }

        static var countsStalls: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogStalls")
        }

        static var countsWakes: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogWakes")
        }

        static var hasNoMenu: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogNoMenu")
        }

        static var hasSlowAction: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogSlow")
        }

        static var isDisabled: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogDisabled")
        }

        static var readsPasteboard: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogPaste")
        }

        static var isWorstCase: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogWorst")
        }

        static var canShare: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogShare")
        }

        static var secondsPerTrip: Double {
            let seconds = UserDefaults.standard.double(forKey: "TrailLogExportSeconds")
            return seconds > 0 ? seconds : 0.4
        }

        static var canTurnDark: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogCanTurnDark")
        }

        private let hasField = UserDefaults.standard.bool(forKey: "TrailLogField")
        private let over = UserDefaults.standard.string(forKey: "TrailLogOver")
        @Environment(TripStore.self) private var store: TripStore?
        @State private var isPlain = false
        @State private var stalls = "not counted"
        @State private var isSheet = false
        @State private var isCover = false
        @State private var isAlert = false
        @State private var left = -1
        @State private var wakes = "not counted"
        @State private var counted = 0 // said with each count's result, so that the test never reads an older one

        func body(content: Content) -> some View {
            withStore(content)
                // What an app does to its own views. None of it is meant for the menu.
                .disabled(Self.isDisabled)
                .redacted(reason: Self.isDisabled ? .placeholder : [])
                // The app's own light or dark, which `menu.turnDark` changes while the menu is up.
                .preferredColorScheme(TapsScheme.shared.isDark ? .dark : nil)
                .tapsForReports()
                .tapsForScrolling()
                .overlay(alignment: .bottomLeading) { corner }
                .overlay(alignment: .leading) { TapsFocusCorner() }
                .onAppear {
                    TapsModal.listen()
                    TapsSheetTop.listen()
                    if Self.countsStalls {
                        TapsStalls.start()
                    }
                    // At each launch, so that a version an earlier run left on the pasteboard can't pass for a copy.
                    if Self.readsPasteboard {
                        UIPasteboard.general.string = "not the version"
                    }
                    isSheet = over == "sheet"
                    isCover = over == "cover"
                    isAlert = over == "alert"
                }
                .sheet(isPresented: $isSheet) {
                    under("A sheet") { isSheet = false }
                }
                .fullScreenCover(isPresented: $isCover) {
                    under("A cover") { isCover = false }
                }
                .alert("An alert", isPresented: $isAlert) {
                    Button("OK") {}
                }
                .sheet(isPresented: $isPlain) { plain }
        }

        /// The long menu's rows with nothing of the menu around them.
        @ViewBuilder
        private var plain: some View {
            if let store {
                NavigationStack {
                    List { TrailRows(store: store) }
                        .toolbar {
                            Button("Done") { isPlain = false }
                                .accessibilityIdentifier("plain.done")
                        }
                }
                .environment(store)
            }
        }

        /// The store is set outside `.debugMenu`, as an app sets its own, so the menu's rows reach it.
        @ViewBuilder
        private func withStore(_ content: Content) -> some View {
            if Self.hasData {
                content.modelContainer(for: TapsNote.self, inMemory: true)
            } else {
                content
            }
        }

        @ViewBuilder
        private var corner: some View {
            if UserDefaults.standard.bool(forKey: "TrailLogGlide") {
                TapsGlide()
            }
            if hasField || TrailSettings.shared.showsField {
                TapsField()
            }
            TapsSecureField()
            if Self.countsLeftovers {
                Button("Left: \(left)") { left = TapsLeftovers.count }
                    .trailButtons()
                    .padding()
                    .accessibilityIdentifier("trips.countLeft")
            }
            if Self.countsStalls {
                VStack(alignment: .leading) {
                    Button {
                        isPlain = true
                    } label: {
                        Text(verbatim: "Plain")
                    }
                    .accessibilityIdentifier("trips.plain")
                    Button {
                        stalls = TapsStalls.take()
                    } label: {
                        Text(verbatim: "Stalls")
                    }
                    .accessibilityLabel(Text(verbatim: stalls))
                    .accessibilityIdentifier("trips.stalls")
                }
                .trailButtons()
                .padding()
            }
            if Self.hasMends {
                TapsInnerAnswer()
            }
            if Self.countsWakes {
                // No button: a pressed glass one starts drawing that can go on for many seconds.
                Text(verbatim: "Wakes")
                    .accessibilityLabel(Text(verbatim: wakes))
                    .padding()
                    .accessibilityIdentifier("trips.countWakes")
                    .task {
                        for await _ in TapsWakes.asked() {
                            countWakes()
                        }
                    }
            }
        }

        private func countWakes() {
            counted += 1
            wakes = "counting"
            Task { [count = counted] in wakes = await "count \(count): " + TapsWakes.report() }
        }

        private func under(_ title: LocalizedStringKey, done: @escaping () -> Void) -> some View {
            NavigationStack {
                Text(title)
                    .toolbar {
                        Button("Done", action: done)
                            .accessibilityIdentifier("over.done")
                    }
            }
        }
    }

    /// Keeps the longest the main thread is busy at a stretch while something is scrolled: from a wake to the next
    /// sleep, in the run loop's tracking mode only, which is the mode of a finger on a list and of its run after. What
    /// a test asks of the app is answered outside it.
    @MainActor
    enum TapsStalls {
        private static var woke = 0.0
        private static var longest = 0.0
        private static var long = 0
        private static var observer: CFRunLoopObserver?

        static func start() {
            guard observer == nil else { return }
            // The mode's entry and exit are ends of a stretch too: without the exit, the pause between two drags
            // would be counted as standing still.
            let activities: CFRunLoopActivity = [.entry, .afterWaiting, .beforeWaiting, .exit]
            observer = CFRunLoopObserverCreateWithHandler(nil, activities.rawValue, true, 0) { _, activity in
                MainActor.assumeIsolated {
                    let now = ProcessInfo.processInfo.systemUptime
                    if activity == .afterWaiting || activity == .entry {
                        woke = now
                    } else if woke > 0 {
                        longest = max(longest, now - woke)
                        long += now - woke > 0.05 ? 1 : 0
                        woke = 0
                    }
                }
            }
            CFRunLoopAddObserver(
                CFRunLoopGetMain(),
                observer,
                CFRunLoopMode(RunLoop.Mode.tracking.rawValue as CFString),
            )
        }

        /// The longest since the last take, in milliseconds, and how many went past 50.
        static func take() -> String {
            defer { (woke, longest, long) = (0, 0, 0) }
            return "longest \(Int((longest * 1000).rounded())) ms, \(long) over 50 ms"
        }
    }

    /// A square that crosses in four seconds, by an animation of SwiftUI's own. It sets off two seconds after the
    /// button, when a test's wait for the app to rest is over.
    private struct TapsGlide: View {
        @State private var isAcross = false

        var body: some View {
            VStack(alignment: .leading) {
                Button("Glide") {
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        withAnimation(.linear(duration: 4)) { isAcross = true }
                    }
                }
                .trailButtons()
                .accessibilityIdentifier("trips.glide")
                Color.white
                    .frame(width: 220, height: 20)
                    .overlay(alignment: .leading) {
                        Color.black
                            .frame(width: 20)
                            .offset(x: isAcross ? 200 : 0)
                    }
                    .accessibilityElement()
                    .accessibilityIdentifier("trips.glideTrack")
            }
            .padding()
        }
    }

    /// Keeps when the main run loop wakes over twenty seconds, and says the longest stretch without a wake. It waits
    /// ten seconds first, for what iOS does after a launch to be over.
    @MainActor
    enum TapsWakes {
        /// Yields each time the test asks for a count.
        static func asked(_ name: String = "TrailLog.countWakes") -> AsyncStream<Void> {
            AsyncStream { continuation in
                var token: Int32 = 0
                notify_register_dispatch(name, &token, .main) { _ in continuation.yield() }
                continuation.onTermination = { [token] _ in notify_cancel(token) }
            }
        }

        static func report() async -> String {
            try? await Task.sleep(for: .seconds(10))
            // One wake a second, to show that such a timer cuts every stretch to its own length.
            let control = UserDefaults.standard.bool(forKey: "TrailLogWakesControl")
                ? Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in }
                : nil
            let start = ProcessInfo.processInfo.systemUptime
            var times: [TimeInterval] = []
            var layers: String?
            let observer = CFRunLoopObserverCreateWithHandler(
                nil, CFRunLoopActivity.afterWaiting.rawValue, true, 0,
            ) { _, _ in
                let time = ProcessInfo.processInfo.systemUptime - start
                times.append(time)
                // Written down while it draws, by the observer that is awake anyway, so that looking adds no wake.
                if layers == nil, times.count >= 60, time - times[times.count - 60] <= 1 {
                    layers = MainActor.assumeIsolated { animatedLayers() }
                }
            }
            CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
            try? await Task.sleep(for: .seconds(20))
            CFRunLoopRemoveObserver(CFRunLoopGetMain(), observer, .commonModes)
            control?.invalidate()

            // The start and the end of the twenty seconds are edges of a stretch too.
            let edges = [0] + times + [ProcessInfo.processInfo.systemUptime - start]
            let longest = zip(edges, edges.dropFirst()).map { $1 - $0 }.max() ?? 0
            let list = times.map { $0.formatted(.number.precision(.fractionLength(1))) }.joined(separator: " ")
            return "gap \(Int((longest * 10).rounded())) tenths, \(times.count) wakes at \(list)" + drawing(times)
                + (layers.map { "; animated layers then: \($0)" } ?? "")
        }

        /// Each layer that has animations, in every window: the class of its view and the animations' keys.
        private static func animatedLayers() -> String {
            var found: [String] = []
            func walk(_ layer: CALayer, in window: String) {
                if let keys = layer.animationKeys(), !keys.isEmpty {
                    let view = layer.delegate.map { "\(type(of: $0))" } ?? "\(type(of: layer))"
                    found.append("\(window) > \(view) \(keys)")
                }
                for sublayer in layer.sublayers ?? [] {
                    walk(sublayer, in: window)
                }
            }
            for scene in UIApplication.shared.connectedScenes {
                for window in (scene as? UIWindowScene)?.windows ?? [] {
                    walk(window.layer, in: "\(type(of: window))")
                }
            }
            return found.isEmpty ? "none" : found.joined(separator: " | ")
        }

        /// Names a stretch that woke at the rate something is drawn at: 60 times or more in a second.
        private static func drawing(_ times: [TimeInterval]) -> String {
            var busiest = 0
            var from = 0.0
            var first = 0
            for (last, time) in times.enumerated() {
                while time - times[first] > 1 {
                    first += 1
                }
                if last - first + 1 > busiest {
                    busiest = last - first + 1
                    from = times[first]
                }
            }
            guard busiest >= 60 else { return "" }
            let start = from.formatted(.number.precision(.fractionLength(1)))
            return "; A STRETCH AT DRAWING RATE: \(busiest) wakes in the second from \(start)"
        }
    }

    /// What the app has chosen for itself, as an app's own settings would hold it.
    @Observable
    @MainActor
    final class TapsScheme {
        static let shared = TapsScheme()
        var isDark = false
    }
#endif
