# Plan

What gets built for Shadowfax, in what order, and what is done. The design is the spec: start from [`design/README.md`](design/README.md).

## How this file works

- A task is one line: an id, a box, what it delivers, where its design is, **You see:** what is new when it lands, and **Proof:** what the builder shows before it lands.
- **Every task ends in something you can run.** The sample app, Trail Log, is where each part first shows. A task that adds nothing you can see or do says why.
- A task is a few hours to a day of work for one builder. It is built on one branch named after its id, in its own daft worktree, and lands on `master` as one squash commit whose subject starts with the id.
- Every task lands as "How a change lands" in [`AGENTS.md`](../AGENTS.md) says: a pull request, checked on GitHub and reviewed before it is merged. A task marked **full** decides if the package is in a store build, what leaves the phone, or what the gate lets through: its tests are part of the task, and its reviewer reads every file it touches whole.
- Versions 1 and 2 are cut into tasks. The lead cuts each later version from its unlocks before the last task of the one before it lands, so the builders never wait.
- A builder may edit its own task's line (tick it, move it to "Done" with its pull request's number) and add its own lines to "Found while building" and "Back-fix". Nothing else in this file.
- The lead changes this plan by sending the coordinator the new text. It goes in by a pull request, like everything else.

## What you can do after each version

| After | You can |
| --- | --- |
| Version 1 | Shake the sample app and get its menu, run one command that proves a store build holds none of Shadowfax, and move an app that has a debug menu of its own onto the package |
| Version 2 | Write a report on the phone: your words or your voice, the marked picture, more screenshots, files and the log, and hand it to the share sheet as one archive |
| Version 3 | Send that report to an email address, a web address or a GitHub repository, find it in the outbox when sending failed, and be offered a report after a screenshot or a crash |
| Version 4 | Find both of the owner's apps' reports as issues in their own repositories, and point another developer at the guide |

## Unlocks

The tangible things you get, in order. Tasks hang under them.

**Version 1: a menu that is not in the store build, ready to adopt**

1. The package and its sample app build, check and test with one command each.
2. The sample app opens the menu on a shake and from its own code, with the app's own rows in it.
3. A store build holds none of it: three sample setups, and one check that reads the built app and fails when anything of Shadowfax is in it.
4. The second lock: linked but not started it does nothing, and it refuses to start in a customer's install unless the app says otherwise.
5. Rows that do things: actions that run, finish or fail, switches, sliders, values and screens of their own, down to the empty menu and the worst case.
6. Parity: everything the hand-made menus of the owner's two apps do today.
7. Simple to adopt: one package, one file, one line, from the README alone. The two apps start moving onto it here.

**Version 2: a report from the phone**

8. A report is one archive that anything can read: a list of what it holds, a summary in plain text and the parts.
9. "Report an issue" opens the composer: the words, every part shown as itself, where it goes, and Send.
10. The picture of the screen can be marked, and a part of it blacked out for good.
11. The reporter adds to the report: another screenshot on the spot, a photo or a video, a file, and what the app offers. Code can add anything.
12. The reporter speaks: dictation becomes the words, and a voice note becomes a part. Both stay on the phone.
13. The app's log, read when asked for, in the menu and in a report.

**Version 3: reports reach the developer**

14. Destinations: email, a web address, GitHub issues, and any extension with one function.
15. A key comes from where the app says: typed once on the phone, provided by the app, or none on the phone.
16. A report that couldn't be sent waits in the outbox, protected, and is sent again only when the reporter says so.
17. A report is offered after a screenshot, at the launch after a crash, and when the app's own code raises one.
18. The menu also opens by a link, and switches the app's own gated features.

**Version 4: everyone else**

19. The reports of the owner's two apps become issues in each app's own repository.
20. A guide: writing an extension, writing a destination, the report's format.
21. Version 1.0, tagged.

**After that**, and not planned here: the Android counterpart, a sealed (encrypted) archive, and more ready-made destinations. Feedback from customers in a store app stays the app's own work.

## Flow

What has to land before a task can start.

- V1.2 after V1.1
- V1.9 after V1.1, beside V1.2
- V1.3 after V1.2
- V1.4 after V1.3: it turns the check on the second lock
- V1.5 after V1.2, beside V1.3 and V1.4. It edits only `Sources/Shadowfax/Rows/` and the sample app's `Menu/` folder
- V1.6 after V1.4 and V1.5
- V1.8 after V1.5, beside V1.6. It edits only `Sources/Shadowfax/Actions/` and the sample app's export
- V1.7 after V1.6 and V1.8. When it lands the lead tells the two apps' leads to adopt
- V2.1 after V1.1. It is plain logic with tests on macOS, so it may start while version 1 is still being built
- V2.2 after V2.1, V1.3 and V1.5
- V2.3 and V2.4 after V2.2, side by side: `Picture/` and `Adding/`
- V2.5 after V2.4: both add to the composer's bar
- V2.6 after V2.2, beside V2.3 and V2.4: in `ShadowfaxDiagnostics`, which V1.6 creates

## Staffing

Accepted by the owner on 30 December 2026 ("It stands").

- The lead (the session the owner talks to) keeps the design, cuts the versions and answers for the owner when the owner is away.
- The coordinator starts builders, watches them, lands their branches and builds nothing itself. It runs on Opus.
- Builders are Claude on Sonnet, one per worktree. V1.1, V1.2 and V1.3 are built one at a time: they set the package's shape. After that at most three at once. GitHub runs the checks, so the shared Mac only carries what a builder runs while it works.
- The reviewer is a fresh Claude session on Opus that wrote none of the change and only reads. Its verdict is a comment on the pull request.
- Each task gets one Herdr space nested under "Shadowfax". The builder and the reviewer are tabs in it.
- Moving the owner's two apps onto Shadowfax starts when V1.7 has landed. Their own builders do it, when their own leads schedule it. Nobody from this project works in their repositories. What they stumble over comes back as Back-fix lines, before anything new.

## Version 1: a menu that is not in the store build, ready to adopt

**Version 1 ends** when V1.1 to V1.9 have landed, V1.7 last. The coordinator then writes "Version 1 is ready to play", with the command and three things to try. The lead tags it 0.1.0 and tells the two apps' leads to adopt it.

Moved to after version 1, and in no task yet:

- One call that starts the menu in a UIKit app, instead of the modifier.
- Opening the menu by a link, and running one action from a launch argument or a link.

## 0.1.1: after the tag 0.1.0

V1.10 and V1.11 are in Done. Nothing of theirs landed before the tag 0.1.0, and they didn't have to land before V2.2: whichever was ready first landed first. They go out as 0.1.1. V1.15 goes out as 0.1.2.

## Version 2: a report from the phone

