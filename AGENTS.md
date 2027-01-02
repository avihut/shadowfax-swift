# Working in this repo

Shadowfax is a Swift package an iPhone app adds to its test builds. It opens a menu the way the app chooses, shows what the app and its extensions put there, and lets a tester send a report with a picture, state and logs to wherever the developer wants it. A store build holds none of it. It is open source under the MIT licence.

The design came first and is the spec. Build what it says. Where it is silent, take the plain option, mark it as a shortcut, and say so in your report.

## Read first

- [`docs/plan.md`](docs/plan.md): what gets built, in what order, and what is done. Work on one task from it at a time. "Rules" says who edits what in it.
- [`docs/design/README.md`](docs/design/README.md): the spec, the ground rules, the screens and how to look at one.

## The stack

- Swift 6 with strict concurrency, SwiftUI, iOS 18. No third-party dependency goes in without the lead's word.
- One Swift package with a product per part, so an app carries only what it uses: `Shadowfax` (the menu, triggers, rows), `ShadowfaxReports`, `ShadowfaxDiagnostics`, and one small product for each outside system. The core depends on Apple's frameworks only. Reports and Diagnostics depend on the core and not on each other.
- Logic that is not a screen builds and is tested on macOS, with no simulator.
- The sample app, Trail Log, lives in `Samples/TrailLog`. An XcodeGen `project.yml` writes its Xcode project.
- Everything runs through mise, and `mise tasks` lists the tasks: `check`, `build`, `test`, `sim`, `taps`, `secrets`, and from task V1.3 `absent`.
- A daft repo in the contained layout.
- On the Mac this is built on, `../master/.cache/machine.md` says which local repos are models for the stack and how heavy runs queue. Read it when it exists. It is never committed.

## Git and worktrees

- Never `git checkout`, `git switch` or `git worktree add`. `daft start <branch>` starts a task, a pull request lands it, `daft remove` cleans up.
- One agent per worktree. One task from the plan is one branch, named after its id (`v1-3-out-of-the-store-build`), and lands on `master` as one squash commit whose subject starts with the task id.
- **Nothing is pushed to `master`.** Every change, a document too, is a pull request, and GitHub lets it in when `ci-gate` is green. The coordinator pushes the branches, opens the pull requests and merges them. A builder never pushes. Everything on a branch is public the moment it is pushed, each commit and its message included.
- Commits are signed, with the GitHub no-reply address this repo is set to. If signing fails, stop and say so. Never switch it off.
- All tasks share one simulator, named "Shadowfax", one after another, since a new one is slow for its first half hour. Address it by its own id, never `booted`, and never use anyone else's. Before a run, uninstall Trail Log from it, so nothing is left of the task before. After a run, shut it down. A builder never erases or deletes it. A task that needs another size or a fresh install of iOS makes its own, named "Shadowfax <task id>", and deletes that one when done.
- The Mac is shared and often fully busy. Every build, test run and simulator launch goes through the command `../master/.cache/machine.md` names, and never two simulators of this project at once.

## How a change lands

1. The builder merges `master` in, runs `mise run check`, and reports. Every control the task adds or changes is pressed once by a real tap in the taps target, and its result checked.
2. The coordinator opens the pull request. GitHub runs check, build, test and taps, and from V1.3 `absent`. Meanwhile one review by a fresh session that wrote none of the change; its verdict is a comment on the pull request.
3. What blocks is fixed, and the same reviewer checks that the fix holds. There is no third round. Everything else becomes a line under "Back-fix" in the plan, in the same pull request.
4. With `ci-gate` green on the last commit and the review approving, the coordinator merges it.

A tap test that fails gets one second try (`tools/taps.sh`). The run says which did, and each is read as a red is; the same test twice within a week is mended before the next task lands. Nothing lands on a red `master` but what makes it green again.

A task the plan marks **full** decides if the package is in a store build, what leaves the phone, or what the gate lets through: the three setups, the check, the second lock, the report's format and archive, anything that leaves the phone or holds a key, anything that reads a log or a crash record, the blacked-out picture, and the gate's own files. Its tests are part of the task, and its reviewer reads every file it touches whole.

