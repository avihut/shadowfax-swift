import Foundation
import Shadowfax
import SwiftUI

/// "Report an issue": the row in the menu that opens the composer. List it, and
/// ``Shadowfax/Shadowfax/report(_:attaching:)`` opens the composer from the app's own code too.
///
/// ```swift
/// static let menu = Shadowfax {
///     Shake()
///     Reports()
/// }
/// ```
///
/// The composer shows everything that goes: the words, a picture of the screen, and what every extension's
/// ``Shadowfax/DebugExtension/collect(into:)`` added. What an extension only offers is not there yet: the composer
/// has no way to ask for it. The reporter can open and remove each part, and nothing leaves
/// the phone before they tap Send, which opens the system's share sheet.
///
/// The picture is of the app's windows as they were when the menu was opened, and, with the app live behind a low
/// menu, as they are when "Report an issue" is tapped. It is held in memory until a report is started or the menu
/// closes. It has no keyboard, only the empty place for it: iOS draws the keyboard in a window the app can't reach.
/// A password field is empty in it, and a colour outside sRGB comes out a little duller than on the screen. What it
/// holds of a video or a camera's view has not been tried.
public struct Reports: DebugExtension {
    let held: Held

    /// Makes the row. Nothing runs until the menu opens.
    public init() {
        self.init(stage: .system)
    }

    init(stage: ReportStage) {
        held = Held(stage: stage)
    }

    /// The row "Report an issue", in a section of its own.
    public var rows: some View {
        ReportRow(held: held)
    }

    /// Lets ``Shadowfax/Shadowfax/report(_:attaching:)`` open the composer for this menu.
    public func attach(to menu: Shadowfax) {
        held.menu = menu
        Self.listed.setObject(held, forKey: menu)
    }

    /// Takes the picture of the screen, while the app is still as it was.
    public func menuWillOpen() {
        held.isUp = true
        held.isLive = held.menu?.isLiveBehindMenu == true
        held.picture = held.stage.take()
    }

    /// Lets the picture go, and what the row saw of the app's environment. A report that was started has its own
    /// hold on both.
    public func menuDidClose() {
        held.isUp = false
        held.picture = nil
        held.environment = nil
    }

    /// Each menu that lists the row and that the second lock has let start.
    static let listed = NSMapTable<Shadowfax, Held>.weakToStrongObjects()

    /// What an extension, which is a value, keeps between the calls.
    @MainActor
    final class Held {
        weak var menu: Shadowfax?
        let stage: ReportStage
        /// The screen as it was when the menu was opened, while the menu is up.
        var picture: Picture?
        /// The app stays live behind the menu that is up.
        var isLive = false
        /// The menu is on the screen, or coming to it.
        var isUp = false
        /// What the app set, as the row sees it.
        fileprivate(set) var environment: EnvironmentValues?

        init(stage: ReportStage) {
            self.stage = stage
        }

        /// What the row sees. It is kept only while the menu is up: a row may be drawn once more on its way out, and
        /// nothing of the app is to be held by a closed menu.
        func saw(_ environment: EnvironmentValues) {
            if isUp {
                self.environment = environment
            }
        }

        /// The picture for a report started by the row: the one from the opening, unless the app was live behind the
        /// menu since, where that one may be long out of date.
        func pictureForRow() -> Picture? {
            isLive ? stage.take() : picture ?? stage.take()
        }
    }
}

/// What a report is started with.
struct ReportRequest {
    var message: String
    var attached: String?
    var picture: Picture?
    var environment: EnvironmentValues?
}

/// What of a report needs a screen, so that a test can stand in for it.
struct ReportStage {
    /// A picture of the app as it is now.
    var take: @MainActor () -> Picture?
    /// No composer is up, and there is somewhere to open one.
    var isFree: @MainActor () -> Bool
    var open: @MainActor (Shadowfax, ReportRequest) -> Void

    /// The phone's. On macOS, where the package builds for its logic tests, there is none.
    @MainActor
    static var system: Self {
        #if canImport(UIKit)
            Self(
                take: AppScreen.picture,
                isFree: { ReportWindow.current == nil && AppScreen.scene != nil },
                open: ReportWindow.open,
            )
        #else
            Self(take: { nil }, isFree: { false }, open: { _, _ in })
        #endif
    }
}

public extension Shadowfax {
    /// Opens the composer over whatever is up, with a picture of the screen as it is now, what the menu's extensions
    /// put into a report, and `message` as the words, which the reporter can change. An open menu closes first.
    /// Nothing is sent until the reporter taps Send.
    ///
    /// ```swift
    /// TestTools.menu.report("The trip's distance doesn't add up", attaching: trip.summary)
    /// ```
    ///
    /// - Parameters:
    ///   - message: The words the composer starts with.
    ///   - text: Text that goes with the report, as a part of its own the reporter sees and can remove.
    /// - Returns: False when no composer opens: the menu lists no ``Reports``, a composer is up already, the app has
    ///   no scene, or the second lock keeps the package shut. That is so in a customer's install (unless the menu was
    ///   made with `startsForCustomers: true`), and while the package doesn't know yet which install this is. True says
    ///   that one was asked for: none opens all the same where no folder for the report can be made, and of two calls
    ///   made while an open menu is closing, only the first's words are in the composer.
    @discardableResult
    func report(_ message: String = "", attaching text: String? = nil) -> Bool {
        startReport(ReportRequest(message: message, attached: text)) { $0.stage.take() }
    }
}

extension Shadowfax {
    /// - Parameter picture: Asked for before an open menu closes, and only when a report does start.
    func startReport(_ request: ReportRequest, picture: @MainActor (Reports.Held) -> Picture?) -> Bool {
        // Listed only once the second lock has opened.
        guard let held = Reports.listed.object(forKey: self), held.stage.isFree() else { return false }
        var request = request
        request.picture = picture(held)
        close { [self] in held.stage.open(self, request) }
        return true
    }
}

private struct ReportRow: View {
    let held: Reports.Held

    var body: some View {
        Section {
            Button {
                guard let menu = held.menu else { return }
                let request = ReportRequest(message: "", environment: held.environment)
                // With a report up already, closing the menu goes back to it.
                if !menu.startReport(request, picture: { $0.pictureForRow() }) {
                    menu.close()
                }
            } label: {
                VStack(alignment: .leading) {
                    Text(ReportsWords.reportIssue)
                    Text(ReportsWords.reportIssueDetail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityIdentifier("menu.report")
            // What the app set for the menu, for the composer to look the same. A transform sees each change.
            .transformEnvironment(\.self) { held.saw($0) }
        }
    }
}
