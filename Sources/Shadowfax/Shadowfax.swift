import SwiftUI

/// An app's debug menu: what opens it, and what it shows.
///
/// The app makes one value, lists its extensions in the order the menu shows them, and attaches it to its root
/// view with ``SwiftUICore/View/debugMenu(_:)``. Keep the value, as a `static let` or in `@State`:
///
/// ```swift
/// static let menu = Shadowfax {
///     Shake()                                      // how it opens
///     Rows {                                       // what it shows: any SwiftUI rows
///         Button("Load sample data") { Samples.load() }
///     }
/// }
/// ```
///
/// With no trigger listed, only ``open()`` opens it. Where the app has a type of its own called `Shake` or
/// `Rows`, it names the package's one `Shadowfax::Shake` (Swift 6.3 and later). On an older Xcode the app
/// renames its own type.
///
/// **A second lock.** The app keeps the package out of its store build. Should it get there all the same, the menu
/// stays shut in a customer's install: the App Store, another marketplace or the web. Nothing of the menu starts
/// until the package knows that the install is a tester's: at once in the simulator and in a build installed from
/// Xcode, ad hoc or enterprise, and in a TestFlight build when the system has answered.
@MainActor
public final class Shadowfax {
    let title: LocalizedStringResource
    let extensions: [any DebugExtension]
    /// Set by ``sheet(heights:liveBehindLowest:)``.
    var heights: [SheetHeight] = []
    var isLiveBehind = false
    /// Set by ``around(_:)``.
    var surround: @MainActor (AnyView) -> AnyView = { $0 }
    /// What ``close(then:)`` was given while the menu was still up.
    private var whenClosed: [@MainActor () -> Void] = []
    /// The runs of the actions in this menu's rows: they outlive the menu's closing.
    let runs = ActionRuns()
    /// Set by the view the menu is attached to: puts the menu on the screen and returns what holds it there.
    var present: ((Shadowfax) -> AnyObject?)?
    /// Set beside ``present``, by the same view: whether that would put a menu up if it were asked now.
    var canPresent: (() -> Bool)?
    /// What holds the menu on the screen. It is nil while the menu is closed.
    private(set) var presented: AnyObject?
    private var isAttached = false
    /// An extension is being told that the menu is about to open.
    private var isOpening = false
    private let lock: SecondLock
    /// The kept switches, which are read once the lock has opened.
    private let switches: Switches
    /// Whether the second lock lets what an app calls from its own code do anything. Not while it has no answer.
    var mayStart: Bool {
        lock.isOpen == true
    }

    /// ``open()`` was called while the lock had no answer yet.
    private var wantsOpen = false

    /// Makes a menu. Nothing runs until it is attached to a view.
    ///
    /// - Parameters:
    ///   - title: The menu's title. "Debug" when the app gives none.
    ///   - startsForCustomers: With `true` the second lock is off, and you take it on that anyone who has the app,
    ///     from the App Store, another marketplace or the web, can open this menu and use what is in it.
    ///   - extensions: What opens the menu and what it shows, in the order it shows them.
    public convenience init(
        title: LocalizedStringResource? = nil,
        startsForCustomers: Bool = false,
        @DebugExtensionBuilder _ extensions: () -> [any DebugExtension],
    ) {
        self.init(title: title, lock: SecondLock(startsForCustomers: startsForCustomers), extensions)
    }

    init(
        title: LocalizedStringResource?,
        lock: SecondLock,
        switches: Switches = .shared,
        @DebugExtensionBuilder _ extensions: () -> [any DebugExtension],
    ) {
        self.title = title ?? Words.title
        self.lock = lock
        self.switches = switches
        self.extensions = extensions()
    }