- [ ] V2.3: **Marking the picture** (full: what is blacked out must be gone). A tap on a picture opens it: draw on it, black out a part, undo, and remove the picture. A blacked-out area is replaced in the picture itself, so nothing lies beneath it. Design: boards Picture, Picture-plain. **You see:** mark and cover a part of the screenshot before sending. **Proof:** a test that reads the saved picture's pixels under the covered area.
- [ ] V2.4: **Adding to a report.** The composer's bar: another screenshot taken on the spot while the report steps aside, a photo or a video from the library through the system's picker, a file, and what the app offers. An extension says for each thing whether it is attached from the start or only offered. Every part opens in full. Design: boards Add, Capture, Item-log, Item-build. **You see:** a second screenshot, a video and Trail Log's own offered parts in one report. **Proof:** each control pressed once, and no permission prompt for the library.
- [ ] V2.5: **Speaking.** Dictation turns speech into the report's words on the phone, and a voice note becomes a part that can be played and removed, with its text when the phone can make one. Both need the app to state why it uses the microphone, and both are absent when it doesn't. Design: boards Dictate, Voice. **You see:** dictate a report and add a voice note. **Proof:** run on a real iPhone or said plainly that it wasn't, since a simulator has no microphone worth trusting.
- [ ] V2.6: **The log.** `ShadowfaxDiagnostics` gains the app's own log, read when asked for and never before, with search and levels. It offers itself to a report, and so do V1.6's build lines and slow animations. The build lines gain the kind of install, the language and the text size, which the spec lists. Design: boards Logs, Logs-none, Logs-no-match, and the table in the spec. **You see:** Trail Log's log in the menu, and in a report. **Proof:** each control pressed once, and a test that no log is read while the screen is closed.

**Version 2 ends** when V2.1 to V2.6 have landed and a report written on your iPhone opens on your Mac.

On your iPhone then:

- VoiceOver in Hebrew: a line with a name or a size in it is read without anything odd.

The public release: a site of its own, the Swift Package Index, pictures in the README, announcements. The owner names the day.

## Version 3: reports reach the developer

Cut by the lead from unlocks 14 to 18 before version 2's last task lands. The safeguards for a key that ships inside a build are settled with the owner before the GitHub destination is cut (Decisions, D2).

## Version 4: everyone else

Cut by the lead from unlocks 19 to 21, with the leads of the two apps.

## Decisions for the owner

- D1: **The repository on GitHub.** Settled on 30 December 2026: created, and public from the start.
- D2: **A key inside a build.** Before the GitHub destination: which rights such a key may have, the branch rule that keeps `master` closed to it, and that no automated build starts from a branch it pushes. Since V1.9 every pull request starts a build. A branch that a key inside a build can push must not start one.
- D3: **A real iPhone.** The shake is proven: Trail Log ran on the owner's iPhone, with iOS 27.3, on 1 January 2027. Dictation and the voice note are only half proven in a simulator, and are version 2's.

## Back-fix

Findings of reviews that didn't block. Each is fixed in the production pass or when its file is next opened.

