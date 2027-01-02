# Shadowfax: ground rules, architecture and design

This is the spec the build follows. It was settled on 30 December 2026, before anything was built. The screens are beside it in [`screens/`](screens/), and [`README.md`](README.md) says how to read them. The tasks are in [`../plan.md`](../plan.md).

## In short

A package that an app adds to its test builds. It opens a menu the way the app chooses, shows what the app and its extensions put there, and lets a tester send a report with a picture, state and logs to wherever the developer wants it. A store build holds none of it.

It stands on three things: **full extensibility** for the developer, **diagnostics** that are there when wanted and absent when not, and **reports from test users**. One rule comes before all three: an app can keep the package and its code out of what goes to the App Store, whichever way it builds and distributes.

Where a rule or a table says “not proven yet” or “not checked yet”, it means that. The task that needs the answer finds it out and says what it found. The sample app in the drawings and the sketches is called Trail Log.

## Ground rules

The first ten rules are the owner’s. The ten after them make the first ten hold in practice.

**The owner’s rules**

1. **No architecture is forced on the app.** A separate test app beside the store app is one way to use the package, not a requirement.
2. **An app can keep the package and its code out of App Store builds, safely.** This is the most important rule. It holds for a second app, for debug builds of the same app, for builds put on a connected phone, for builds handed out through other services, and for compiling single capabilities out.
3. **Three tenets:** full developer extensibility, integrated diagnostics, and reports of issues and feedback from test users.
4. **The app chooses how the menu opens:** a shake, a button, or something that happens in the app, such as a crash, an exception or an odd state found at run time.
5. **Ready-made diagnostics are used as needed, or left out completely.**
6. **A report bundles everything:** screenshots, state, logs. It reaches a developer.
7. **Where a report goes can be anything:** an email, an API, a third-party system.
8. **Secure and safe, as far as the platform allows.** A developer is never forced to leak what the platform itself wouldn’t have forced them to leak. Where it can, the package goes further.
9. **Feedback in the store app is the app’s own matter.** It may be something an app builds for itself, and it doesn’t become a complicated carve-out of this package.
10. **iPhone first.** An Android counterpart follows, with its own variations and capabilities.

**What makes them hold**

11. **Everything is an extension.** A trigger, a row, a diagnostic, an item in a report and a destination are all extensions. The ready-made ones use the same public interface as an app’s own, with no private door.
12. **Linked but not started, it does nothing.** No code runs when the app loads. The package never asks “is this a debug build?”: the app decides where it exists.
13. **Its absence can be checked.** The package comes with a check that reads a built app and fails if any of the package is in it.
14. **A second lock.** In a customer's install, from the App Store, another marketplace or the web, the package refuses to start unless the app says otherwise.
15. **Nothing runs while the menu is closed,** unless an extension the app added needs to, and then it says so.
16. **Nothing leaves the device unseen.** Every part of a report is in the composer, where the reporter sees it and can remove it before sending. There are no silent sends and no usage tracking.
17. **No secret has to be compiled into the app.** The package works without one, and an app that wants its testers to type nothing may provide a key itself.
18. **An app carries only what it uses.** The parts are separate products. The core depends on nothing outside Apple’s own frameworks.
19. **It looks and reads like the app.** System controls, the app’s tint, language and direction. Every word the package shows can be replaced, and every control has a stable identifier for UI tests.
20. **It is simple to adopt.** An app adds one package, writes one file and adds one line. An app with a debug menu of its own can move onto it without losing anything that menu does.

## Keeping it out of the store build

An app keeps the package out by not linking it there. The package’s part is to make that easy, to do nothing when it isn’t started, and to supply the check that proves the result.

**What the package does**

- **It never decides by itself where it exists.** It has no test for “debug build”. A test build can be a release build, as every TestFlight build is.
- **Linked but not started, it does nothing.** No code runs when the app loads, and no system behaviour changes until the app starts it.
- **It comes with a check.** A command reads a built app or an archive and fails if it finds anything of the package. An app runs it on every store build, so “none of it” is proven each time and not assumed.
- **A second lock.** If it is linked into a customer's install by mistake, it refuses to start.

