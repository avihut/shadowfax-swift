#if canImport(UIKit)
    import SwiftUI
    import UIKit

    /// The environment the rows are to see, as the app's tree last handed it over.
    @MainActor
    final class KeptEnvironment {
        var environment: EnvironmentValues?

        func take(_ environment: EnvironmentValues, for menu: Shadowfax) {
            self.environment = environment
            guard let window = menu.presented as? MenuWindow else { return }
            // The menu is a view tree of its own: it is told after this tree's update, not in the middle of it.
            Task { [environment] in window.follow(environment) }
        }
    }

    /// An empty view in the app's tree, which gives the menu a window to open over.
    struct MenuAnchor: UIViewRepresentable {
        let menu: Shadowfax
        let kept: KeptEnvironment

        func makeUIView(context _: Context) -> MenuAnchorView {
            MenuAnchorView()
        }

        func updateUIView(_ view: MenuAnchorView, context: Context) {
            view.menu = menu
            view.kept = kept
            // In case the menu is opened before the first hand-over.
            kept.environment = kept.environment ?? context.environment
            view.connect()
        }
    }

    final class MenuAnchorView: UIView {
        var menu: Shadowfax?
        var kept: KeptEnvironment?

        /// It is there to be in the tree, and takes no part in touches or in what VoiceOver reads.
        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            accessibilityElementsHidden = true
        }

        @available(*, unavailable)
        required init?(coder _: NSCoder) {
            fatalError("MenuAnchorView is made in code")
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            connect()
        }

        func connect() {
            guard window != nil, let menu else { return }
            // shortcut: an app with several scenes opens the menu in the one attached or updated last. The real
            // thing picks the scene in front.
            menu.present = { [weak self] menu in
                self?.openingPlace.flatMap { MenuWindow(menu: menu, environment: $0.environment, over: $0.window) }
            }
            menu.canPresent = { [weak self] in self?.openingPlace != nil }
            menu.attach()
        }

        /// What a menu would open over, and what it would take along. Nil while this view is in no window, and while a
        /// menu is up in that window's scene.
        private var openingPlace: (window: UIWindow, environment: EnvironmentValues)? {
            guard let window, let scene = window.windowScene, !MenuWindow.isUp(in: scene),
                  let environment = kept?.environment
            else { return nil }
            return (window, environment)
        }
    }

    /// The window the menu is shown in, above the app's sheets, covers and alerts. It exists only while the menu is
    /// up, and closing the menu leaves what was under it as it was: who was first responder there is again.
    final class MenuWindow: UIWindow, MenuOnScreen {
        let model: MenuModel
        private weak var below: UIWindow?
        /// The height the app is live behind the sheet at, as it was when the menu opened. Nil where it never is.
        private let liveHeight: PresentationDetent?
        /// Takes the window off the screen and tells the menu.
        private let departure = Departure()
        private var isAskedToClose = false

        var isLeaving: Bool {
            isAskedToClose || rootViewController?.presentedViewController?.isBeingDismissed == true
        }

        /// A menu is up in the scene, whichever value asked for it.
        static func isUp(in scene: UIWindowScene) -> Bool {
            scene.windows.contains { $0 is MenuWindow && !$0.isHidden }
        }

        /// Nil when a menu is already up here, whichever value asked for it.
        init?(menu: Shadowfax, environment: EnvironmentValues, over appWindow: UIWindow) {
            guard let scene = appWindow.windowScene, !Self.isUp(in: scene) else { return nil }
            let lowest = menu.lowestHeight(on: appWindow.bounds.height)?.detent
            liveHeight = menu.isLiveBehind ? lowest : nil
            model = MenuModel(environment: environment, detent: lowest ?? .large)
            below = scene.keyWindow
            super.init(windowScene: scene)

            // Looked for before the keyboard is put away: afterwards nobody is first responder.
            // shortcut: only the window below is walked. A field in an `inputAccessoryView` lies in the keyboard's
            // window; the real thing looks there too.
            let focused = below?.firstResponderWithin
            // What the app had put up by then, so that what it puts up later is told apart.
            let wasUp = NSHashTable<UIViewController>.weakObjects()
            below?.rootViewController?.putUp.forEach { wasUp.add($0) }
            // The keyboard sits above every window level, so it goes first.
            below?.endEditing(true)
            windowLevel = .alert + 1
            tintColor = appWindow.tintColor
            follow(environment)
            departure.steps = { [weak self, weak menu, weak focused] in
                // Asked before the window goes. Where another has taken the key meanwhile, the focus is its own.
                let hadTheKey = self.map { $0.windowScene?.keyWindow === $0 } == true
                self?.isHidden = true
                self?.rootViewController = nil
                self?.below?.makeKey()
                // Before `closed()`, so that what the app does after the close has the last word.
                if hadTheKey, let focused, let below = self?.below {
                    handBack(focused, in: below, wasUp: wasUp)
                }
                menu?.closed()
            }
            let host = UIHostingController(rootView: MenuHost(
                menu: menu,
                model: model,
                heights: menu.detents, // as they are at this opening
                liveHeight: liveHeight,
            ) { [weak self] in
                self?.departure.leave()
            })
            host.view.backgroundColor = .clear
            rootViewController = host
            makeKeyAndVisible()
        }

        @available(*, unavailable)
        required init?(coder _: NSCoder) {
            fatalError("MenuWindow is made in code")
        }

        /// The app behind is to take touches and be there for VoiceOver only while the sheet rests at the height it is
        /// live behind, with no question or sheet of a row's over it.
        private var reachesApp: Bool {
            model.detent == liveHeight && rootViewController?.presentedViewController?.putUp.isEmpty != false
        }

        /// Modal wherever the app can't be reached: the menu tells iOS that it alone is to be read. It is asked for
        /// each time, since the height and what is over the sheet change while the menu is up. The answer was seen to
        /// be right at each step. On an iPhone with iOS 27.3, VoiceOver read none of the app's list behind a full
        /// menu, a low one made tall, or under a question.
        override var accessibilityViewIsModal: Bool {
            get { !reachesApp }
            set {}
        }

        /// With the app live behind a low sheet, a touch beside the sheet lands on the clear root: it goes on to
        /// the app's window.
        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            let hit = super.hitTest(point, with: event)
            return reachesApp && (hit === self || hit === rootViewController?.view) ? nil : hit
        }

        /// Takes what the app's tree handed over, when the menu opens and at each change.
        func follow(_ environment: EnvironmentValues) {
            var environment = environment
            // What the app did to its own views, such as `.disabled`, is not said of the menu.
            environment.isEnabled = true
            environment.redactionReasons = []
            model.environment = environment
            // The app's light or dark, for the sheet's background and bars too. It is set on the menu's own window,
            // which can't reach the app's.
            overrideUserInterfaceStyle = environment.colorScheme == .dark ? .dark : .light
        }

        /// Closes once nothing of the menu's is on its way in or out, so that a question or a sheet that is still
        /// closing finishes first.
        func close() {
            isAskedToClose = true
            // No sheet on the screen, nothing to wait for.
            guard let sheet = rootViewController?.presentedViewController else { return departure.leave() }
            for controller in [sheet] + sheet.putUp where controller.isBeingPresented || controller.isBeingDismissed {
                guard let transition = controller.transitionCoordinator else { continue }
                departure.wait { done in
                    // What UIKit answers is about the animations, not the completion, which comes at NO too: seen on
                    // iOS 18.6, with an animation of nothing handed over, as here.
                    transition.animate(alongsideTransition: { _ in }, completion: { _ in done() })
                } then: { [weak self] in
                    self?.close()
                }
                return
            }
            model.isClosing = true
        }
    }

    private extension UIView {
        /// The first responder among this view and what it holds: a view, or a controller that one of them is the
        /// view of.
        var firstResponderWithin: UIResponder? {
            if isFirstResponder {
                return self
            }
            if let controller = next as? UIViewController, controller.isFirstResponder {
                return controller
            }
            for view in subviews {
                if let found = view.firstResponderWithin {
                    return found
                }
            }
            return nil
        }
    }

    /// This view, or this controller's view, is still in a window.
    @MainActor
    private func isInAWindow(_ responder: UIResponder) -> Bool {
        ((responder as? UIViewController)?.viewIfLoaded ?? responder as? UIView)?.window != nil
    }

    /// Makes `responder` first responder again, unless the app has had its say since the menu opened: it gave the
    /// focus to another, or put something up, which a keyboard would lie over.
    @MainActor
    private func handBack(_ responder: UIResponder, in window: UIWindow, wasUp: NSHashTable<UIViewController>) {
        guard isInAWindow(responder), window.firstResponderWithin == nil,
              window.rootViewController?.putUp.allSatisfy({ wasUp.contains($0) }) != false
        else { return }
        // A text field that clears itself as editing begins would lose its text to this beginning.
        let field = responder as? UITextField
        let clears = field?.clearsOnBeginEditing == true
        field?.clearsOnBeginEditing = false
        responder.becomeFirstResponder()
        field?.clearsOnBeginEditing = clears
    }

    private extension UIViewController {
        /// What this one, or any it holds, has put up, and what that has put up in turn. A controller may be in it
        /// more than once. By UIKit's header the root puts a question up unless a controller in between asks to, and
        /// then the sheet's own `presentedViewController` doesn't say it, so every controller is asked.
        var putUp: [UIViewController] {
            let own = presentedViewController.map { [$0] + $0.putUp } ?? []
            return own + children.flatMap(\.putUp)
        }
    }

    /// What an open menu follows: the app's environment as it changes, the height the sheet rests at, and whether the
    /// app's code asked it to close.
    @Observable
    @MainActor
    final class MenuModel {
        var environment: EnvironmentValues
        /// Holds only for heights the app named: where it names none, nothing writes it.
        var detent: PresentationDetent
        var isClosing = false

        init(environment: EnvironmentValues, detent: PresentationDetent) {
            self.environment = environment
            self.detent = detent
        }
    }

    /// The heights the app named, said on the sheet. With none, the menu's view says them, by its rows.
    private struct NamedHeights: ViewModifier {
        let heights: Set<PresentationDetent>
        @Binding var selection: PresentationDetent

        func body(content: Content) -> some View {
            if heights.isEmpty {
                content
            } else {
                content.presentationDetents(heights, selection: $selection)
            }
        }
    }

    /// The window's clear root, which puts up the system's sheet as soon as it is there.
    private struct MenuHost: View {
        let menu: Shadowfax
        @Bindable var model: MenuModel
        let heights: Set<PresentationDetent>
        let liveHeight: PresentationDetent?
        let closed: () -> Void
        @State private var isShown = false

        var body: some View {
            Color.clear
                .ignoresSafeArea()
                .onAppear { isShown = true }
                .sheet(isPresented: $isShown, onDismiss: closed) {
                    menu.surround(AnyView(MenuView(menu: menu, goesByRows: heights.isEmpty) { isShown = false }))
                        .modifier(NamedHeights(heights: heights, selection: $model.detent))
                        .presentationBackgroundInteraction(liveHeight.map { .enabled(upThrough: $0) } ?? .automatic)
                        .presentationContentInteraction(.scrolls)
                }
                .onChange(of: model.isClosing) { isShown = false }
                // The app's environment, its own objects too. It is set here, outside `.sheet`, so that the sheet and
                // what is in it set what belongs to their own trees over it.
                .environment(\.self, model.environment)
        }
    }