- V1.1, `daft.yml`: the list of gate files misses daft's per-hook files, such as `worktree-post-create.yml`, which replace the hook in `daft.yml` for a new worktree. It also misses `.github/`, for when there is a workflow, and `.gitmodules`.
- V1.1, `daft.yml`: a submodule entry that ignores its changes, and a file marked `assume-unchanged` or `skip-worktree`, can differ from the commit unseen. Use `--ignore-submodules=none`, and fail when `git ls-files -v` shows such a mark.
- V1.1, `mise.toml`: `sim` doesn't uninstall Trail Log first, as `AGENTS.md` asks before a run. `taps` does.
- V1.1, `tools/secrets.sh`: after a finding it reads the files one by one to name the right one, which took 26 to 73 seconds. A clean run takes 1 to 2.
- V2.1, `ReportArchiveTests.swift`: the search for names and ids looks only at an archive made on a Mac, so it would miss an id that code for iOS alone reads, or extended attributes that the iPhone's zipper keeps. Run the same search on an archive made in the simulator once V2.2 can make one.
- V2.1, `ReportArchiveTests.swift` and `Support.swift`: `files(under:)` lists files only, so an empty folder left behind by packing would pass. No test makes the zipping itself fail (only copying a part), and none cancels the task while it packs.
- V2.1, `tools/read-report`: each values file is limited in size but all of them together aren't, so a small made-up zip with many of them prints many megabytes. One limit for the whole report is enough.
- V2.1, `tools/read-report`: a file that is in the zip and not in the list isn't mentioned. One line saying what else is in the archive would show it.
- V1.2, `Shadowfax.swift:47`, `MenuWindow.swift:91`: only the sheet's own dismissal clears `presented`. An iPad window closed with the menu up leaves it set, and a menu kept in a `static let` then opens in no window until the app is started again. By reading, not tried.
- V1.2, `MenuWindow.swift:10`: with one menu attached in two scenes, a change in one, its light or dark too, is handed to the menu open in the other.
- V1.2, `MenuView.swift:17`: the rows are built twice, to see whether there are any and for the list, so a row with `@Query` likely fetches twice.
- V1.2, `TrailLogTaps.swift`: no test closes the menu by a swipe and opens it again.
- V1.2, `Shake.swift:46`: no test has a shake handler of the app's own. That it still hears the shake is by reading only.
- V1.2, `TrailLogTaps.swift`, `testNothingWakesTheAppWhileTheMenuIsClosed`: once its numbers have held for a few runs, the control can run with the menu attached. Then the run without a menu, `-TrailLogNoMenu` and the branch for it in `TrailLogMenu.swift` go, about 40 seconds a run.
- V1.2: no picture yet of the menu over an alert with the final code, nor of the empty menu in the dark.
- V2.1, `ReportValues.swift`: a `Double` held in an `NSNumber` is written with 16 digits, a Swift `Double` with 17, and an `NSDecimalNumber` with a point becomes a JSON number. The type's comment promises a little more.
- V2.1, `ReportDraftTests.swift`: the Swift `1` and `true` in the `NSNumber` test don't hold the type question in place. A `Decimal` and a `Double` with 17 digits would.
- V1.3, `tools/absent.sh:98`: for a binary of several architectures `nm` writes the file's path as a heading, which is searched as a symbol. An archive in a folder named for the package, with a watch app in it, would be reported.
- V1.3, `tools/absent.sh:100`: an app that isn't stripped holds the paths of its source folders, so the second way's debug store build would fail in a checkout whose folder is spelled `Shadowfax`.
- V1.3, `tools/absent.sh:8` and `:18`: nothing holds that every target of the package begins with `Shadowfax`, which the check relies on. A test over `Package.swift` would.
- V1.3, `tools/absent.sh:123`: a string table written as UTF-16 text is not read as words. The app's own table is still found by its name.
- V1.3, `docs/keeping-it-out.md:92`, due with V1.7: Xcode's dialog may ask for one target for each product, with no "None" for the store target. Not tried.
- V1.3, `AGENTS.md:52`, `Sources/ShadowfaxReports/ReportArchive.swift:117`: not every word of the package is in one file. A report's summary has English of its own, and what a report's files say stays English: a developer reads them (V1.14).
- V1.4, `tools/reasons.sh:52`: the second half of the `volumeAvailableCapacity` pattern can't match, since the SDK's symbol goes on with letters where it wants none. Reading the value without naming the key is missed. No test plants it.
- V1.4, `tools/absent.sh:100`: with `--may-hold` a part's name is read as letters only, so one with a digit or an underscore would count as the core's. No part has one. Say beside the products in `Package.swift` that names are letters only.
- V1.4, `Sources/Shadowfax/SecondLock.swift:66`: a call to the system that never comes back keeps its task, one more for each return to the front or `open()`, with no upper limit.
- V1.4, `Sources/Shadowfax/SecondLock.swift:146`: with two menus in one launch the log's last line can be untrue. They share one log and each line is written once, so a second menu's "Shut" line after the first's "Open" is never followed by another "Open". By reading, not run. With one menu the last line is always the true state.
- V1.8, `Actions/OverTheApp.swift:13`, in the production pass: any scene in front is taken. On an iPad with two windows, or with a scene of the app's on an external display, the sheet or the alert can come up in the other one.
- V1.8, `Actions/ActionRuns.swift:208` and `:290`, in the production pass: an iPad window closed with the menu up leaves `close` set, so later endings are not said over the app, and an error that closes the menu waits for good. A run whose ending no row has shown is then held for good too, by what would say it (`unsaid`, `:34`).
- V1.6, `MenuWindow.swift`, `isLeaving`, in the production pass: false for a moment at each end of a closing by the person, after the press on Close and before iOS begins, and after the sheet is gone and before `onDismiss`. A row drawn in one of those moments counts as seen: its ending is not said over the app and is gone at the next opening.
- V1.6, `tools/reasons.sh:66`, in the production pass: `boolForKey:` and its like belong to iCloud's key-value store too, so code that uses that one would be named as `UserDefaults`. A false alarm, never a miss.
- V1.7, `Rows/ActionRow.swift:198`: a row under a sheet of another row's counts as on the screen, since the sheet sets off no `onDisappear`. An ending that comes then, with the menu closed from that sheet, is not said, and the row is as usual at the next opening. It was so before V1.7.
- V1.7, `Shadowfax.swift:113`: a close that an action asks for from a callback, `DispatchQueue.main.async` too, or from a `Task.detached` isn't known as its own, so the row keeps its check mark at the next opening.
- V1.7, `Actions/ActionRuns.swift:166`: the id of a cut-off row that a later version of the app no longer has stays in `kept.json` for good. Harmless, unless the id comes back: its row then says that the app closed on it.
- V1.7, `Actions/ActionRuns.swift:123`: an ending with a URL that isn't a file's is told “The file is gone”. Only an app's mistake gets there.
- V1.7, `Shadowfax.swift:113`: in an app with two menus, an action of one that calls `close()` on the other, which isn't up, loses its check mark when its row is out of sight.
- V1.7, `MenuView.swift:60`: at half height a menu with rows is see-through with grey rows, and the empty one is solid light grey.
- V1.7, `Sheet.swift:54`: whether an inline `Picker`, which a list shows as several rows, is counted as one row isn't settled.
- V1.9, `tools/taps-record.sh:79`: where Trail Log has ended and XCTest gives up on it all the same, `record.txt` has its load lines only. One line that says the process is gone and no step has followed, without using up the one sample, would tell that apart from a recorder that saw nothing. Until then, a “Failed to terminate” with no line of the ask, while the log's count grows, means the app was most likely gone.
- V1.9, `tools/taps-record.sh:49`: `spindump` starts at 20 s and may take 60, and XCTest gives up at 60, so on a very slow Mac the app's `sample` can come too late. How `spindump` ends when its limit stops it isn't known: if that counts as success, `record.txt` names a `spindump.txt` that is empty or cut.
- V1.9, `Samples/TrailLog/Taps/ParityTaps.swift:67`: the Copy row says “Copied” for a moment only, so on a runner that stands still the look for it can come too late, and one more look can't bring the word back.
- V1.7, `Rows/WhenRead.swift`: SwiftUI keeps one state for all of a row's views, and an ending is judged as `endings` changes, by the running row's frame (seen in a log). So a failed row much taller than the running one, at the foot of the list and at the largest text, may count as read with less than half in sight. By reading, not tried.
- V1.7, `Rows/WhenRead.swift`: an `ActionRow` in a sheet that a menu row puts up is judged by the menu's place, so over a low menu a row high in that sheet counts as not read: its ending is said once too often.
- V1.7, `Rows/WhenRead.swift`: a row that comes back may be asked with its frame from before it went. A low menu, the row under the bar, a screen pushed, the sheet pulled up, the action fails, back: the ending may count as read under the bar. By reading, not tried.
- V1.7, `tools/device.sh:78` and `:79`: an ECID written in hex, an id cut over two lines, and the prefix with spaces or dashes for its dots would stay in `.build/device.log`, which isn't for sharing. No line of Xcode's is known to hold one.
- V1.7, `tools/reasons.sh:75`: with Xcode 26.6 `mise run reasons` stops with "can't read" for `ShadowfaxReports.o`, so it can't be run there. It stops and doesn't pass, and the gate runs it with 27.3.
- V1.7, `tools/device.sh:48`: when the second list fails with no name asked for, it ends with "found no connected iPhone: plug it in". Nothing is built, but that isn't the reason.
- V1.12, `tools/taps.sh`: a folder of crash reports that can't be searched looks the same as one with no match.
- V1.12, `tools/taps.sh`, `judge_reports`: if a crash report can't be copied into the results, the run is red and never says that Trail Log crashed. Say it first, then copy.
- V1.12, `tools/taps.sh`, `no_crash`: an old crash report of Trail Log's on a developer's Mac ends every failed run there with no second try, since a failed run's diagnostics gather reports of any age. GitHub's Macs start clean.
- V1.11, `Samples/TrailLog/Taps/TrailLogTaps.swift`: the window test counts only the classes whose name begins with `Shadowfax`, so a plain `UIWindow` that the package made one day would pass. Stricter: every class on the screen before and after, less `UITextEffectsWindow` by its name.
- V1.11, `Sources/Shadowfax/MenuWindow.swift`, `MenuWindow.init?`: it asks again what `openingPlace` has just asked. Handed the scene, it would not need to fail at all.
- V1.14, `Samples/TrailLog/Sources/Localizable.xcstrings`: the Hebrew of rows that only test builds have ("Height correction", "Send the trips") goes into Trail Log's store builds too. They are the app's own words and no trace of the package, but an app may copy the pattern.
- V1.13: when the rule on who makes a tag `X.Y.Z` is set, `release.yml`'s comment and the two lines of this plan that say there is none change with it, and they say too that a branch pushed to this repository runs its own workflows with the rights they ask for.
- V2.2, `AppScreen.swift`: the second drawing looks at the screen as it is when the part is made, not as it was at the picture. An app that was black then and isn't now is told that a true picture couldn't be made.
- V2.2, `AppScreen.swift`: a screen drawn by Metal or video alone may be black both ways, and a black picture is then kept and shown as a whole one. Untried.
- V2.2, `AppScreen.swift`: on an iPad in Split View or a resized window the picture is the screen's size, black outside the app's window. Untried.
- V2.2, `AppScreen.swift`: with two scenes in front, or one on an outside display, the picture and the composer can come from another scene than the menu's.
- V2.2, `ReportWindow.swift`: an iPad window closed with the composer up leaves `current` set, so no report can be started until the app starts anew. Untried.
- V2.2, `ComposerView.swift`: the ✕ drops what was written without asking, though a swipe is held off for that. The spec is silent.
- V2.2: “Copy” counts as sent, and Done then deletes the zip. Whether a paste after that still gives the file is untried.
- V2.2, `docs/design/spec.md`: it has neither `shownAs:` nor the answer of `menu.report(…)`.
- V2.2: no guide tells an app how to add `Reports()`.
- V2.2, `ReportAssembly.swift`: a picture that is cut short is shown as far as it draws, which may be nothing, and is sent whole. The system calls it complete.

