#if canImport(UIKit)
    import Shadowfax
    import SwiftUI
    import UIKit

    /// The window the composer is shown in, above the app's sheets, covers and alerts. It is there only while the
    /// composer is, and closing it leaves the screens under it as they were, but for the keyboard.
    final class ReportWindow: UIWindow {
        /// The one that is up. It holds itself here, and nothing holds it once it has closed.
        private(set) static var current: ReportWindow?
        private weak var below: UIWindow?
        private weak var composer: Composer?

        static func open(_ menu: Shadowfax, _ request: ReportRequest) {
            // A second report asked for while the first was on its way finds it here.
            guard current == nil, let scene = AppScreen.scene else { return }
            let window = ReportWindow(windowScene: scene)
            // shortcut: where not even a folder for the report can be made, as on a full phone, nothing opens and
            // nothing says so. The real thing tells the reporter.
            guard let composer = try? Composer(
                words: request.message,
                picture: request.picture,
                attached: request.attached,
                collect: menu.reportDraft(startingWith:),
                deliver: { [weak window] report in
                    guard let window else { return false }
                    return try await window.share(report)
                },
            ) else { return }
            current = window
            window.show(composer, environment: request.environment)
        }

        private func show(_ composer: Composer, environment: EnvironmentValues?) {
            below = windowScene.flatMap(AppScreen.front)
            // shortcut: what had the keyboard doesn't get it back when the composer closes. The real thing hands it back
            // as the menu does, which has handed it back just before this where the report came from the menu.
            below?.endEditing(true)
            self.composer = composer
            windowLevel = .alert + 1
            tintColor = below?.tintColor
            accessibilityViewIsModal = true
            var environment = environment
            // What the app did to its own views, or the list to its row, is not said of the composer.
            environment?.isEnabled = true
            environment?.redactionReasons = []
            environment?.lineLimit = nil
            environment?.textCase = nil
            // shortcut: a report from the app's code has only the tint and the light or dark of the app's window: no
            // menu is up to hand over what the app set. The real thing keeps it from the view the menu is attached to.
            let light: UIUserInterfaceStyle? = environment.map { $0.colorScheme == .dark ? .dark : .light }
            overrideUserInterfaceStyle = light ?? below?.traitCollection.userInterfaceStyle ?? .unspecified
            let host = UIHostingController(
                rootView: ReportHost(composer: composer, environment: environment) { [weak self] in
                    composer.close()
                    self?.leave()
                },
            )
            host.view.backgroundColor = .clear
            rootViewController = host
            makeKeyAndVisible()
        }

        private func leave() {
            isHidden = true
            rootViewController = nil
            below?.makeKey()
            Self.current = nil
        }

        // shortcut: an end that UIKit tells of after the sheet has left is not heard, so a report that went then is not
        // said to be sent. The real thing waits for it while the reporter has the report back.

        /// The system's share sheet for the archive, over the composer. True only when the system says that it was
        /// completed.
        private func share(_ report: Report) async throws -> Bool {
            guard var top = rootViewController else { return false }
            while let next = top.presentedViewController {
                top = next
            }
            let sheet = SharedSheet(activityItems: [report.archive], applicationActivities: nil)
            // An iPad shows it as a popover, which needs a place to point from.
            sheet.popoverPresentationController?.sourceView = top.view
            sheet.popoverPresentationController?.sourceRect = CGRect(
                x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0,
            )
            sheet.popoverPresentationController?.permittedArrowDirections = []
            let end = ShareEnd()
            sheet.gone = { [weak self, weak top, weak sheet] in
                // The swipe shuts at once. Where an action's own screen stands in the sheet's place and no end is
                // ever told, Stop is then the way back, and it keeps the report.
                self?.composer?.isCovered = false
                // A turn later: what the handler is told of the same end comes first, and a screen that took the
                // sheet's place is there. The sheet itself, still on its way out, is not another.
                Task {
                    let shown = top?.presentedViewController
                    end.sheetWent(showingAnother: shown != nil && shown !== sheet)
                }
            }
            Self.listen(to: sheet, for: end)
            // The composer's own sheet is not to be held modal under the share sheet: see `maySwipeAway`.
            composer?.isCovered = true
            defer { composer?.isCovered = false }
            return try await withTaskCancellationHandler {
                try await withCheckedThrowingContinuation { continuation in
                    end.answer = { continuation.resume(with: $0) }
                    top.present(sheet, animated: true)
                }
            } onCancel: {
                Task { @MainActor in end.give(.success(false)) }
            }
        }

        /// By UIKit's header the handler is "set to nil after activity performs or view controller is dismissed". So
        /// after a back-out it is set again, for the sheet's next end to have one to call: at once, and on the next
        /// turn too, in case UIKit clears it as this one returns.
        private static func listen(to sheet: UIActivityViewController, for end: ShareEnd) {
            sheet.completionWithItemsHandler = { [weak sheet] activity, completed, _, error in
                let isUp = sheet?.presentingViewController != nil
                guard end.told(chose: activity != nil, completed: completed, error: error, isUp: isUp), let sheet
                else { return }
                listen(to: sheet, for: end)
                Task { listen(to: sheet, for: end) }
            }
        }
    }

    /// The system's sheet, which says that it has left the screen: its handler may not be called then.
    private final class SharedSheet: UIActivityViewController {
        var gone: (@MainActor () -> Void)?

        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            // Not where a chosen action's own screen has only covered it.
            if isBeingDismissed || presentingViewController == nil {
                gone?()
            }
        }
    }
#endif