#endif

/// A menu's leaving: once, whoever asks and however often.
@MainActor
final class Departure {
    /// Takes the menu off the screen and tells it. Nil once it has.
    var steps: (() -> Void)?
    private let limit: @MainActor () async -> Void
    /// There only while a close waits.
    private var limited: Task<Void, Never>?

    /// - Parameter limit: Returns when a wait has lasted long enough, or when it is cancelled. Ten seconds, since Slow
    ///   animations runs every window at a fifth of its speed: about 6 s for what took 1.2.
    init(limit: @escaping @MainActor () async -> Void = { try? await Task.sleep(for: .seconds(10)) }) {
        self.limit = limit
    }

    func leave() {
        stopWaiting()
        let steps = steps
        self.steps = nil
        steps?()
    }

    /// For a close that has to wait. `queue` hands UIKit a completion for what is still on its way, and `again` closes
    /// once that has ended. Beside it stands one limit, so that a completion that never came couldn't leave the menu
    /// up with what was to run after it never run. Whichever comes first closes.
    func wait(_ queue: (@escaping @Sendable () -> Void) -> Void, then again: @escaping @MainActor () -> Void) {
        if limited == nil {
            limited = Task {
                await limit()
                if !Task.isCancelled {
                    leave()
                }
            }
        }
        queue {
            Task { @MainActor in
                self.stopWaiting()
                again()
            }
        }
    }

    private func stopWaiting() {
        limited?.cancel()
        limited = nil
    }
}