**Three ways an app can do it**

| Way | How | What the store build holds | Fits |
| --- | --- | --- | --- |
| A second app target | Only the test target links the package | Nothing | A test app with its own name and id. The plainest setup in Xcode |
| One target, linked per configuration | The package is linked only in the test configurations, and the app’s code that uses it sits behind the app’s own flag | Nothing | One app with test and store configurations |
| Linked everywhere, used behind a flag | The app’s flag removes every use, and the linker drops what it can | Unused leftovers, which the check lists | A quick start, or a build that never goes near the store |

How a build reaches a phone makes no difference: a cable, TestFlight or another service. The package looks at none of that. Only the second lock looks, and only to tell a customer’s install from a tester’s.

**Single capabilities.** The parts are separate products, so a build can hold the menu without reporting, or leave the diagnostics out, by not linking that part.

**Proven on a sample app.** The package's sample app is set up all three ways, and the check reads its finished builds at every change. The store builds of the first two ways hold nothing of the package. The third leaves much of the menu behind, unused, so it isn't for a build that goes to the store. The shake needs care: the usual way to catch one takes effect merely by being linked. The package therefore installs its shake hook at run time, and only when the app asks for that trigger.

**What the second lock decides.** It asks one question: is this a customer’s install? The App Store, another marketplace and the web are. A debug build, the simulator, a TestFlight build, and a release build installed by cable or through another service are not, and there it starts. No answer counts as a customer’s. Scyther, the one iPhone tool read that switches itself off in the store, decides by three signs: not a debug build, not the simulator, no TestFlight receipt. Its pages don’t say what a release build installed another way counts as. The package tells them apart by three things in turn: the simulator, a provisioning profile in the app that lists devices or is for all of an organisation’s, and the system’s `AppDistributor`. Proven so far is what the package does with each answer, by tests, and that it starts in the simulator. What a real install answers is not proven: no signed build was made, and installs by cable, ad hoc, enterprise, TestFlight, the App Store, another marketplace and the web are all untried. [`second-lock.md`](../second-lock.md) has the table, and what would prove each row.

**What other tools’ guides say.** FLEX tells apps that take it as a Swift package to exclude its built file, `FLEX.o`, from the Release configuration. Bugsee’s docs warn that Swift Package Manager can’t make a dependency depend on the build configuration. DBDebugToolkit describes the first way: two targets, one of them for the App Store. So with Swift packages the exclusion is the app’s own work in Xcode, and the sample apps have to show it done. For the check, the guide of Hyperion for iOS gives the method: open the finished app and list what it links.

## Architecture

The app picks its triggers, extensions and destinations in one place, and the package runs what happens between them. Everything the package ships is built on the same interface an app’s own extension uses.

How the parts fit, all of it linked into test builds only:

- **Triggers:** a shake, a button, a screenshot, a crash, an odd state. The app picks. A trigger opens the menu or starts a report.
- **Menu:** one sheet over whatever is up. It draws every extension’s rows, in the app’s own style.
- **Report:** collects the parts, shows them all in the composer, then sends. It keeps what couldn’t be sent.
- **Extensions:** the ready-made ones, each optional (build and device, logs, crashes, slow animations), and the app’s own (actions, switches, live values, sample data, whole screens). They give rows and screens to the menu, and parts to a report.
- **Destinations:** the share sheet, email, an API, a service. The app picks. A report is delivered to one.

A trigger opens the menu or starts a report, extensions feed both, and a report leaves through a destination. Triggers and destinations are extensions too. Rule 2 sets the limit around all of it.

**What an extension can do.** Four things, in any mix:

1. Show rows or whole screens in the menu.
2. Open the menu, or start a report, when something happens.
3. Add items to a report.
4. Deliver a report.

A shake is an extension that does only the second. A log reader does the first and the third. A crash catcher does the first three. An app’s sample data does only the first.

