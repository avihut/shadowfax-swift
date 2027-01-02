// For the tap tests: what has the focus under the menu, a text field or a first responder that hears a shake by
// itself. An app that adds Shadowfax writes none of this.
#if TRAIL_LOG_MENU
    import SwiftUI
    import UIKit

    /// The text field over the trips. Its focus is bound as an app binds its own, so that what the menu gives back is
    /// a field that SwiftUI keeps the focus of.
    struct TapsField: View {
        @State private var text = ""
        @FocusState private var isTyping: Bool

        var body: some View {
            TextField("Note", text: $text)
                .focused($isTyping)
                .textFieldStyle(.roundedBorder)
                .frame(width: 200)
                .padding()
                .accessibilityIdentifier("trips.field")
        }
    }

    /// What the taps of the focus ask for by a launch argument, each nothing without it.
    struct TapsFocusCorner: View {
        var body: some View {
            VStack(alignment: .leading) {
                if TapsHearing.asked != nil {
                    TapsHearing()
                        .frame(width: 160, height: 44)
                        .sheet(isPresented: Bindable(TapsAppSheet.shared).isUp) {
                            Button("Done") { TapsAppSheet.shared.isUp = false }
                                .accessibilityIdentifier("appSheet.done")
                        }
                }
                // A UIKit field that clears itself as editing begins.
                if UserDefaults.standard.bool(forKey: "TrailLogClears") {
                    TapsClearingField().frame(width: 200, height: 44)
                }
                if TapsShare.isAsked {
                    TapsShareCheck()
                }
            }
            .padding()
        }
    }

    /// A sheet of the app's own, which a row of the menu puts up without closing the menu.
    @Observable
    @MainActor
    final class TapsAppSheet {
        static let shared = TapsAppSheet()
        var isUp = false
    }

    private struct TapsClearingField: UIViewRepresentable {
        func makeUIView(context _: Context) -> UITextField {
            let field = UITextField()
            field.clearsOnBeginEditing = true
            field.borderStyle = .roundedRect
            field.accessibilityIdentifier = "trips.clearing"
            // With something that hears it, Return puts the keyboard away.
            field.addAction(UIAction { _ in }, for: .editingDidEndOnExit)
            return field
        }

        func updateUIView(_: UITextField, context _: Context) {}
    }

    /// `-TrailLogHears view` puts over the trips a view that a tap makes first responder, and that says how many
    /// shakes it has heard. With `-TrailLogHears controller` a view controller does the same, and holds a bar at the
    /// foot of the screen while it is first responder, as a chat does.
    struct TapsHearing: UIViewControllerRepresentable {
        static var asked: String? {
            UserDefaults.standard.string(forKey: "TrailLogHears")
        }

        func makeUIViewController(context _: Context) -> UIViewController {
            Self.asked == "controller" ? TapsEarController() : TapsViewController()
        }

        func updateUIViewController(_: UIViewController, context _: Context) {}
    }

    /// A button that says how many shakes have been heard. It is a first responder when the app makes it one.
    final class TapsEar: UIButton {
        /// The one on screen, for a row of the menu that gives it the focus.
        weak static var current: TapsEar?
        private var heard = 0

        static func make(_ tapped: @escaping @MainActor () -> Void) -> TapsEar {
            let ear = TapsEar(type: .system)
            ear.setTitle("Heard 0", for: .normal)
            ear.accessibilityIdentifier = "trips.ear"
            ear.addAction(UIAction { _ in tapped() }, for: .primaryActionTriggered)
            return ear
        }

        override var canBecomeFirstResponder: Bool {
            true
        }

        func count() {
            heard += 1
            setTitle("Heard \(heard)", for: .normal)
        }

        override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
            if motion == .motionShake {
                count()
            }
            super.motionEnded(motion, with: event) // on to the window, where the menu's own trigger is
        }
    }

    /// The view is the first responder, and its controller only holds it.
    private final class TapsViewController: UIViewController {
        override func loadView() {
            let ear = TapsEar.make { TapsEar.current?.becomeFirstResponder() }
            TapsEar.current = ear
            view = ear
        }
    }

    /// The controller is the first responder, and its view only says what it has heard.
    private final class TapsEarController: UIViewController {
        private lazy var ear = TapsEar.make { [weak self] in self?.becomeFirstResponder() }
        private let bar: UILabel = {
            let bar = UILabel(frame: CGRect(x: 0, y: 0, width: 0, height: 44))
            bar.text = "The bar"
            bar.textAlignment = .center
            bar.backgroundColor = .secondarySystemBackground
            bar.accessibilityIdentifier = "trips.bar"
            return bar
        }()

        override var canBecomeFirstResponder: Bool {
            true
        }

        override var inputAccessoryView: UIView? {
            bar
        }

        override func loadView() {
            view = ear
        }

        override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
            if motion == .motionShake {
                ear.count()
            }
            super.motionEnded(motion, with: event)
        }
    }
#endif