## Found while building

Gaps and questions builders met. Each builder adds its own lines, in its pull request.

- V1.1: a new worktree trusts the mise configuration of whatever branch it holds. That is fine while every branch is ours and its gate files are read before landing. Look at it again before a stranger's branch is opened with daft.
- V1.1: the gate before a merge is a tripwire and not a sandbox. `build` and `test` run the branch's own code, which could also rewrite the note the last job compares with. Merging a commit id taken before the gate would close that.
- V1.9: a pull request is checked by its own copy of the workflow and of the gate's files, so the coordinator reads those before every push.
- V1.9: a passing tap test throws its pictures away unless it attaches them with `lifetime = .keepAlways`. Without that, the run on GitHub has none to show.
- V1.9: macOS's bash exits 0 when `set -u` stops a script that has an `EXIT` trap. `tools/secrets.sh` and `tools/ids.sh` have one; neither reads an unset variable today.
- V1.9: the comment at the top of `daft.yml`, which stayed as it was, still says the coordinator lands a task with `daft merge`. That is now only the way back.
- V2.1: a picture or a video from a person's library can hold where and when it was taken, and the archive sends a file as it is. V2.4, which brings them in, takes that out or says that it goes.
- V2.1: the list in the archive carries the iPhone model, the iOS version and the date outside any part, so the reporter can't remove them. The composer (V2.2) should say that they go.
- V2.1: the list names no app and no version. They come only with the build lines (V1.6, V2.6). If every report should say them, the format can gain the field.
- V2.1: an offered part has only a title. The Add board shows a smaller line and a size before it is made, and `offer` has no place for either (V2.4).
- V2.1: an extension can add text, named values or a file, not bytes it holds in memory. A file it writes for a report is its own to delete: the package deletes only its copy.
- V2.1: the closure `offer` takes runs on the main actor. `collect(into:)` (V2.2) should be on the main actor too, so that an extension's closure can use the extension's own properties.
- V2.1: a report that the app is ended in the middle of stays in the temporary folder until iOS empties it. The outbox's task can sweep it.
- V1.2: an app with its own type called `Shake` or `Rows` writes `Shadowfax::Shake`, which needs Swift 6.3 (Xcode 26.4). On an older Xcode a scoped import and a typealias still name the app's type, so it has to rename its own. For V1.7's guide.
- V1.2: with several scenes, as on an iPad, the menu opens in the scene attached or updated last, not the one in front.
- V1.2: `mise run build` does not compile the tap tests, so a mistake in them shows first in the tap run. `xcodebuild build-for-testing` finds it without a simulator.
- V1.2: a shake while a text field is being edited opens the menu and brings up iOS's "Undo Typing" question too. The question is still there after the menu closes, and the typed text stays. The package left shake-to-undo alone, since turning it off would change the app. Seen on a real iPhone with iOS 27.3 too. V1.11 has mended it: the question is off for a shake that opens the menu.
- V1.2: the menu's rows get the app's environment by a copy of all of it, which Apple does not describe as a supported use. SwiftUI runs a view again only for the keys it has read, so the copy is taken in a `transformEnvironment`, which is run on every change. A macOS test holds that. It is the first place to look after a new iOS.
- V1.3: no target of the package can have resources. A build that links it by its object file, as the second way does, gets no resource bundle, in its test builds neither. So the package's translations are in the code (V1.14), and an app replaces any of them in its `Shadowfax.xcstrings`. A part that needs a picture or a file of its own meets the same.
- V1.3: linked everywhere (the third way), the store app keeps the package's Objective-C classes and all they reach, its words included: Trail Log's Release for iPhone is about 88 KB larger than without the package. The second lock (V1.4) is what keeps that code from starting.
- V1.3: the check can't tell unused leftovers from a package in use, so the third way is never "absent". For Trail Log, `mise run absent` also looks that the sample's own menu is not in the store app.
- V1.3: the check reads an `.app` or an `.xcarchive`, not an `.ipa`, and a zip inside an app as it is.
- V1.3: the second way rests on how Xcode names a package's object file, `Shadowfax.o`. If a new Xcode changes that, the test builds stop linking. Each further product an app takes this way has a line of its own, untried while there is one product.
- V1.3: the clicks for Xcode's window in `docs/keeping-it-out.md` were not tried there, and the check has read no app but Trail Log and the tests' own. V1.7's fresh agent is the first to do either.
- V1.3: `mise run absent` runs on GitHub and is not in `daft.yml`'s gate before a merge, which stays the way back.
- V1.4: no install that the second lock refuses was tried, and no simulator or cable install can show it refusing: both are tester's installs by design. A debug build by cable was tried on a real iPhone, and opens. `docs/second-lock.md` marks each kind of install.
- V1.4, before version 1 ends: what `AppDistributor.current` answers in a TestFlight build, how long it takes and whether it needs the network is not known. If it fails there, testers have no menu. Try it before an app moves over.
- V1.4, for V1.6: `UserDefaults` is on Apple's required-reason list, so the gate now refuses it, `@AppStorage` too. A switch and slow animations kept across launches need another place, such as a file of the package's own.
- V1.4, for V3: file dates are on the list too. An outbox that sorts or ages its reports has to keep the date inside them.
- V1.4, for V1.6: in a TestFlight build the package starts a moment after the launch, when the system has answered. An open at launch has to be asked for after the menu is attached: before that, `open()` still does nothing.
- V1.4: on Mac Catalyst and visionOS the package has no way to tell the install, so it stays shut there unless the app starts it for customers.
- V1.4: `mise run reasons` runs on GitHub, in the `absent` job, and is not in `daft.yml`'s gate before a merge.
- V1.4: the sample's third setup is not seen in a simulator. Its store configuration never starts the package, by the app's flag, which `absent` reads from the built app. The lock's own refusal shows only in tests.
- V1.5: a row that destroys something keeps its gap only by being in a `Section` of its own. Rows go into the list as the app wrote them, so the package can't part two of them. For V1.7's guide.
- V1.5: closing the menu, or anything else that takes an `ActionRow` away, cancels its task, and how it ended is not kept. V1.8, whose endings are said with the menu gone, has to keep a long action outside the row.
- V1.5: the app's name heads the loose rows of each `Rows`, so a menu that lists two shows it twice. An extension of the app's own has the headings it writes.
- V1.5: the rows are made four times now: `MenuView` makes them twice, and to know whether they begin with a heading `Rows` looks at them once more in each. A row with `@Query` likely fetches as often (with V1.2's line under Back-fix).
- V1.8: a menu the app makes anew, as when it rebuilds the view that holds the menu in `@State`, has no runs. A run of the old one goes on and its ending is said over the app, but no row of the new one shows it. For V1.7's guide: keep the menu in a `static let`.
- V1.8: a row on a screen of the app's own, in no menu, shares its run with the other such rows of its id. It keeps nothing on the phone, since only an open menu has asked the second lock, and it says no ending over the app.
- V1.8: two menus with a row of one id keep a run each, but the note on the phone has ids only: after the app was ended in the middle, the first of the two rows to be shown says it.
- V1.8: a file handed over with `removingAfterwards: true` and never shared stays in the temporary folder until iOS empties it, once its ending is gone from the row.
- V1.8: an action goes on in the background only as long as iOS lets the app run: the package asks for no background task. It holds off the screen's lock, and nothing keeps the person in the app.
- V1.8: nothing in a test takes every scene from the app, so that `share` says false with none to show the sheet from is by reading only.
- V1.6: `KeptSwitch` keeps a yes or no. A choice or a number that an app wants kept has no ready-made way.
- V1.6: `Shake(unless:)` can't hold the shake off on a screen that is itself a sheet or a cover: whatever is presented over the app's root counts as lying over the screen.
- V1.6: slow animations slows what goes by a window layer's speed, such as sheets and pushes. A view moved by `withAnimation` keeps its speed (iOS 27.2, simulator, one kind of animation in one test). Whatever is drawn frame by frame is to be expected to keep its speed too, which was not measured. V1.7's guide says so. Slowing SwiftUI's own animations is for after version 1, only if the owner asks for it.
- V1.6: an app's own UI tests get slow while slow animations is on: XCTest waits up to a minute for the animations to end, before and after nearly each step. V1.7's guide says so.
- V1.7: until the tag 0.1.0, the README and `docs/keeping-it-out.md` each have a line that says to take the branch `master`. The two lines can go once the tag is there.
- V1.7: with slow animations on, XCTest waits a minute at each step only in the run of the app that flipped the switch. A tap test flips it, relaunches, and then presses.
- V1.7: an action is known to have asked for the close by a task-local, so one that asks from a callback or a `Task.detached` leaves its row's check mark. V1.7's guide can say to ask from the action itself.
- V1.7: a `static let menu = Shadowfax { … }` whose rows or steps name `menu` does not compile ("circular reference"): the type has to be written out. The pages write it. The examples in the doc comments of `Sources/` don't.
- V1.7: neither fresh agent clicked through Xcode's window: one added the package with XcodeGen, one edited the project file by hand. The clicks on the two pages are still untried.
- V1.9: the tap jobs' false reds have a recorder (`tools/taps-record.sh`). In the job's `taps-<part>-<attempt>` artifact: `record.txt`, every 10 s the Mac's age, load and five busiest processes, and once Trail Log has been asked to end for 20 s, `sample.txt` of it and `spindump.txt` of the Mac; a sample slows the app a little.
- V1.7: `GeometryProxy.bounds(of: .scrollView)` is nil inside a `List` (iOS 27.2, simulator), so a row can't ask for the list itself. The menu hands the list's frame down.
- V1.7: a row on a pushed screen is asked by the menu's list below it, so on a screen whose bar is taller than the menu's, with a large title or a search field, a row under the extra height counts as read. What a pushed screen's bar is, the package doesn't see.
- V1.7: that the sheet and the list report their places before the rows do was seen on iOS 27.3 in the simulator. Apple promises it nowhere, and the tap test of the flicked sheet holds it.
- V1.7: Xcode 27.3's help for `devicectl list devices` calls `hardwareProperties`, `deviceProperties` and `connectionProperties` in its JSON deprecated, to be removed in favour of `properties`. `tools/device.sh` reads the three: once they go, `mise run device` finds no iPhone. That is by reading, not tried. For a real iPhone, 27.3's list has `udid`, `ecid`, `serialNumber`, `identifier`, `name`, `pairingState` and `tunnelState`, and the newer `properties` beside them.
- V1.7: `mise run device` shows none of Xcode's errors, only where the log is, since one of them can name the signer, the account or a profile. The owner's run on a real iPhone built, signed and installed Trail Log. The iPhone was locked then and the app was opened by hand, so that the script opens it is still unseen.
- V1.7: Foundation's `Process` hands an argument to a program decomposed (an ü as u and its two dots), which GitHub's test job showed on a name `tools/device.sh` then didn't find. A test that hands text to a script meets the same.
- V1.7: on a real iPhone, VoiceOver read no trip behind a full menu, a low one made tall or the question over the menu, and a low live menu stayed low. What it reads behind a low live menu wasn't noted.
- V1.7: on iOS 26.2, in the first run there, in a tap test, the opacity slider's knob was held and never followed the finger (74 points in 0.15 s), so the value stayed. The row writes only what the system's `Slider` hands it. Three drags just before worked, and the test is green on 26.0, 26.5, 27.2 and 27.3. Repeated ten times on 26.2, it was green nine times and red once, at the same short drag, so 2 of 11. Not known why. On 26.5 two taps on switches were lost too, in two tests, each once, and each was taken when tapped again.
- V1.7: on iOS 26.5, in the first run there, in a tap test, a tap beside a row's question over a low menu did nothing: the question stayed and nothing behind it opened. The test is green on 26.0, 26.2, 27.2 and 27.3. The Mac was busy. Not known why. Repeated ten times on 26.5, it was green every time, so 1 of 11. The touch lands on the menu's own clear root view, which the window hands back while a question is up, and iOS puts the question away all the same: by what means isn't known.
- V1.7: on iOS 26.0 (simulator, Xcode 27.3), 37 of 57 tap tests ran to their end, since iOS was unmounted under the rest. 33 were green, and the same four were red in both runs. `testAShakeOpensTheMenuAndCloseLeavesNoWindowBehind` counts a second window, which is iOS's own `UITextEffectsWindow`: none of ours is left. `testAShortMenuComesUpLowAtOnceAndARowThatComesLaterLeavesItThere` and `testFourRowsAndNoRowsComeUpLow`: the menus end at the right height, but the test's reading begins too late. `testAFileIsSharedFromOutsideTheMenu`: once the app's start took over two minutes, once the share sheet stayed after one tap beside it. The menu's first opening in a process took 1.2 to 2.5 s there and the second 0.3 s; on 26.2 and 26.5 under 1 s. The cause is open, to be looked at when V1.10 runs on iOS 18, since an older iOS may show the same.
- V1.7: one picture seen three times, a touch that had no effect: the slider on 26.2, the share sheet on 26.0, the question on 26.5. Each was seen in the first runs on that iOS. The cause is not known. The share sheet lies over a plain window of the package's that decides nothing about touches, the same tap had worked 25 s earlier in that test, and the test is green on 26.2 and 26.5. Taps on switches were lost too, and taken the second time: two on 26.5, one on 26.0, three on 27.2, so it isn't iOS 26's alone.
- V1.7: `testFourRowsAndNoRowsComeUpLow` was red on GitHub, on this task's pull request and on `master`, because the app began to read the sheet's way late, with it already far up (554 of 874 points). The test now closes the menu and opens it anew when that happens, three openings at the most, and notes each late one with its numbers. Of every opening it asks that the menu was never higher than half the screen or than where it came to rest, and that it rests at half the screen.
- V1.10: the compiler of Xcode 26.3 doesn't open an `any DebugExtension` that is handed to a `some DebugExtension` argument, and that of 26.6 and 27.3 does. Only the gate's `oldest-xcode` job sees such a line.
- V1.10, V1.14, for 0.1.1's release notes: an app that copied the whole `Shadowfax.xcstrings` of 0.1.0 and has Hebrew shows every line of its copy in English, until it deletes the lines it didn't change. A line its copy lacks, the close button's "Close" on iOS 18, is the package's word in the app's language, and in English only in a language the package doesn't speak.
- V1.11: iOS reads `applicationSupportsShakeToEdit` within its own handling of a shake, seen in the simulator on 27.2: the switch is off for that call alone. Apple doesn't say so, and the tap test is what would tell.
- V1.10: on iOS 18, with the menu full and light, the status bar is white on the app's light screen. iOS expects black behind a sheet, and the menu's window is clear.
- V1.14: Foundation leaves Hebrew's old language code `iw` as it is (tried on macOS), so the package reads it as Hebrew itself.
- V1.14: a language in any String Catalog of an app counts as a language of that app. So an app that copies the whole `Shadowfax.xcstrings` and speaks no Hebrew would be listed as speaking it, and on a Hebrew phone could turn right to left. The guide says to delete the languages the app doesn't have. Reasoned from how a bundle lists its localizations, not tried on a phone.
- V1.14: Trail Log has Hebrew for the Tools menu and for the rows the Hebrew pictures show. Much of the rest of it reads in English when it runs in Hebrew.
- V1.14: in a right-to-left app a line that begins with a Latin word is laid out from the left. The package marks the lines it starts with a name (`Ending.line`, internal to the core; the composer's builder needs it as `package`). It marks no sentence of the app's, such as an error's words on a failed row, and not the copied build text, whose "iOS" line begins in Latin.
- V1.13: GitHub runs a tag's workflow and `tools/release.sh` as the tagged commit has them, so a tag on a commit that is not on `master` could carry changed ones, with no stop in them. Before anybody else can write to the repo: restrict who makes a tag `X.Y.Z`.
- V1.13: release tags can't be moved or deleted, so a tag without notes, with a `<!--` left in them, or on a commit that is not on `master`, gets no page from the workflow: the page is made by hand, or the next version number is tagged. A version's notes, `docs/releases/X.Y.Z.md`, land before its tag, with every mark taken out.
- V1.13: the repository is `shadowfax-swift` now. Never again a repository called `shadowfax` under this account: it would end GitHub's redirect from the old address, by which apps may still name the package.
- V2.2: the composer shows no offered part and has no way to ask for one, so `offer` puts nothing in a report until V2.4.
- V2.2: a report from the app's code doesn't get what the app set on the menu (`.tint` on the view, `.around`, its environment), only the window's tint and light or dark.
- V2.2: where the share sheet leaves with no end told, the composer goes back to the report, and an end told after that isn't heard: a report that went then isn't said to be sent. Whether iOS ever does so is untried.
- V2.2: the system's zip can't be stopped: a large one goes on after the composer closed, and is then deleted.
- V2.2: every report is `kind` “issue” with no cause: nothing says yet what set it off.
- V2.2: the picture of the screen has no keyboard, only the empty place for it: iOS draws the keyboard in a window of its own, which no public interface hands to the app.
- V2.2: the composer ends the app's editing as it opens and doesn't hand the keyboard back as it closes, as the menu does since V1.15: after a report the field that had it has it no longer.
- V2.2, `ComposerView.swift`: on iOS 18 a scroll view in a sheet doesn't take a button's touch away as the scroll begins, so a drag that scrolled the report also opened the part it began on, and by its button to remove could have taken one away. The report refuses such a press. Not yet seen to hold on iOS 18.
- V1.15, MenuWindow.swift: a menu that a button of the app's closes, while the app is live behind it and its window has the key, hands the focus back to nobody.
- V1.15, MenuWindow.swift: a view that brings no keyboard gets nothing back either where the app put up a sheet meanwhile, though nothing would lie over the sheet.
- V1.15: a field inside an `inputAccessoryView`, as in many chats, is in the keyboard's window and not in the window under the menu. While a person types in it the menu finds no first responder, so neither the field nor the bar is handed back. By reading, not tried.
- V1.15: the tests of the wait at a close hold `Departure`, with a stand-in that has a `close()` of its own, and not `MenuWindow.close()`. With the mend undone in the window alone they would stay green.
- V1.15: a row's action that only takes the focus away (`endEditing`, `isFocused = false`) can't be told from nothing, since the menu has taken it already. An app says it in `close { … }`.
- V1.15: Apple's header says that the share sheet's handler is "set to nil after activity performs or view controller is dismissed". So it is set again after a back-out from an action, and a sheet that leaves with no end told takes the package's window, unless another screen is up in its place, and leaves the file, which stays in the temporary folder.
- V1.15: with the package's own slow animations on, a sheet takes five times as long to go, about 6 s for the 1.2 s that a close took from a sheet, which the limit of ten seconds leaves room for. The 6 s is reckoned, not measured.

## Done

- [x] `9c1f47f`, 30 December 2026. V1.1: **Project and shell** (full: it creates every gate file). `Package.swift` with the product `Shadowfax` and its test target, for iOS 26 and for macOS so that logic tests need no simulator. `mise.toml` with `check` (format, lint and the secrets scan), `build`, `test`, `sim`, `taps` (UI tests that press the sample app's controls in a simulator) and `secrets`. `daft.yml` with the hooks and the gate before a merge, modelled on the local repo `machine.md` names. The sample app Trail Log under `Samples/TrailLog`, written by XcodeGen, with a few screens of sample trips and nothing of Shadowfax in it yet. `Config/Local.example.xcconfig` as the template for the ignored local file. **You see:** `mise run sim` opens Trail Log in a simulator named for this project. **Proof:** the three gate commands with their results, and a screenshot the builder looked at.
- [x] #1, 30 December 2026. V1.9: **Every change by a pull request, checked on GitHub** (full: it is the gate). `.github/workflows/ci.yml` runs on every pull request and on `master`, one job for each command of the gate: `check`, `build`, `test` and `taps`, on GitHub's own Mac with the Xcode `.xcode-version` names. A last job, `ci-gate`, is the only one the rules on `master` ask for: it is green when all the others ran and are green, and red when one failed, was cancelled or was skipped. The tap run leaves its pictures and its result behind for a week. A stranger's pull request gets a read-only token and no secret, and there is none to get. The local merge gate in `daft.yml` stays as it is, as the way back. The rules are kept as files in `.github/rulesets/`. **You see:** a pull request with its checks, and `master` refusing a push. **Proof:** the first pull request with every job green, and one opened with a broken test on purpose that can't be merged.
- [x] #4, 31 December 2026. V2.1: **The report and its archive** (full). The draft a report is built in, its parts (a picture, text, a file, a recording, the app's own values), each either attached from the start or only offered, and the archive: one file that lists everything, a short summary in plain text, and the parts, packed as a zip with no third-party code. No id of the device or the person goes in. `tools/read-report` prints an archive on a Mac. Guide: `docs/report-format.md`. **You see:** nothing on the phone yet: the reader prints a report made by a test. **Proof:** tests on macOS, a made archive opened by the system's own unzip.
- [x] #3, 31 December 2026. V1.2: **The menu opens.** The app creates one value, `Shadowfax { Shake(); Rows { … } }`, and attaches it to its root view, as in the design page's smallest sketch. A shake opens a sheet titled "Debug" unless the app gives a title, with the app's own SwiftUI rows, in the app's tint. `menu.open()` opens it from code. With no trigger listed, only code opens it. It opens over whatever is up (a sheet, a cover, an alert), and a second trigger never stacks a second one. The rows can use what the app makes at its root, its stores and its actions, so a menu can be built there and not only as a static value. Design: boards Main, Menu-one-row, Menu-no-rows. Dark, the largest text size and right to left hold. A test shows that nothing of the package keeps waking the app's main run loop, about every 3 seconds or more often, while the menu is closed. **You see:** shake Trail Log and get its menu. **Proof:** each control pressed once by a real tap.
- [x] #5, 31 December 2026. V1.3: **Out of the store build: three ways and the check** (full). Trail Log in three setups: a second app target that alone links the package; one target that links it in the test configurations only, written for XcodeGen and described for Xcode; and linked in every configuration behind the app's own compile flag. `mise run absent` builds each setup's store configuration and reads the finished app: what it links, its symbols, its strings and its resources. It fails when anything of Shadowfax is there, and prints what it found. A resource bundle counts: find out whether the package's bundle is copied into an app that doesn't link its code, and if it is, the core ships without one. The design page says what "absent" means and what the third way may leave. Guide: `docs/keeping-it-out.md`. **You see:** one command and its verdict for each of the three. **Proof:** the command's output, and a run with the package left in on purpose that fails.
- [x] #6, 31 December 2026. V1.5: **Rows that do things.** Ready-made rows an app can use beside its own: an action that shows running, done and failed; a switch; a slider with its value; a value that can be copied; a row that opens a screen of its own; sections with a heading and a note; a row with a title and a smaller line. Rows, notes and which rows are off follow the app's state while the menu is open. A question before an action is worded when it is asked, from what is true then. The app writes a slider's value (12°, 1.50, 80%), it reads left to right inside a right-to-left row, and it has its own identifier. A row that destroys something keeps a clear gap from a harmless one above it. Design: boards Action-running, Action-done, Action-failed, Menu-large-text, Menu-worst, and a low sheet with the app live behind it, which has no board here. **You see:** Trail Log's menu with one of each. **Proof:** each control pressed once, and the worst-case board rebuilt in the sample and looked at.
- [x] #7, 31 December 2026. V1.4: **The second lock** (full). Linked but never started, the package does nothing: no code at load, no method swapping, nothing in the app's Info.plist. Started in an App Store install it refuses, unless the app passed its own answer. The builder finds how an App Store install can be told from a development, ad hoc or TestFlight one, says what was proven on which kind of install and what could not be, and the check from V1.3 gains the list of parts a store build may hold. **You see:** the sample's third setup starts in a test build and stays shut in a store configuration. **Proof:** the table of install kinds, each marked proven or not, with how.
- [x] #9, 31 December 2026. V1.8: **Parity: long actions.** An action that asks first, shows its progress, can be stopped, the phone stays awake while it runs, and can end in a file for the share sheet. It has three endings: done, done with a list of what is missing, and failed. For each error the app decides the words and what follows, such as closing the menu and rebuilding the screens. An ending is said even when the menu is gone. When iOS ends the app in the middle, the row says so the next time the menu opens. The share sheet also comes up from outside the menu and while no scene is active, and the app is told when there is nothing to show it from. A file that is finished after Stop is removed when the app says so, and so is a shared one once its sheet closes. **You see:** Trail Log exports its trips with a progress bar, and one export misses a trip on purpose. **Proof:** a line in `docs/parity.md` for each, with its test or tap, and the app ended in the middle of a run.
- [x] #8, 1 January 2027. V1.6: **Parity: the menu.** What an app with a debug menu of its own needs before it can drop it. A new product, `ShadowfaxDiagnostics`, that depends on the core alone, with slow animations (every window, kept across launches) and build and device (version, build, iPhone model, iOS, and a Copy row whose text the app adds its own lines to). Opening at launch by a launch argument. `menu.close { … }`, which lets a question or a sheet that is still closing finish before the app rebuilds its screens, and runs at once when no menu is up. A shake the app holds off on one screen, but not while something lies over that screen. A switch that is kept across launches and that a screen of the app follows while it is up. One reset that clears everything the menu keeps, with a place for the app's own steps. The app can put its own modifiers around the whole menu, not only its tint. Row texts from the app's own String Catalog, right to left where the app is, and the app's own identifiers left as they are. Scrolling a low menu scrolls it and doesn't make it taller; pulling its grabber does. After a copy, build and device's Copy row says "Copied" for a moment, to VoiceOver too. **You see:** a second menu in Trail Log with twelve sections of these kinds. **Proof:** `docs/parity.md`, a table with one line for each thing above and the test or the tap that shows it.
- [x] #11, 1 January 2027. V1.7: **Simple to adopt.** The README's quick start: add the package by its address, write one file, add one line, choose how to keep it out. For Xcode and for XcodeGen. Nothing else is asked of the app: no script, no build plugin, no line in its Info.plist, no build setting beyond the way that keeps it out. A second page, `docs/moving-from-your-own-menu.md`: what replaces what. **You see:** the quick start, short enough for one screen. **Proof:** a fresh agent that has seen nothing but the README adds Shadowfax to an empty app, and another replaces a hand-made menu in a sample app. Each place where either stopped or guessed is listed and fixed, and `absent` passes on both apps.
- [x] #15, 1 January 2027. V1.7: **A row under the title bar isn't seen** (full). An ending that comes while its row lies under the menu's see-through title bar is said when the menu closes, as one that is scrolled away already is. At least half of a row has to be between the bar and the foot of the list for it to count as read. Scrolled back into sight after the ending, it counts as read too. **Proof:** the tap test says itself when the action ends, and has two new ways: under the bar, and under the bar and back. No public name changes and no step for an app.
- [x] #17, 1 January 2027. V1.7: **Trail Log on an iPhone** (full). `mise run device` builds Trail Log for the connected iPhone, signed with the team in `Config/Local.xcconfig`, installs it and opens it. With more than one iPhone, `--phone` says which. Without the signing file it says what to do. It prints no id, and takes the team, the prefix and the phone's id out of its log. **Proof:** each way it can end, tried with stand-ins for Xcode's commands. The owner's run on a real iPhone has since built, signed and installed it. The iPhone was locked then and the app was opened by hand, so that the script opens it is still unseen.
- [x] #18, 1 January 2027. V1.7: **Before the tag** (full: it changes a gate file). What version 1 still needed before it is tagged. README and the guides say what was tried on a real iPhone and what wasn't. The tap tests' helper no longer drags too far on a busy Mac. Trail Log has an icon that says it is for testing. No signing file is copied into a new worktree. The plan has its lines for 0.1.1. **Proof:** the gate green, `absent` with the icon in all four apps, and each sentence under "Tried" stands in the record of the try.
- [x] #21, 1 January 2027. V1.12: **`master` stays green** (full, it changes gate files). A tap test that fails runs once more, alone, in the same job, with the app started anew. Green then, the job is green, and the run says so loudly: a line with the test's name and its first message, a warning on the run's page, and the first try's pictures kept. Red twice is red, and a crash of Trail Log is red at once. A test runner that never began is started once more, once, and said in the same way. The taps go in three parts side by side, and `check`, `absent`, `reasons`, `build` and `test` one after another in one job. The README has its horse and its badges. **You see:** a green `master`, and the README's top. **Proof:** on a trial branch, a test that fails only the first time ends green with its line, one that always fails is red, and a crash is red.
- [x] #24, 1 January 2027. V1.10: **Shadowfax on iOS 18** (full). The package and Trail Log run from iOS 18, and macOS stays for the tests. On iOS 26 and later nothing looks or behaves differently. On 18 the menu's close button says "Close", in the package's words, which an app can replace, and Trail Log's buttons are the system's bordered ones. The gate builds the package with Xcode 26.3, the oldest it is built with. No public name changes and no step for an app. **Proof:** all taps once on iOS 18.6, the newest 18 of a free runner image that has one built in, with Xcode 26.3: 54 of the repo's 58 passed at the first run, the other four once the tests were mended, and the two tests added then, of the menu's last row, passed there too. All taps on 27.2 and `absent` by the gate.
- [x] #24, 1 January 2027. V1.11: **No "Undo Typing" over the menu** (full, reviewed with V1.10). A shake that opens the menu doesn't bring up iOS's "Undo Typing" question. A shake that is held off, an app without `Shake()` and everything else stay as they were. The design names this as the third thing the package changes in the system, and the guide's line about it is gone. **Proof:** three tap tests: a shake while typing that opens the menu, one that is held off, and one after a sign out. On iOS 27.2 the first two passed, and without the change the first failed with "iOS's question is over the menu". The gate runs all three.
- [x] #23, 1 January 2027. V1.14: **The package speaks Hebrew** (full: it touches the three ways to keep the package out). Every word the package shows has its Hebrew beside the English in the code, in each product's `Words.swift`, and the menu takes the language the app runs in. No resources and no bundle. The app's own words win, text by text. A further language is one more word per line and one entry in a list of languages, and a test fails where a word lacks one. `Shadowfax.xcstrings` holds every language's lines. **You see:** Trail Log's menu in Hebrew, right to left. **Proof:** taps that open it in Hebrew, a picture of it from a build of way 2 in `docs/keeping-it-out.md`, and `absent` green for all three ways.
- [x] #25, 1 January 2027. V1.13: **A release by a tag** (full: it changes gate files). A pushed tag `X.Y.Z` makes the release page on GitHub, with that version's notes from a file in the repo. It stops if the commit isn't on `master`, if its `ci-gate` isn't green, or if there are no notes. The one job may write the repo's contents (`contents: write`), nothing else, and holds no secret. Who may push such a tag isn't restricted yet. No other place needs an action: Xcode reads the tag, and the Swift Package Index looks at each package every few hours by itself. **You see:** a release page for a pushed tag. **Proof:** each of the three stops, shown once.
- [x] #27, 1 January 2027. V1.15: **Closing leaves the app as it was.** Three mends of 0.1.1, found by reading, and the lost first responder then seen with 0.1.1 on iOS 27.3, two of two: after the menu had been open once, a view of an app's own didn't hear a shake any more. The menu goes, and the steps of `close { … }` run once, whatever UIKit answers when the menu asks to wait for a question that is still closing. And whoever was first responder under the menu is first responder again after it: a text field has its keyboard back, and a view that hears a shake by itself hears it again. Where the app moves the focus itself, its wish wins. And a share sheet that a person backed out of an action of can still be closed: the package's window goes with the sheet, and a file handed over with `removingAfterwards: true` is removed only when iOS says that the sharing has ended, else it stays. **You see:** type in Trail Log, open the menu and close it, and go on typing. **Proof:** tests with a stand-in for UIKit's transition whose completion comes, never comes or comes after the limit; a tap that closes a tenth of a second after a sheet's button; taps for the field and for the view that hears a shake; tests of what a share sheet's end does to the window and to the file, and taps that back out of Save to Files and then close the sheet or save. In a trial on iOS 18.6 UIKit said no in the one case where the menu has to wait, and ran the completion all the same, so its answer is not looked at: the menu waits for the completion, and ten seconds at most.
- [x] #13, 1 January 2027. V2.2: **The composer.** A new product, `ShadowfaxReports`. "Report an issue" in the menu, and `menu.report(…)` from code, open the composer: the words, every part shown as itself with a way to remove it, the total size, where it goes, and Send. The picture of the screen is taken when the trigger fires, before the sheet covers it. The only destination yet is the share sheet. Design: boards Report, Report-whole, Report-new, Report-nothing, Report-many, Sending, Sent, Not-sent. **You see:** write a report in Trail Log and AirDrop it to your Mac. **Proof:** each control pressed once, and the archive read back by `tools/read-report`.
