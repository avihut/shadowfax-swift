#if canImport(UIKit)
    import UIKit

    /// The app's screen: the scene in front, and a picture of it.
    @MainActor
    enum AppScreen {
        // shortcut: with two scenes in front, or one on an outside display, any of them is taken, which can be another
        // than the menu's. The real thing keeps the scene the report was started from.

        /// The scene in front, or, with none in front, any the app has.
        static var scene: UIWindowScene? {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            let order: [UIScene.ActivationState] = [.foregroundActive, .foregroundInactive, .background]
            return order.lazy.compactMap { state in scenes.first { $0.activationState == state } }.first
        }

        /// The app's windows that are on the screen, lowest first: the package's own are not among them.
        private static func windows(of scene: UIWindowScene) -> [UIWindow] {
            scene.windows
                // The package's windows are told by their modules' names, the core's being out of reach from here.
                .filter { window in
                    let name = String(reflecting: type(of: window))
                    return !window.isHidden && !name.hasPrefix("Shadowfax.") && !name.hasPrefix("ShadowfaxReports.")
                }
                .sorted { $0.windowLevel < $1.windowLevel }
        }

        /// The window of the app's that the composer stands over: the one with the keyboard, unless that is a window
        /// of the package's, such as the one that says how an action ended.
        static func front(of scene: UIWindowScene) -> UIWindow? {
            let windows = windows(of: scene)
            return windows.first(where: \.isKeyWindow)
                ?? windows.first { $0.windowLevel == .normal }
                ?? windows.first
        }

        /// The app's windows as they are drawn now. Nil with no scene or no window.
        ///
        /// The picture it gives is nil where the drawing came out black all over and the screen isn't black: the
        /// composer then says that the part couldn't be made. That is looked at when the part is made, and not while
        /// the menu waits to open.
        static func picture() -> Picture? {
            guard let scene, !windows(of: scene).isEmpty else { return nil }
            let image = drawn(scene) { window in
                window.drawHierarchy(in: window.frame, afterScreenUpdates: false)
            }
            return {
                if let pixels = image.cgImage, isAllBlack(pixels), await !isBlack() {
                    return nil
                }
                return image.pngData()
            }
        }

        /// Whether the screen is black when its layers are drawn, the other way of drawing a window: an app whose
        /// screen is black keeps its picture.
        private static func isBlack() -> Bool {
            guard let scene else { return false }
            let image = drawn(scene) { window in
                guard let context = UIGraphicsGetCurrentContext() else { return }
                context.saveGState()
                context.translateBy(x: window.frame.minX, y: window.frame.minY)
                window.layer.render(in: context)
                context.restoreGState()
            }
            return image.cgImage.map(isAllBlack) ?? false
        }

        /// A picture of the screen's size, with each of the app's windows drawn into it by `draw`, lowest first.
        private static func drawn(_ scene: UIWindowScene, _ draw: (UIWindow) -> Void) -> UIImage {
            let windows = windows(of: scene)
            // Eight bits a colour: left to itself the renderer takes sixteen on a wide screen, twice the memory to fill
            // while the menu waits.
            let format = UIGraphicsImageRendererFormat(for: scene.traitCollection)
            // Not an opaque one: a see-through window over the app's, such as the keyboard's effects have, then draws
            // black over everything. It is filled black first instead, so that every pixel is opaque.
            format.opaque = false
            format.preferredRange = .standard
            let bounds = scene.screen.bounds
            return UIGraphicsImageRenderer(bounds: bounds, format: format).image { context in
                UIColor.black.setFill()
                context.fill(bounds)
                windows.forEach(draw)
            }
        }
    }
#endif
