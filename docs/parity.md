# Parity

What an app with a menu of its own needs before it can drop it, and what shows that each is there. The tap tests press the sample app's controls in a simulator (`mise run taps`), and are in [`Samples/TrailLog/Taps/`](../Samples/TrailLog/Taps/). The other tests run on macOS (`mise run test`).

## The menu (V1.6)

Its taps are in `ParityTaps.swift`.

| What an app needs | How it gets it | What shows it |
| --- | --- | --- |
| Slow animations: sheets and pushes, in every window, kept across launches | `SlowAnimations()`, from `ShadowfaxDiagnostics`. A fifth of their speed | Taps `testKeptSwitchesLastAcrossALaunch` and `testOneResetPutsKeptSwitchesBack`: every window's speed, the menu's own too. Test `SlowAnimationsTests`. **Not slowed**, as measured on an iOS 27.2 simulator: a view moved by `withAnimation`. That was one kind of animation in one test (`testHowFarSlowAnimationsHoldsBackAnAnimationOfTheAppsOwn`), not all of SwiftUI. Whatever is drawn frame by frame is to be expected to keep its speed too, which was not measured. No test times a sheet or a push: the taps read the speed that was set |
| Build and device: version, build, iPhone model, iOS, and a Copy row with the app's own lines | `BuildInfo { [ … ] }` | Tap `testBuildAndDeviceIsCopiedSaysSoAndTheAppsOwnLookReachesTheRows`. Test `BuildInfoTests` |
| "Copied" for a moment after a copy, to VoiceOver too | `BuildInfo`'s Copy row | The same tap, for the words on the row. That VoiceOver says them was not heard: the row posts an announcement |
| The menu opens at launch by an argument | `LaunchArgument()` | Tap `testALowMenuScrollsAndItsGrabberMakesItTaller`, which starts that way. Test `LaunchArgumentTests` |
| The menu closes, and then the app starts its screens over | `menu.close { … }` | Tap `testTheMenuClosesAndThenTheAppStartsItsScreensOver`, from a question and from a sheet. Test `CloseTests`, with no menu up too |
| A shake held off on one screen, but not under what lies over it | `Shake(unless: { … })` | Tap `testAShakeIsHeldOffOnAScreenButNotUnderWhatLiesOverIt`: a sheet, a cover and an alert |
| A switch kept across launches, which a screen follows while it is up | `KeptSwitch` | Taps `testAScreenFollowsAKeptSwitchWhileItIsUp` and `testKeptSwitchesLastAcrossALaunch`. Test `KeptSwitchTests` |
| One reset of all the menu keeps, with a place for the app's own steps | `ResetEverything { … }`, or `Shadowfax.resetKept()` | Taps `testOneResetPutsKeptSwitchesBack`, with slow animations, and `testOneResetPutsAnAppsOwnSwitchBack`, with a `KeptSwitch` of the app's. Test `KeptSwitchTests`, for the order |
| The app's own modifiers around the whole menu | `.around { … }` | Tap `testBuildAndDeviceIsCopiedSaysSoAndTheAppsOwnLookReachesTheRows`: a value of the app's reaches a row |
| Row texts from the app's String Catalog, right to left, the app's identifiers as they are | Nothing to do: the rows are the app's own views | Tap `testTheMenuSpeaksTheAppsLanguageRightToLeft`, in Hebrew |
| A short menu rests low with no heights from the app | Nothing to do: four rows or fewer, at a text size that is not an accessibility one, come up at half the screen and can be dragged to full. The rows are counted, not measured | Taps in `ShortMenuTaps.swift`: the sheet's top edge at every frame of its coming up. Tests `RowsHeightsTests` and `MenuRowsOnceTests` |
| Scrolling a low menu scrolls it, and only its grabber makes it taller | `.sheet(heights:)` | Tap `testALowMenuScrollsAndItsGrabberMakesItTaller` |

What a tester sees of it is in the sample's second menu, "Trail tools": twelve sections, opened by the button with the tools, or by launching Trail Log with `-openDebugMenu YES`.

## Long actions (V1.8)

A test is in `Tests/`, on macOS. A tap is in `ActionTaps.swift` or `MendTaps.swift`.

