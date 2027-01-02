// Everything of Trail Log's that uses Shadowfax is in this folder, and each file is whole behind the app's own
// flag, which only the test builds set (project.yml).
#if TRAIL_LOG_MENU
    import Shadowfax
    import ShadowfaxReports
    import SwiftUI

    extension View {
        /// Attaches Trail Log's debug menu to the root view. The app writes `.environment(store)` **after** this, so
        /// that the menu's rows see the store.
        func trailLogMenu(_ store: TripStore) -> some View {
            modifier(TrailLogMenu(store: store))
        }
    }

    extension View {
        /// The glass buttons of iOS 26, and before that the system's bordered ones.
        @ViewBuilder
        func trailButtons() -> some View {
            if #available(iOS 26, *) {
                buttonStyle(.glass)
            } else {
                buttonStyle(.bordered)
            }
        }
    }

    /// The menu is built here, at the root, with the store in hand.
    private struct TrailLogMenu: ViewModifier {
        let store: TripStore
        @State private var menu: Shadowfax

        init(store: TripStore) {
            self.store = store
            _menu = State(initialValue: Shadowfax {
                // An extension of the app's own, empty unless a tap test asks. First, so that a test finds its rows
                // without scrolling to them.
                TapsRows()
                if !TapsSetup.hasNoShake {
                    // How it opens. On a trip's page a shake is the app's own.
                    Shake(unless: { TrailScreens.shared.isTripOpen || TapsSetup.holdsShake })
                }
                if TapsSetup.isWorstCase {
                    WorstReportRows()
                    Rows { WorstOwnRows() }
                } else if let count = TapsSetup.rowCount {
                    Rows { TapsShortRows(count: count) }
                } else if !TapsSetup.hasNoRows {
                    // The two around `Reports()` time what it does as the menu opens, for a tap test.
                    if TapsSetup.timesOpening {
                        TapsStopwatchStart()
                    }
                    Reports() // "Report an issue", and `menu.report(…)`
                    if TapsSetup.timesOpening {
                        TapsStopwatchStop()
                    }
                    TripReport(store: store) // what a report about Trail Log holds besides
                    Rows { // what it shows: any SwiftUI rows
                        TrailRows(store: store)
                    }
                }
            }
            .sheet(heights: TapsSetup.heights)) // none, unless a tap test asks
        }

        func body(content: Content) -> some View {
            attached(content)
                // A low sheet, with the app live behind it, while the menu's own switch asks for one.
                .onChange(of: TrailSettings.shared.opensLow) { _, low in
                    menu.sheet(heights: low ? [.points(320), .medium, .large] : [], liveBehindLowest: true)
                }
                .environment(\.showsTripMarkers, Tools.markers.isOn)
                // What the rows read is set after `.debugMenu`. A change to it reaches an open menu.
                .environment(\.tripCount, store.trips.count)
                // A button of the app's own, to open the menu from code.
                .overlay(alignment: .bottomTrailing) {
                    VStack {
                        Button("Trail tools", systemImage: "wrench.and.screwdriver") { Tools.menu.open() }
                            .accessibilityIdentifier("trips.openTools")
                        Button("Debug menu", systemImage: "ladybug") { menu.open() }
                            .accessibilityIdentifier("trips.openMenu")
                    }
                    .labelStyle(.iconOnly)
                    .trailButtons()
                    .controlSize(.large)
                    .padding()
                }
                .overlay {
                    if TapsSetup.canShare {
                        TapsShareButtons(menu: menu)
                    }
                    if TapsSetup.reportsFromCode {
                        TapsReportButton(menu: menu)
                    }
                }
                .modifier(TapsSetup())
        }

        @ViewBuilder
        private func attached(_ content: Content) -> some View {
            if TapsSignOut.isAsked {
                content.modifier(TapsSignOut())
            } else if TapsSetup.hasNoMenu {
                content // for the tap test that needs a measure of the app without the package
            } else {
                content.debugMenu(menu).debugMenu(Tools.menu)
            }
        }
    }

    /// Trail Log's rows: the long menu.
    struct TrailRows: View {
        let store: TripStore

        var body: some View {
            LoadTripsRow()
            TripActions(store: store)
            // What destroys something is in a section of its own, clear of what doesn't.
            Section {
                RemoveTripsRow(store: store)
                StartOverRow(store: store)
            } footer: {
                Text("Both change the trips on this phone.")
            }
            MapSections(store: store)
        }
    }

    /// For the tap tests: shares a file from outside the menu, now or once the app has left the front, and shares
    /// one that isn't there. It says what the package answered and whether the file is still there.
    private struct TapsShareButtons: View {
        let menu: Shadowfax
        @State private var said = "nothing yet"

        private static let file = FileManager.default.temporaryDirectory.appending(path: "trail-log-outside.csv")

        var body: some View {
            VStack {
                Button("Share") { share(Self.file, removing: false) }
                    .accessibilityIdentifier("trips.share")
                Button("Share once") { share(Self.file, removing: true) }
                    .accessibilityIdentifier("trips.shareOnce")
                Button("Share later") {
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        let isAway = UIApplication.shared.applicationState != .active
                        share(Self.file, removing: false)
                        said += isAway ? ", while away" : ", in front"
                    }
                }
                .accessibilityIdentifier("trips.shareLater")
                Button("Share nothing") {
                    said = "\(menu.share(URL(filePath: "/nothing-here"))), nothing"
                }
                .accessibilityIdentifier("trips.shareNothing")
                Button(said) {
                    let isThere = FileManager.default.fileExists(atPath: Self.file.path(percentEncoded: false))
                    said = isThere ? "file is there" : "file is gone"
                }
                .accessibilityIdentifier("trips.shared")
            }
            .trailButtons()
        }

        private func share(_ file: URL, removing: Bool) {
            try? Data("name\n".utf8).write(to: file)
            said = "\(menu.share(file, removingAfterwards: removing)), shown"
        }
    }

    /// A row that reads the store from the environment, as any view of the app's does.
    private struct LoadTripsRow: View {
        @Environment(TripStore.self) private var store

        var body: some View {
            Button("Load sample trips") { store.loadSamples() }
                .accessibilityIdentifier("menu.loadSampleTrips")
        }
    }

    /// A row that was handed the store, and asks before it acts.
    private struct RemoveTripsRow: View {
        let store: TripStore
        @Environment(\.tripCount) private var count
        @State private var isAsking = false

        var body: some View {
            Button(role: .destructive) {
                isAsking = true
            } label: {
                LabeledContent("Remove all trips", value: count, format: .number)
            }
            .accessibilityIdentifier("menu.removeAllTrips")
            .confirmationDialog("Remove all trips?", isPresented: $isAsking, titleVisibility: .visible) {
                Button("Remove", role: .destructive) { store.removeAll() }
                    .accessibilityIdentifier("menu.removeAllTrips.confirm")
            }
        }
    }

    private extension EnvironmentValues {
        @Entry var tripCount = 0
    }
#endif
