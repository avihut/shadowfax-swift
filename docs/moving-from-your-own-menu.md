# Moving from your own debug menu

Your rows are SwiftUI views, so most of them move as they are. This page says what replaces the rest, and an order in which your app works after every step. Start with the [quick start](../README.md#quick-start).

## What replaces what

**Listed** means in `Shadowfax { … }`, beside `Rows`, not inside it. These are not views.

| In your menu | With Shadowfax | Where it goes |
| --- | --- | --- |
| Your own shake handling | `Shake()` | Listed |
| A shake that stays quiet on one screen | `Shake(unless: { TripMap.isOnScreen })`. Not for a screen that is itself a sheet or a cover | Listed |
| A launch argument that opens it, for UI tests | `LaunchArgument("-showDebugMenu")`, with your argument's name (with none it is `-openDebugMenu`). Launch with `-showDebugMenu YES`: iOS reads arguments in pairs, so a bare name takes the next one for its own. Add the `YES` if you launched without it | Listed |
| "Reset everything" | `ResetEverything { … }`. It asks first, in [words you can replace](keeping-it-out.md#words-of-your-own), and puts back every `KeptSwitch`. Your own keys and closing the menu are for your steps | Listed |
| Version, build and device, with a copy button | `BuildInfo()`, from `ShadowfaxDiagnostics`. It copies version, build, iPhone model and iOS, a line each, then your own, as in `BuildInfo { ["Branch: main"] }` | Listed |
| Slow animations | `SlowAnimations()`, from `ShadowfaxDiagnostics` | Listed |
| The menu's list, its sections and screens | Your sections and `NavigationLink`s | In `Rows { … }` |
| A toggle, a picker, a stepper, a text field | The same SwiftUI view | In `Rows { … }` |
| A button that shows running, done or failed, with a question if you like | `ActionRow`, and its `ask:` | In `Rows { … }` |
| A long job with a progress bar, Stop and a file to share | `ActionRow` whose action is handed `progress` and returns `.done(file:)`. The screen does not lock meanwhile, and the finished row has a Share button until the menu closes on it, and with `removingAfterwards: true` only until iOS says that the sharing has ended, when the file is removed. Where iOS never says so, the file stays | In `Rows { … }` |
| Your own words for an error, or an error that closes the menu | `ActionRow`'s `onError:`, which returns an `ActionFailure` | In `Rows { … }` |
| A slider that shows its value | `SliderRow` | In `Rows { … }` |
| A value that a long press copies | `.copies(_:)` on the row | In `Rows { … }` |
| A switch kept across launches | `KeptSwitch("map.grid")`. It keeps a yes or no, nothing else | A `static let` of yours |
| The sheet's detents, and an app that stays live behind it | `.sheet(heights: [.medium, .large], liveBehindLowest: true)` | After the braces |
| Fonts, styles and environment values for the whole menu | `.around { $0.fontDesign(.rounded) }`. Your tint is used already | After the braces |
| The menu's title | `Shadowfax(title: "Tools") { … }` | Before the braces |
| A button, a settings row or a long press that opens the menu | The same control, calling `TestTools.menu.open()` | Your app |
| Closing the menu, then rebuilding your screens | `TestTools.menu.close { … }` | Your code |
| A share sheet from outside the menu | `TestTools.menu.share(file)` | Your code |
| Translated rows, right to left, identifiers for UI tests | Nothing to do for your own rows: they are your own views. The package’s controls have [identifiers of their own](#what-behaves-differently) | |

There is nothing ready-made for a kept choice or number (keep it where you keep it now), a log viewer, or running one action from a launch argument or a link.

For `ShadowfaxDiagnostics`, [add its product](keeping-it-out.md#2-one-target-linked-per-configuration) and `import ShadowfaxDiagnostics`.

## A whole file

The menu of an app that had its own, and what the app writes around it.

```swift
#if TEST_TOOLS
import Shadowfax
import ShadowfaxDiagnostics
import SwiftUI

@MainActor
enum TestTools {
    /// The app sets it where it attaches the menu, below.
    static var startOver: () -> Void = {}

    static let menu: Shadowfax = Shadowfax {     // the type is written out, since a step below names `menu`
        Shake()
        LaunchArgument("-showDebugMenu")
        Rows { TripRows() }
        ResetEverything {
            UserDefaults.standard.removeObject(forKey: "debug.zoom")        // your own keys
            menu.close { startOver() }
        }
        BuildInfo()
    }
}

private struct TripRows: View {
    @Environment(TripStore.self) private var store
    @AppStorage("debug.zoom") private var zoom = 1.0

    var body: some View {
        SliderRow("Zoom", value: $zoom, in: 1 ... 4, step: 0.5, id: "menu.zoom") { $0.formatted() }
        // An `id` names the row for UI tests and tells its runs apart. Make it unique in the menu, and keep it
        // across releases: a run that the app was ended in the middle of is found by it.
        ActionRow("Export trips", id: "menu.export") { progress in
            var lines: [String] = []
            for (done, trip) in store.trips.enumerated() {
                try Task.checkCancellation()                    // Stop only cancels the task: look for it here,
                try await Task.sleep(for: .milliseconds(300))   // unless your slow work does so itself
                lines.append(trip.name)
                progress.update(done + 1, of: store.trips.count)
            }
            let file = URL.temporaryDirectory.appending(path: "trips.csv")
            try lines.joined(separator: "\n").write(to: file, atomically: true, encoding: .utf8)
            return .done(file: file, removingAfterwards: true)   // only for a file made for this once: removed when iOS says the sharing has ended, else it stays
        }
        // When it throws, the row says the error's `localizedDescription` (make your errors `LocalizedError`), with
        // "Try again". `onError:` is only for other words or to close the menu: `ActionFailure("Your words.", closesMenu: true)`.
        ActionRow("Upload trips", id: "menu.upload") {
            try await store.upload()
        }
        Section {                                // a destructive row stands in a section of its own
            ActionRow(
                "Load sample trips", id: "menu.load", role: .destructive,
                ask: { .init("Replace your trips?", confirm: "Replace") }
            ) {
                store.loadSamples()
            }
        }
    }
}
#endif
```

The reset's steps run outside any view, so they have no environment. What they need from your `App`, hand over where you attach the menu:

```swift
ContentView()
    .id(generation)          // `@State private var generation = 0`: raise it, and the screens are made anew
#if TEST_TOOLS
    .debugMenu(TestTools.menu)
    .onAppear {
        TestTools.startOver = {
            store.reset()
            generation += 1
        }
    }
#endif
    .environment(store)
```

## The order

1. **Add the package beside your menu.** Follow the quick start, but list no `Shake()` yet. Then give your old menu one more button:

   ```swift
   #if TEST_TOOLS
   Button("New menu") { TestTools.menu.open() }
   #endif
   ```

2. **Move one section at a time** into `Rows { … }`, and take it out of the old menu. A row that closed your menu now calls `TestTools.menu.close()`.
3. **Swap in the ready rows** where you like, one at a time.
4. **Move the ways in** when the old menu is empty: list `Shake()` and `LaunchArgument`, point your own buttons at `TestTools.menu.open()`, and take your own handling out.
5. **Delete the old menu** and the "New menu" button. Archive your store build and [check it](keeping-it-out.md#the-check).

## Behind your flag

Your store build does not have the package, so every line that names something of it sits behind your flag. That includes a screen of your app that reads a `KeptSwitch`. It is often simpler to hand such a screen a plain value of your own where you attach the menu, as [Trail Log](../Samples/TrailLog/Sources/Menu/TrailLogMenu.swift) does with `showsTripMarkers`.

## What behaves differently

**Rows**

- A row sees the environment that is set **outside** `.debugMenu`. So write `.debugMenu` first, then `.environment(…)`.
- A `KeptSwitch` starts off. What your old switch had stored is not read.
- A destructive row needs a `Section` of its own to stand clear of the one above.
- The app's name heads the loose rows of each `Rows`. Use one `Rows`, or give your sections headings.

**Actions**

- Closing the menu does not cancel an `ActionRow`'s action. Only Stop does.
- With the menu closed, a long action says over the app how it ended, and a short one only says a failure. An ending that came while its row was scrolled away, more than half under the title bar or under a pushed screen is said the same way when the menu closes, unless the row was scrolled back into sight.
- An action that ends in `menu.close { … }` leaves no check mark, if the action calls it itself, not from a callback or a `Task.detached`.
- Share on a file that is gone says so.

**The menu**

- With no heights given, a menu of four rows or fewer comes up at half the screen and can be dragged to full. A longer one comes up full, and so does every menu at an accessibility text size. “Report an issue”, which `Reports()` of `ShadowfaxReports` adds, is a row too: a menu of four rows then comes up full, unless your app names its heights.
- The sheet has its own close button, so a "Done" button of yours is not moved.
- With several windows, as on an iPad, it opens in the one that was attached or updated last, not the one in front.
- Your UI tests find the package’s own controls by these identifiers: `menu.close`; for an `ActionRow` with the id `menu.export`, that id, and it with `.confirm`, `.stop`, `.progress`, `.share` or `.retry` after it; over the app, `menu.export.alert.ok` and `menu.export.alert.share`; `<id>.value` for the value a `SliderRow` shows; `menu.slowAnimations`; of `BuildInfo`, `menu.build.version`, `.number`, `.model` and `.system` for its four values, and `menu.build.copy`; `menu.reset` and `menu.reset.confirm` for the row of `ResetEverything`; and `menu.copy` for the item a long press on a `.copies(_:)` row offers.