**An extension is told when the menu opens and when it closes.** Two public requirements of `DebugExtension`, both empty by default:

- `menuWillOpen()`: just before the menu comes up, on the main actor, with the app still as it was: before the keyboard is put away and before the menu’s window exists. The menu waits for it, so it has to be short.
- `menuDidClose()`: the menu has left the screen, before what `close(then:)` was given runs.

They are called in pairs. If no menu comes up after all (no window to open over, one is up already), neither is called, or both are: no extension may be left believing that the menu is open.

**The parts, as products an app links**

| Product | Holds | Leave it out and |
| --- | --- | --- |
| Core | The menu, the triggers, and the interface for the four things an extension can do | Nothing works: it is the one required part |
| Reports | Collecting, the composer, the outbox, and the destinations that need nothing else: share sheet, email, a plain web address | There is no reporting. The menu and the diagnostics still work |
| Diagnostics | The ready-made extensions: build and device, logs, crashes, slow animations | The menu holds the app’s own extensions only |
| One small product per outside system | A destination for GitHub issues, and others later. A log browser built on Pulse | That system isn’t there |

Core depends on Apple’s frameworks only. Reports and Diagnostics depend on Core and not on each other: a diagnostic hands its items to a report through Core’s interface, so it works with or without Reports.

## What an app writes

One file that lists the extensions, and one line where the app starts. These sketches show the shape, not the final spelling.

**The smallest use.** The file sits whole behind a flag of the app’s own, under any name:

```swift
#if TEST_TOOLS
import Shadowfax
import SwiftUI

@MainActor
enum TestTools {
    static let menu = Shadowfax {
        Shake()                                  // how it opens
        Rows {                                   // what it shows: any SwiftUI rows
            Button("Load sample data") { Samples.load() }
        }
    }
}
#endif
```

```swift
RootView()
#if TEST_TOOLS
    .debugMenu(TestTools.menu)
#endif
```

**A fuller one.** The order of the list is the order in the menu:

```swift
static let menu = Shadowfax {
    // How it opens
    Shake(unless: { TripMap.isOnScreen })        // where a shake belongs to the app
    AfterScreenshot()                            // offers a report after a screenshot
    Crashes()                                    // offers a report at the launch after a crash

    // What it shows and does
    Reports()                                    // "Report an issue": the composer, then send
    GitHubIssues(repository: "…", key: .enteredOnDevice)   // where reports go
    MapTuning()                                  // the app's own, below
    Logs()                                       // the app's own Apple log, read when asked for
    SlowAnimations()
    BuildInfo()
    ResetEverything { await trips.startOver() }  // the menu's switches, then the app's own steps
}
.sheet(heights: [.points(320), .medium, .large], liveBehindLowest: true)
```

**Where the key comes from** is one argument. The tester pastes it once, or the app provides it and the tester types nothing:

```swift
GitHubIssues(repository: "…", key: .enteredOnDevice)                  // pasted once, kept in the keychain
GitHubIssues(repository: "…", key: .provided { AppSecrets.reports })  // the app's own: built in, or from its sign-in
```

**An extension of the app’s own.** Live sliders in the menu, and their values in every report:

```swift
struct MapTuning: DebugExtension {
    @Bindable var values = MapValues.shared

    var rows: some View {
        Section("The map") {
            Slider(value: $values.smoothing, in: 1...30)
            Toggle("Show the raw points", isOn: $values.rawPoints)
            Button("Back to the app's values") { values = .app }
        }
    }

    func collect(into report: inout ReportDraft) {
        report.add("Map", ["smoothing": values.smoothing, "raw points": values.rawPoints])
    }
}
```

**Ready rows,** where SwiftUI has none of its own. A switch, a screen or a section is plain SwiftUI:

```swift
ActionRow("Export trips", id: "menu.export", ask: { .init("Export \(trips.count) trips?", confirm: "Export") }) {
    try await trips.export()                 // shows running, done, or the error's own words
}
SliderRow("Smoothing", value: $values.smoothing, in: 1...30, step: 1, id: "menu.smoothing") { "\(Int($0))°" }
LabeledContent("Build", value: build)
    .copies(build)                           // a long press copies it
```