    /// Opens the menu over whatever is up: a screen, a sheet, a cover or an alert.
    ///
    /// Does nothing while a menu is already up, before the view the menu is attached to is on screen, and in a
    /// customer's install, unless the menu was made with `startsForCustomers: true`. Called while the package doesn't
    /// know yet which install this is, the menu opens when the answer is that it may.
    public func open() {
        switch lock.isOpen {
        case true?:
            guard presented == nil, !isOpening, let present else { return }
            isOpening = true
            defer { isOpening = false }
            extensions.forEach { $0.menuWillOpen() }
            presented = present(self)
            // No menu came up: nothing may be left believing that it is open.
            if presented == nil {
                extensions.forEach { $0.menuDidClose() }
            }
        case false?:
            return
        case nil:
            // Before the menu is attached nothing has started, and there is nothing to keep.
            guard isAttached else { return }
            wantsOpen = true
            lock.ask()
        }
    }

    /// Whether ``open()``, called now, would put the menu up: asked of a shake before it is known to open one.
    var wouldOpen: Bool {
        lock.isOpen == true && presented == nil && canPresent?() == true
    }

    /// Closes the menu, and then runs `then`: for an action that rebuilds the app's screens, or leaves them.
    ///
    /// ```swift
    /// menu.close { appState.startOver() }
    /// ```
    ///
    /// A question or a sheet of a row's that is still closing finishes first, and so does the menu's own sheet. If
    /// iOS gives no word of the first within two seconds, the menu closes all the same. With no menu up, `then` runs
    /// before this returns. It is kept by the menu, not by the row that asked, so it runs though the row is gone by
    /// then. An ``ActionRow`` whose action asked for the close shows nothing of that run at the next opening, unless
    /// it ended in a failure or in a file.
    ///
    /// A text field or another first responder that the menu took the focus from has it back before `then` runs, so
    /// `then` may give it to another, or take it away.
    public func close(then: (@MainActor () -> Void)? = nil) {
        wantsOpen = false
        ActionRun.current?.askedToClose = true // also where the person has closed the menu already
        guard let presented else {
            then?()
            return
        }
        if let then {
            whenClosed.append(then)
        }
        (presented as? any MenuOnScreen)?.close()
    }

    /// Puts the app's own modifiers around the whole menu, not only its tint: its fonts, its styles, what its own
    /// views read from the environment.
    ///
    /// ```swift
    /// static let menu = Shadowfax { … }
    ///     .around { $0.fontDesign(.rounded) }
    /// ```
    ///
    /// - Parameter modify: Given the menu, returns it with the app's modifiers on. A second call replaces the first.
    @discardableResult
    public func around(_ modify: @escaping @MainActor (AnyView) -> any View) -> Shadowfax {
        // `any View`, not `some View`: with that, a call in a property's first value, where an app writes it, warns
        // that the conformance may be isolated (seen with Swift 6.4).
        surround = { modify($0).erased }
        return self
    }

    /// Starts, the first time the menu is attached: once the second lock is open, each extension starts watching.
    func attach() {
        guard !isAttached else { return }
        isAttached = true
        lock.start { [weak self] in
            guard let self else { return }
            // Before the extensions, so that one finds its switch as it was left.
            switches.open()
            for one in extensions {
                one.attach(to: self)
            }
            if wantsOpen {
                wantsOpen = false
                open()
            }
        }
    }

    /// The menu is up, and on its way off the screen.
    var isLeaving: Bool {
        (presented as? any MenuOnScreen)?.isLeaving == true
    }

    /// The menu has left the screen.
    func closed() {
        presented = nil
        runs.menuClosed()
        extensions.forEach { $0.menuDidClose() }
        let waiting = whenClosed
        whenClosed = []
        for then in waiting {
            then()
        }
    }
}

private extension View {
    /// As ``DebugExtension/erasedRows`` does it, for an `any View`.
    var erased: AnyView {
        AnyView(self)
    }
}

/// What holds an open menu on the screen, and can take it off.
@MainActor
protocol MenuOnScreen: AnyObject {
    func close()
    /// Asked to close, or being put away by the person.
    var isLeaving: Bool { get }
}
