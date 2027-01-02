// For the tap tests: a file that an action shares by itself, and what became of it. An app that adds Shadowfax
// writes none of this.
#if TRAIL_LOG_MENU
    import Shadowfax
    import SwiftUI

    /// `-TrailLogShareRow YES` puts into the menu a row whose action shares a file of its own once the test says so,
    /// and over the trips a button that says whether that file is still there, and whether the Files app's copy of it
    /// is whole.
    @MainActor
    enum TapsShare {
        static var isAsked: Bool {
            UserDefaults.standard.bool(forKey: "TrailLogShareRow")
        }

        /// A name of this launch's own, so that a copy that an earlier run saved isn't taken for this one.
        static let name = "trail-log-\(UUID().uuidString.prefix(8)).csv"
        static let file = FileManager.default.temporaryDirectory.appending(path: name)
        static let contents = Data((1 ... 2000).map { "\($0),a line of the trail log\n" }.joined().utf8)

        static var said: String {
            let ours = FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) ? "there" : "gone"
            return "ours: \(ours); saved: \(saved)"
        }

        /// What the Files app holds by that name. A simulator's app can read it, and an iPhone's can't.
        private static var saved: String {
            let containers = URL.homeDirectory // .../Containers/Data/Application/<this app>
                .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            let all = FileManager.default.enumerator(
                at: containers.appending(path: "Shared/AppGroup"), includingPropertiesForKeys: nil,
            )
            while let found = all?.nextObject() as? URL {
                guard found.lastPathComponent == name else { continue }
                let data = (try? Data(contentsOf: found)) ?? Data()
                return data == contents ? "whole" : "\(data.count) of \(contents.count) bytes"
            }
            return "none"
        }
    }

    /// The action shares at its end, as an app's own does. It says no success over the app, being handed no progress.
    struct TapsShareRow: View {
        let menu: Shadowfax?

        var body: some View {
            ActionRow("Share a file by itself", id: "menu.shareByItself", running: "Waiting to share", done: "Shared") {
                for await _ in TapsWakes.asked("TrailLog.share") {
                    break
                }
                try TapsShare.contents.write(to: TapsShare.file)
                menu?.share(TapsShare.file, removingAfterwards: true)
            }
        }
    }

    struct TapsShareCheck: View {
        @State private var said = "not looked"

        var body: some View {
            Button {
                said = TapsShare.said
            } label: {
                Text(verbatim: "File")
            }
            .accessibilityLabel(Text(verbatim: said))
            .accessibilityIdentifier("trips.fileNow")
        }
    }
#endif