**A long action** is the same row with an action that is handed its progress. It shows a bar and Stop, goes on when the menu is closed, and says how it ended:

```swift
ActionRow("Export all data", id: "menu.exportAll", onError: { error in
    error is Outdated ? ActionFailure("Your data was rebuilt.", closesMenu: true, then: rebuild) : nil
}) { progress in
    for (done, trip) in trips.enumerated() {
        try Task.checkCancellation()                               // Stop
        try await archive.add(trip)
        progress.update(done + 1, of: trips.count, "\(done + 1) of \(trips.count) trips")
    }
    return .done(file: archive.url, removingAfterwards: true)      // or .done, or .done(missing: ["…"])
}

TestTools.menu.share(file, removingAfterwards: false)              // the share sheet, from outside the menu
```

**From anywhere in the app,** again behind the flag: open the menu, or raise an issue when the app finds something wrong.

```swift
.onLongPressGesture { TestTools.menu.open() }

TestTools.menu.report("The trip's distance doesn't add up", attaching: trip.summary)
```

**In the report from the start, or only offered.** An extension says which for each thing it has. What is only offered goes in when the reporter taps it in the composer:

```swift
func collect(into report: inout ReportDraft) {
    report.add("Map", ["smoothing": values.smoothing, "raw points": values.rawPoints])  // in every report
    report.offer("Network traffic since this launch") { try Traffic.export() }           // made and added on a tap
}
```

**A destination of the app’s own** is one function:

```swift
struct TeamInbox: DebugExtension {
    func deliver(_ report: Report) async throws {
        // post report.archive to the team's own server
    }
}
```

The app writes no base class, no app delegate code and no window subclass, and changes nothing in its screens. Version 1 attaches to a SwiftUI view. A UIKit app gets one call instead of the modifier, after version 1.

## Triggers

A trigger is anything that opens the menu or starts a report. The app lists the ones it wants. With none listed, only the app’s own code opens it.

| Trigger | What sets it off | Leads to | What it costs while the menu is closed |
| --- | --- | --- | --- |
| Shake | The phone is shaken | The menu | Nothing: it waits for the system’s own shake event |
| A button or a gesture | Whatever the app wires: a row in Settings, a long press on a title | The menu | Nothing |
| After a screenshot | The tester takes a screenshot | “Report this?” | Nothing: it waits for one system notice |
| After a crash | The app starts again after it crashed | “The app closed unexpectedly. Report it?”, with Apple’s crash record | Nothing: it looks once at launch |
| A raised issue | The app’s code finds an odd state, or catches an error, and says so | “Report it?”, with what the app attached | Nothing |
| A launch argument or a link | A UI test or an agent starts the app with it | The menu. From a link, or one action in it: after version 1 | Nothing |

**What holds for every trigger**

- **It can be held off where it doesn’t belong.** An app may use the shake for something of its own on one screen. There the shake trigger stands down, and a long press can open the menu instead.
- **The menu opens once,** over whatever is up: a sheet, an alert, a full-screen cover. A second trigger never stacks a second menu.
- **The screen is captured the moment a trigger fires,** before anything of the package is drawn, so the picture shows the app.
- **With the app live behind a low menu, it takes the picture again when “Report an issue” is pressed.** There the person goes on using the app with the menu up, and a picture from the opening would show a state that is long gone. The menu has a window of its own, so the app’s windows can be drawn without it, and it need not close first. It goes by the setting (`liveBehindLowest`), not by the height at that moment: they may have used it low and then pulled it up.
- **`menu.report(…)` from code takes it at the call,** before anything of ours is drawn.
- **A trigger that offers a report asks first.** It never sends by itself.

An uncaught exception ends the app, so it arrives as “after a crash” with the exception’s name in the record. Not checked yet: how soon after a crash iOS hands its record to a TestFlight build.

