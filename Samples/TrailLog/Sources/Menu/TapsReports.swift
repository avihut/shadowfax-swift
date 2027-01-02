// What only the tap tests of the composer ask for, by a launch argument. An app that adds Shadowfax writes none of
// this.
#if TRAIL_LOG_MENU
    import Shadowfax
    import SwiftUI

    /// `-TrailLogReport YES` puts a button over the trips that reports from code, `-TrailLogPaint YES` adds a row
    /// that paints the app red behind the menu, `-TrailLogStopwatch YES` times what reporting adds to an opening,
    /// `-TrailLogSecure YES` puts a password field over the trips, and `-TrailLogLargePart YES` and
    /// `-TrailLogMarkedFile YES` put a file of each kind in a report. `-TrailLogLow YES` turns the menu's low switch
    /// on at launch.
    extension TapsSetup {
        static var reportsFromCode: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogReport")
        }

        static var canPaint: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogPaint")
        }

        static var timesOpening: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogStopwatch")
        }

        static var hasLargePart: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogLargePart")
        }

        static var hasMarkedFile: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogMarkedFile")
        }
    }

    /// For the tap tests: starts a report from the app's own code, with words and text of its own.
    struct TapsReportButton: View {
        let menu: Shadowfax

        var body: some View {
            Button("Report from code") {
                menu.report("It stopped on this screen", attaching: "trip: Otterglass Loop\nkilometres: 8.4")
            }
            .trailButtons()
            .accessibilityIdentifier("trips.report")
        }
    }

    /// Files that only the tap tests put in a report.
    @MainActor
    enum TapsFiles {
        static func sparse(gigabytes: UInt64) -> URL {
            let file = FileManager.default.temporaryDirectory.appending(path: "trail-log-large.bin")
            FileManager.default.createFile(atPath: file.path(percentEncoded: false), contents: nil)
            let handle = try? FileHandle(forWritingTo: file)
            try? handle?.truncate(atOffset: gigabytes << 30)
            try? handle?.close()
            return file
        }

        static func marked() -> URL {
            let file = FileManager.default.temporaryDirectory.appending(path: "trail-log-marked.csv")
            try? Data("Kettlewick\n".utf8).write(to: file)
            let note = Array("trail-log-side-note".utf8)
            setxattr(file.path(percentEncoded: false), "com.apple.metadata:kMDItemWhereFroms", note, note.count, 0, 0)
            return file
        }
    }

    /// Times what the extensions listed between the two halves do as the menu opens.
    @MainActor
    enum TapsStopwatch {
        static var began = ContinuousClock.now
        static var said = "not timed"
    }

    struct TapsStopwatchStart: DebugExtension {
        func menuWillOpen() {
            TapsStopwatch.began = .now
        }
    }

    struct TapsStopwatchStop: DebugExtension {
        func menuWillOpen() {
            let took = (ContinuousClock.now - TapsStopwatch.began) / .milliseconds(1)
            TapsStopwatch.said = "\(Int(took.rounded())) ms"
        }
    }

    /// Whether the app has painted itself red behind the menu: a change a test can see in a picture.
    @Observable
    @MainActor
    final class TapsPaint {
        static let shared = TapsPaint()
        var isOn = false
    }

    extension View {
        /// Red over the whole app, once the menu's row has asked for it, and the low switch on from the launch.
        func tapsForReports() -> some View {
            overlay {
                if TapsPaint.shared.isOn {
                    Color.red
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }
            }
            .onAppear {
                if UserDefaults.standard.bool(forKey: "TrailLogLow") {
                    TrailSettings.shared.opensLow = true
                }
            }
        }
    }

    struct TapsSecureField: View {
        private let isShown = UserDefaults.standard.bool(forKey: "TrailLogSecure")
        @State private var password = ""

        var body: some View {
            if isShown {
                SecureField("Password", text: $password)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
                    .padding()
                    .accessibilityIdentifier("trips.secure")
            }
        }
    }
#endif