## Rules

- **A store build holds none of it.** From task V1.3, `mise run absent` is part of the gate, and no change may turn it red.
- **It is simple to adopt.** One package, one file, one line. No script, build plugin, Info.plist entry or build setting is asked of the app, apart from the way it keeps the package out of its store build. A change that adds a step for an adopting app needs the lead's word.
- **Linked but not started, it does nothing.** No code runs when the package loads: no `+load`, no static value with an effect, no method swapping. It needs nothing in the app's Info.plist to be linked.
- **Nothing runs while the menu is closed.** No timer, observer, display link or polling. Work starts when the menu or the composer opens and stops when it closes. Every part that could break this has a test that shows it doesn't. The one exception is an action the person started: it runs to its end, and nothing of it is left after.
- **Everything is an extension.** A trigger, a row, a diagnostic, a part of a report and a destination all go through the same public interface an app's own extension uses. The ready-made ones get no private door. That the ready-made products get the package's words by `Language`, which is `package` access, is none: it gives them nothing an app's own extension lacks, since an app has its own languages, and the language has to be chosen in one place. The core and Reports are two parts of one package and meet in one place that isn't public, the gathering of a report. They also share the one helper that lays out a line beginning with a name, which the composer uses for every part alike. Nothing an extension can do depends on it.
- **No architecture is forced on the app.** The app creates one value and attaches it. Nothing to inherit from, no app delegate to adopt, no global the app must feed.
- **Nothing leaves the phone unseen.** Every part of a report is shown in the composer before Send, can be opened in full and can be removed. No silent send, no background upload, no usage tracking, and no server of the package's own.
- **A report carries no id.** The iPhone model and the iOS version go. The device's name, its identifiers and the person's name don't.
- **No secret has to be compiled in.** A destination's key is typed once on the phone and kept in the keychain, or provided by the app, or absent from the phone. The package never logs a key and never puts one in a report.
- **Nothing to declare.** No interface from Apple's required-reason list, in any product. From task V1.4 the gate checks it.
- **It looks and reads like the app.** System controls, the app's tint, every text size up to the largest, right to left, light and dark. The package's words are in one file of the code, and the app can replace each one. No literal colour or font size in a view. The system's named colours, such as `.red`, are fine: they follow light, dark and higher contrast. Where a role says it, such as a destructive button's, use the role.
- **Every control has a stable identifier**, written `<screen>.<control>` in lower camel case: `menu.close`, `composer.send`, `composer.part.2.remove`.
- **The public interface is the design page's.** A public name follows its sketches. Adding or changing one is said in the report, since apps will write against it. Every public declaration has a documentation comment.
- **The repo carries no ids.** Never commit a certificate, a provisioning profile, a private key, an API key, a team id, an account id or a device id, in any file, docs included. The team and the bundle id prefix come from `Config/Local.xcconfig`, which is ignored. Never open, print or create one: only the owner puts it in place.
- **`mise run device` is the owner's to run.** No agent runs it once the signing file is there: it signs with the owner's account, talks to Apple and installs on their phone. It is tried with stand-ins for Xcode's commands only. Nor does an agent open its log or what it built.
- **Nothing private goes in.** The repository is public. No name, text, picture or code from the owner's other apps is written here: not in code, sample data, comments, documents or commit messages.
- **A shortcut is marked where it is taken:** `// shortcut: <what was skipped, and what the real thing is>`.
- **Report results as they are.** A failing test is reported as failing, with its output. A skipped step is reported as skipped. What was not tried on a real iPhone is said to be untried.
- **Found a gap or a question?** Put it in your report, worded as a line for the plan's "Found while building". Don't widen your task.
- **A builder edits little of `docs/plan.md`:** its own task's line (tick it, move it to "Done" with its pull request's number), and its own lines under "Found while building" and "Back-fix". Nothing else.
- **End every turn with one status line:** `STATUS: working: …`, `STATUS: needs-decision: …`, `STATUS: stuck: …` or `STATUS: done: …`.