**The screenshot trigger belongs to test builds.** Shake and Gleap warn that Apple may reject a store app that uses it, and Luciq recommends it for internal and beta builds only. If the Reports part ever goes into a store build, the app leaves this trigger out there.

## Extensions and the menu

The menu is a plain list in the app’s own style. Each extension adds its sections to it, in the order the app listed them.

**A row can be anything SwiftUI can draw.** An extension’s rows are ordinary views, so there is no fixed set of row kinds to outgrow. For the common cases the package has ready rows:

- an action, with an optional question before it and a result after it. An action that takes a while shows its progress, can be stopped, and can end in a file for the share sheet. Examples: “Full reset”, “Load sample data”
- a switch, a slider or a picker tied to a value of the app’s: “Slow animations”, “Smoothing”
- a line of information that a long press copies: “Build 412”
- a row that opens a screen of the extension’s own: a log reader, a list of crashes

**How the menu behaves**

- **One sheet, at heights the app picks.** At a low height the app behind it can stay live, so a slider’s effect shows at once. Scrolling a low menu scrolls it, and only its grabber makes it taller. With no heights from the app, a menu of four rows or fewer comes up at half the screen and can be dragged to full. A longer one comes up full, and so does every menu at an accessibility text size.
- **It closes safely before an action rebuilds the app’s screens.**
- **The app’s language and direction.** In an app that reads right to left, so does the menu. The package’s own words are few, and each can be replaced.
- **Every control has a stable identifier,** made from its extension’s and its row’s names, so UI tests and agents can press it.
- **Values an extension keeps across launches** are in one small file of the package’s own. One call puts them all back. So does the ready-made row “Reset everything”, which then runs the app’s own steps.

The drawings of the menu and of the report screens are in [`screens/`](screens/), with their empty and worst cases.

## Diagnostics

Each ready-made diagnostic is an extension the app adds by name, and one it doesn’t add costs nothing. An app that wants none leaves the Diagnostics product out, and their code is gone too.

| Diagnostic | In the menu | In a report | Runs while the menu is closed | When |
| --- | --- | --- | --- | --- |
| Build and device | Version, build, kind of install, iPhone model, iOS, language, text size | The same lines | No | First version |
| Logs | A reader for the app’s own Apple log, with search and levels | The last lines, trimmed by the app’s rules | No: it reads the system’s log when asked | First version |
| Crashes | A list of past crashes | Apple’s record of the crash being reported | No: it looks once at launch | First version |
| Slow animations | A switch. Sheets and pushes go at a fifth of their speed | Whether it is on | No | First version |
| Appearance | Dark or light, text size and direction, for this app only | What is overridden | No | Later |
| Trail | The last screens and events the app noted, kept on disk so they survive a crash | The same | Only when the app notes something | Later |
| Network | A list of requests, built on Pulse | The last requests | Yes, while switched on | Later, when an app needs it |
| Storage | Saved settings, files and the database, to browse | Never by itself | No | Later, if at all: it is the widest door to private data |

**Logs need no change in an app that writes to Apple’s log.** The reader takes the app’s own lines from there. The system hands an app only the lines of its current run, so the lines before a crash aren’t there afterwards. The Trail is the answer to that, when it is wanted.

**An app’s own diagnostics are extensions like any other.** The counts and states an app cares about become parts its own extensions add to a report.

## Reporting

A report is put together on the phone, shown whole to the person sending it, and only then handed to the destination the app set.

A report’s path. Nothing leaves the phone before the reporter has seen it:

1. **A trigger fires.** The screen is captured first, so the picture shows the app and not the menu.
2. **Collect.** Each extension adds its parts: state, logs, files. The app’s rules trim them first.
3. **The composer.** The reporter writes, marks or blacks out the picture, adds, and removes what they don’t want to send.
4. **Send.** Only what is still in the composer goes, to the destination the app set.
5. **If sending fails,** the report waits in the outbox on the phone, locked with the phone and kept out of backups, until it is sent again or deleted.

The composer is the gate. A report that fails to send waits in the outbox until the reporter sends it again.

