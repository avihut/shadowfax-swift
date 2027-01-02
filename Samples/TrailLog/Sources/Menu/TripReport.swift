// What a report about Trail Log holds besides the picture and the words: an extension of the app's own, with
// nothing that the package's own extensions couldn't do.
#if TRAIL_LOG_MENU
    import Shadowfax

    struct TripReport: DebugExtension {
        let store: TripStore

        func collect(into report: inout ReportDraft) {
            report.add("Trips", ["stored": store.trips.count, "miles": TrailSettings.shared.usesMiles])
            report.add("Trip names", store.trips.map(\.name).joined(separator: "\n"))
        }
    }
#endif