| What | Shown by |
| --- | --- |
| Asks first, with words that are true then | tap `testAnActionEndsDoneOrFailedAndAsksWhatIsTrueThen` |
| A question with a message, and one put away that runs nothing | tap `testAnActionGoesOnWhileTheMenuIsClosedAndTheScreenIsHeldOn` |
| Shows its progress | tap `testALongActionShowsItsProgressIsStoppedAndEndsInAFile`; test `an action is running with the progress it says, then done` |
| Can be stopped | the same tap; test `pressing Stop cancels the task, and nothing is asked or said of an error after it` |
| Goes on when the menu is closed, or the row is scrolled away, and the row shows it again | tap `testAnActionGoesOnWhileTheMenuIsClosedAndTheScreenIsHeldOn` |
| A second start while it runs does nothing | test `a second start while a run is going does nothing` |
| Nothing of the package's is left once it has ended | test `when an action has ended, nothing of it is held` |
| The screen doesn't lock while it runs, and the setting is then as before, or off if the app turned it off meanwhile | tests `the screen is held on from start to ending, and is then as before` (done, failed, stopped, finished after Stop), `a setting the app turns off during a run stays off`, `with two at once, it is held until the last one ends`, `a plain action leaves the setting alone`; the same tap reads the setting |
| Done | tap `testAnActionEndsDoneOrFailedAndAsksWhatIsTrueThen` |
| Done, with a list of what is missing | tap `testALongActionShowsItsProgressIsStoppedAndEndsInAFile`, the export of the tracks |
| Failed, with the reason and "Try again" | tap `testAnActionEndsDoneOrFailedAndAsksWhatIsTrueThen` |
| For each error the app decides the words and what follows, the menu closing and the screens rebuilt | tap `testAnErrorOfTheAppsChoosingClosesTheMenuAndTheScreensAreRebuilt`; test `an error that closes the menu waits for it, is said, and then what follows runs` |
| An ending is said when the menu is gone: every one of a long action, only a failure of a plain one | tap `testAnEndingIsSaidOverTheAppWhenTheMenuIsGone`; test `with the menu gone, a long action says every ending and a plain one only a failure` |
| An ending that comes while its row is scrolled away, more than half under the title bar or under a pushed screen is said when the menu closes, as with the menu gone, unless the row is scrolled back into sight first | taps `testAnEndingOfARowOutOfSightIsSaidWhenTheMenuCloses`, `testAnEndingOnAPushedScreenIsSaidOnlyFromUnderItsBar`, `testAnEndingOnALowMenuIsSaidOnlyFromUnderItsBar`, `testAnEndingUnderTheBarIsSaidWhenTheSheetIsPulledDown`; tests `an ending no row had on the screen is said when the menu closes, and once`, `an ending that comes while the row is gone is not seen until it is back`, `an ending is seen by where the list lies when it comes, and a row scrolled into it`, `a row is read while half of it, or of the space, is in sight` |
| An ending seen in the menu is gone at the next opening | tap `testAnEndingIsSaidOverTheAppWhenTheMenuIsGone`; test `an ending the row showed is gone at the next opening, and one it didn't stays` |
| The app ended in the middle: the row says so at the next opening, once, and at a later launch if it wasn't shown | tap `testAnAppEndedInTheMiddleIsSaidAtTheNextOpening`; tests `a run the app was ended in the middle of says so, once`, `what no row has shown is said again at the next launch`, `what was left is read before another run is written` |
| Ends in a file for the share sheet, over the menu and with the menu gone | taps `testALongActionShowsItsProgressIsStoppedAndEndsInAFile`, `testAnEndingIsSaidOverTheAppWhenTheMenuIsGone` |
| Share on a file that is gone says so, on the row and over the app | tap `testShareOnAFileThatIsGoneSaysSoOnTheRowAndOverTheApp`; test `share on a file that is gone says so, and one that only can't be shown changes nothing` |
| The share sheet from outside the menu, and asked for while the app isn't in front | tap `testAFileIsSharedFromOutsideTheMenu` |
| The app is told when there is nothing to show the sheet from | tap `testAFileIsSharedFromOutsideTheMenu` (a file that isn't there); test `with nothing to show it from, it says so and removes nothing`. No test takes every scene from the app: that is by reading only |
| A file is removed only when the app says so, and only when iOS says that the sharing has ended, else it stays | tap `testAFileIsSharedFromOutsideTheMenu`; tests `a sheet that leaves with no end told takes the window and leaves the file`, `once the sheet closes, the file is removed only when the app says so`, `a shared file is removed only when the app says so` |
| The same for a file finished after Stop, and never a folder | tests `a file finished after Stop is removed only when the app says so`, `a folder is never removed` |