**What a report holds**

- The reporter’s words, typed or dictated, and whether it is an issue or feedback.
- A picture of the screen as it was when the trigger fired. The reporter can mark the spot, black out a part, or remove the picture.
- What the reporter added: more screenshots taken on the spot, photos and videos from the library, a voice note, files.
- What each extension put in from the start: the build and device lines, the app’s own state, the last log lines, the crash record. And what an extension only offered, once the reporter tapped it.
- What set it off: a shake, a screenshot, a crash, or the issue the app raised.

**One format for every destination.** A report is a folder with one file that lists everything in it, a short text summary, and the attachments, packed as one archive. An email, an API and an issue tracker all receive the same thing, and Android’s reports will have the same form. An agent can read one without the app.

**The composer works like writing an email.** The reporter attaches as many files and pictures as they want, and sees everything that will go. It is not a small form with a list of checkboxes. It fills nearly the whole screen and shows the report itself: the words, the pictures as pictures, and every other part with its content readable in place. Each part opens in full and has its own button that removes it. What isn’t in the composer isn’t sent.

**Adding to a report.** A bar at the bottom of the composer adds another screenshot, taken on the spot while the composer steps aside and the app is live; a photo or a video from the library, through the system’s picker, which needs no permission; a voice note; a file; and what the app offers. The app decides for each thing whether it is in the report from the start or only offered. Anything can be added from code.

**Speaking instead of typing.** Dictation turns speech into the report’s words on the phone. A voice note is recorded on the phone and becomes a part that can be played and removed, with its text when the phone can make one. Both need the app to state why it uses the microphone, so both are absent in an app that doesn’t. Recording the screen from inside the app is left out for now: a video comes from the library.

**Destinations**

| Destination | How it sends | What it needs | When |
| --- | --- | --- | --- |
| Share sheet | The system’s sheet: AirDrop, Mail, Notes, Files | Nothing | First version |
| Email | The system’s mail screen, to an address the app set, with the archive attached | A mail account on the phone | First version |
| A web address | One upload to an address the app set: the developer’s own server | The address, and a header if the server wants one | First version |
| GitHub issues | An issue in a repository, with the pictures stored beside it | A key that reaches that repository: pasted on the phone once, or provided by the app | First version |
| Any other system | An extension with one function: deliver this report | Up to its author | Anyone, any time |

With more than one destination listed, the reporter picks, and the app can name the default.

**Email on a phone with no mail account.** The system’s mail screen can’t open there. Aardvark, which reports by email, loses the attachments on such a phone. Proposed: the email destination then hands the same report to the share sheet and says why.

**When sending fails,** the report stays in an outbox on the phone, and the menu says so. The reporter sends it again, shares it another way, or deletes it. Nothing retries in the background.

**TestFlight’s own feedback** can’t be sent from inside an app, since Apple offers no way. Apple does let a developer read it from App Store Connect, so a separate tool could file it in the same place. That tool is outside this package.

Not checked yet: whether a picture stored in a repository shows inside the issue on github.com.

**A key that reaches a repository.** For issues with pictures, the key needs two rights there: to open issues, and to write files for the pictures. A key that can write files can also push a branch. Before the GitHub destination is built, the safeguards an app should set up are settled and written into the guide: a branch rule that keeps the main branch closed to that key, and no automated build that starts from a branch it pushes. Not confirmed yet: that GitHub offers no way to attach a picture to an issue without the right to write files.

If that key ships inside the test build, so that testers type nothing, everyone who receives the build holds it, and the safeguards count for every copy. The key then comes from an ignored local file at build time and never from the repository.

## Security and safety

The package asks for nothing the platform doesn’t ask for, and it puts the person sending a report in charge of what leaves the phone.

**What the package never does**

- **Send anything without the reporter’s tap.** No background uploads and no usage tracking. It calls no server of its own, because there is none.
- **Need a key, a token or a password compiled into the app.** An app may put one there by its own choice, knowing that anyone who holds the build can read it out.
- **Use private Apple interfaces, or ask for a permission of its own.** It adds no line to the app’s privacy prompts.
- **Weaken the app’s network rules.** It sends over HTTPS only.
- **Put an id of the device or the person in a report.** The iPhone model and the iOS version go. The device’s name and ids don’t.
- **Change system behaviour behind the app’s back.** The three changes it makes are the shake hook, only when the app lists the shake trigger; shake to undo, off for as long as the system handles a shake that opens the menu; and a screen that stays on while a long action the person started runs.

**What it gives a developer to do it right**

- **Where a key comes from is the app’s choice.** A destination asks for its key when a report is sent, and there are three sources. The tester pastes it once, and it stays in that phone’s keychain. Or the app provides it, from its own sign-in or from the build itself, and the tester types nothing. Or no key is on the phone at all: the report goes to the developer’s own server, which holds the key to the outside system. A key that ships inside a build should reach as little as possible, one repository and only what a report needs, because everyone who receives the build holds it.
- **Trimming rules.** The app says what is never collected, per extension and per screen: no picture on these screens, these log lines out, these fields masked. The rules run before the composer opens.
- **Stored reports are protected.** The outbox is locked by the system while the phone is locked, kept out of backups, iCloud’s included, and emptied after a successful send.
- **Nothing to declare.** The package uses none of the system interfaces Apple asks a reason for, so an app that adds it changes nothing in its own privacy manifest. The gate checks it.

**The extra mile** (proposed, each optional)

- **A scrubber for logs** masks what looks like a key, a token or an email address before the composer opens.
- **Blacking out by name.** The app names the parts of a screen that hold private figures, and the picture arrives with them covered. Not tried yet: whether the system gives those parts’ positions reliably.
- **A sealed archive.** The report is encrypted to the developer’s public key, so a mail server or a share target in between can’t read it.
- **Setup by QR code,** so nobody types a long key on a phone.

**An app’s stricter rules fit inside this.** An app that must keep private figures out of a report has its own extension add counts and states only. The reporter sees the picture and can black it out or drop it, and the outbox stays out of backups.

## Test builds and the store

The package is made for test builds, and feedback in the store app stays the app’s own work. Nothing in the package is shaped for store use, and nothing has to be carved out of it to keep that true.

**Why it doesn’t serve both.** A tester’s report carries logs, state and a crash record, on the tester’s own say. The same thing from a customer needs consent wording, a line in the privacy policy, answers for App Review, a support process and a look that matches the app. Building that in would bend every part of the package.

**What an app can still do for its store build**

1. **Build its own feedback,** as rule 9 says.
2. **Send to the same place.** The app’s own feedback can post to the server or tracker that test reports go to, in the same report format, which is plain and documented.
3. **Link the Reports product alone.** The report flow works without the menu and the diagnostics, because the parts are separate anyway. The app opens the second lock for that one part, `Shadowfax(startsForCustomers: true) { … }`, and takes the responsibility. The package builds nothing extra for it: no consent screens and no styling beyond the app’s tint and words. The check then takes a list of the parts a store build may hold.

The third way costs the package nothing, since it follows from how the parts are cut.

## What similar tools have beyond the three tenets

Six additions go into the first version. They all serve reporting, or the way apps are tested. The rest waits for an app that needs it, or stays out.

| What | Who has it | In or out | Why |
| --- | --- | --- | --- |
| Marking and blacking out the picture | Shake, Luciq | First version | A mark on the picture says more than a paragraph, and the blackout serves rule 8 |
| “Report this?” after a screenshot | Shake, Luciq | First version | It is how TestFlight’s own feedback starts, so testers have the habit |
| A crash offered as a report at the next launch | [Beagle](https://github.com/pandulapeter/beagle), [DebugSwift](https://github.com/DebugSwift/DebugSwift), [Scyther](https://github.com/bstillitano/Scyther) | First version | The reports that matter most are the ones nobody was awake to write |
| An outbox for reports that couldn’t be sent | [ersel95/collie](https://github.com/ersel95/collie), which retries by itself | First version | A report written with no connection mustn’t be lost |
| Opening the menu from a launch argument. From a link, and running one action, come after version 1 | Some apps’ own menus | First version | Agents and UI tests can drive the app |
| Switches for the app’s own gated features | [Scyther](https://github.com/bstillitano/Scyther) | First version, as a ready row | Apps have their own gates. The package brings no flag system |
| Appearance: dark or light, text size, language and direction | [Scyther](https://github.com/bstillitano/Scyther) | Later | Apps are checked at large text and right to left |
| A trail of the last screens and events | [DebugSwift](https://github.com/DebugSwift/DebugSwift) marks taps on pictures | Later | It gives the steps before a crash, which the system’s log can’t |
| A screen recording | [Beagle](https://github.com/pandulapeter/beagle) | No | iOS asks permission each time, and the files are large |
| A network inspector | [Pulse](https://github.com/kean/Pulse), [DebugSwift](https://github.com/DebugSwift/DebugSwift), [Scyther](https://github.com/bstillitano/Scyther), [Beagle](https://github.com/pandulapeter/beagle) | Later, as a thin extension over Pulse | No app that uses it needs one yet |
| Browsers for saved settings, the keychain, files and databases | [DebugSwift](https://github.com/DebugSwift/DebugSwift), [Scyther](https://github.com/bstillitano/Scyther) | Later, if at all | The widest door to private data |
| Layout tools: a grid, view borders, touch marks, a ruler | [DebugSwift](https://github.com/DebugSwift/DebugSwift), [Scyther](https://github.com/bstillitano/Scyther), [Beagle](https://github.com/pandulapeter/beagle) | No, for now | Xcode has them, and no report needs them |
| A performance overlay: frames per second, memory, CPU | [DebugSwift](https://github.com/DebugSwift/DebugSwift), [Scyther](https://github.com/bstillitano/Scyther) | No, for now | It runs while the menu is closed |
| A stand-in product with the same interface that does nothing | [Beagle](https://github.com/pandulapeter/beagle) | No | The app’s flag around one file does that job, and a stand-in is a second thing to keep in step |
| A conversation with the tester, surveys, a web dashboard | Shake, Luciq | No | That is a service. A destination hands reports to a system that has it |
| A hidden way to open the menu in the store app | Common practice | No | It breaks rule 2 |

Read on 27 December 2026: the readmes of Beagle, DebugSwift, Scyther, [QAMenu](https://github.com/tschob/QAMenu) and Pulse, and the documentation of Shake and Luciq.

## Android

The Android counterpart shares the design and not the code. iPhone comes first, and nothing for Android is built until that work is asked for.

**Shared:** the ground rules, the one idea of an extension that can do four things, the words for things, and the report format. One inbox, one server and one reader then take reports from both.

| Matter | iPhone | Android |
| --- | --- | --- |
| Keeping it out of the store build | Not linking it, with the app’s code behind its own flag | Build types and flavours do this by design: a dependency for test builds only |
| The check | Reads the built app | Reads the built package |
| Shake | The system’s own shake event | No system event: the motion sensor, listened to while the app is in front |
| Other ways in | A button, a gesture, after a screenshot | The same, and a notification that stays up or a quick-settings tile |
| After a crash | Apple’s crash record at the next launch | Android’s record of why the app last ended |
| Logs | The app’s own lines from Apple’s log | The app’s own lines from the system log |
| The menu | A SwiftUI sheet | A Compose bottom sheet |
| Keys | The keychain | The keystore |

[Beagle](https://github.com/pandulapeter/beagle) already offers modules and bug reports on Android. Whether the counterpart is built on it or beside it is a decision for when Android work starts.

## The name

The package is called **Shadowfax**, and its mark is a silver horse at full gallop: [`../logo.svg`](../logo.svg). In code the name is what an app imports and what its file starts with: `import Shadowfax`, then `Shadowfax { Shake(); Reports(); … }`. Android uses the same name. It is open source from the start, under the MIT licence.
