# Keeping Shadowfax out of your store build

Your app keeps the package out by not linking it there. Then you read the app you are about to upload and see that nothing of it is in it. This page gives three ways to do the first and one command for the second.

| Way | What the store build holds | Fits |
| --- | --- | --- |
| [1. A second app target](#1-a-second-app-target) | Nothing | A test app with its own name and id. The fewest moving parts |
| [2. One target, linked per configuration](#2-one-target-linked-per-configuration) | Nothing | One app with test and store configurations |
| [3. Linked everywhere, used behind a flag](#3-linked-everywhere-used-behind-a-flag) | Unused leftovers, a large part of the menu among them | A quick start, or a build that never goes near the store |

In every way, the code of yours that uses the package sits behind a compile flag of your own. Here it is `TEST_TOOLS`; name it as you like.

```swift
#if TEST_TOOLS
import Shadowfax
import SwiftUI

@MainActor
enum TestTools {
    static let menu: Shadowfax = Shadowfax {
        Shake()
        Rows { Button("Load sample data") { Samples.load() } }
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

Decide by your own flag, not by `DEBUG`: a test build is often a release build, as every TestFlight build is.

The sample app, [Trail Log](../Samples/TrailLog/project.yml), is set up all three ways, and `mise run absent` checks all three.

Until 1.0.0, a change that could break an app gets a new middle number, so add the package with the rule **Up to Next Minor Version**, which XcodeGen writes as `minorVersion`.

## The check

Build what you are going to upload, and give it to [`tools/absent.sh`](../tools/absent.sh):

```sh
xcodebuild archive -scheme MyApp -configuration Release \
  -destination 'generic/platform=iOS' -archivePath MyApp.xcarchive
bash tools/absent.sh MyApp.xcarchive
```

The script is one file that needs Xcode's command line tools and nothing else. Copy it into your repository, or run the one in the package's checkout. It takes an `.xcarchive` or an `.app`, and an archive made in Xcode's window is in `~/Library/Developer/Xcode/Archives`.

| It ends with | Meaning |
| --- | --- |
| 0, `nothing of Shadowfax is in this app` | Absent |
| 1, `Shadowfax IS in this app`, after a list of what it found | It is there. `--all` lists every line |
| 2, and why | The app could not be read. This is never "absent" |

Run it on every store build: in the job that makes the archive, after the archive and before the upload.

It reads every file of the app, extensions and frameworks included: the libraries each binary links, its symbols and its strings, the name of every file and what is inside it. It looks for the name that every product and module of the package begins with, and for one sentence that only the package says. So an app of yours that writes "Shadowfax" anywhere, in a list of licences say, is reported too.

### A store build that holds a part on purpose

Name each part that the build is meant to hold, and what is of those parts alone is not counted:

```sh
bash tools/absent.sh --may-hold Shadowfax --may-hold ShadowfaxReports MyApp.xcarchive
```

A part is a product of the package. Name every one your app links, those a part stands on too: each stands on the core, `Shadowfax`. Whatever is of another part is still found, and with no `--may-hold` everything counts. Holding a part is not starting it: in a customer's install the [second lock](second-lock.md) keeps the package shut unless you open it.

## 1. A second app target

Only the test target depends on the package. The store target has the same sources, no package and no flag.

**XcodeGen**

```yaml
packages:
  Shadowfax:
    url: https://github.com/avihut/shadowfax-swift
    minorVersion: 0.1.0

targets:
  MyApp:                       # what goes to the store
    type: application
    platform: iOS
    sources: [Sources]
  MyAppTest:                   # what testers get
    type: application
    platform: iOS
    sources: [Sources]
    dependencies:
      - package: Shadowfax
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.example.myapp.test
        SWIFT_ACTIVE_COMPILATION_CONDITIONS: $(inherited) TEST_TOOLS
```

**Xcode**

1. Select the project, then your app's target, and choose **Editor ▸ Duplicate** (or right-click the target ▸ **Duplicate**). Rename the copy, and give it a bundle identifier of its own under **Signing & Capabilities**.
2. **File ▸ Add Package Dependencies…** and enter `https://github.com/avihut/shadowfax-swift`. **Choose Package Products** then lists each product with a target to add it to: give `Shadowfax` the **copy**, and `ShadowfaxDiagnostics` the copy too if you use it, else **None**.
3. Select the copy ▸ **Build Settings** ▸ **Active Compilation Conditions**, and add `TEST_TOOLS` to each configuration.

A file added later goes into both targets: tick both under **Target Membership**.

**Proof:** archive the store target's scheme and run the check on it.

## 2. One target, linked per configuration

The package is a **dependency** of the target, so it is built and your code can import it, but it is not in the target's list of linked libraries. The test configurations link it with a linker flag that names its object file. The store configurations have neither that flag nor `TEST_TOOLS`.

**XcodeGen**, with `Beta` standing for a test configuration that is a release build:

```yaml
configs:
  Debug: debug
  Beta: release
  Release: release          # the store

packages:
  Shadowfax:
    url: https://github.com/avihut/shadowfax-swift
    minorVersion: 0.1.0

targets:
  MyApp:
    type: application
    platform: iOS
    sources: [Sources]
    dependencies:
      - package: Shadowfax
        link: false
    settings:
      configs:
        Debug:
          SWIFT_ACTIVE_COMPILATION_CONDITIONS: $(inherited) TEST_TOOLS
          OTHER_LDFLAGS: $(inherited) "$(BUILT_PRODUCTS_DIR)/Shadowfax.o"
        Beta:
          SWIFT_ACTIVE_COMPILATION_CONDITIONS: $(inherited) TEST_TOOLS
          OTHER_LDFLAGS: $(inherited) "$(BUILT_PRODUCTS_DIR)/Shadowfax.o"
```

**Xcode**

1. **File ▸ Add Package Dependencies…**, enter `https://github.com/avihut/shadowfax-swift`, and in **Choose Package Products** choose **None** for each product. (If one is already under **General ▸ Frameworks, Libraries, and Embedded Content**, remove it there.)
2. Select your target ▸ **Build Phases** ▸ **Target Dependencies** ▸ **+**, and choose `Shadowfax`. Leave it out of **Link Binary With Libraries**.
3. Make your configurations if you have only two: select the project ▸ **Info** ▸ **Configurations** ▸ **+**, and duplicate `Release`.
4. Target ▸ **Build Settings** ▸ **Other Linker Flags**: for each test configuration add `"$(BUILT_PRODUCTS_DIR)/Shadowfax.o"`. The quotes are for a configuration with a space in its name.
5. Target ▸ **Build Settings** ▸ **Active Compilation Conditions**: add `TEST_TOOLS` to the same configurations and no other.

The flag and the linker flag go together. With the flag alone, the build fails to link. With the linker flag alone, the store build holds the package, and the check says so.

Each further product you use has its own object file, named after it, and its own place in **Other Linker Flags**. A product that stands on another of the package's needs that one's too: the ready-made diagnostics, `ShadowfaxDiagnostics`, and reporting, `ShadowfaxReports`, each stand on the core, so an app that uses one names its object file beside the core's.

```yaml
    dependencies:
      - package: Shadowfax
        product: Shadowfax
        link: false
      - package: Shadowfax
        product: ShadowfaxDiagnostics
        link: false
    settings:
      configs:
        Beta:
          SWIFT_ACTIVE_COMPILATION_CONDITIONS: $(inherited) TEST_TOOLS
          OTHER_LDFLAGS: $(inherited) "$(BUILT_PRODUCTS_DIR)/Shadowfax.o" "$(BUILT_PRODUCTS_DIR)/ShadowfaxDiagnostics.o"
```

Reporting is added the same way: the product `ShadowfaxReports` with `link: false`, and `"$(BUILT_PRODUCTS_DIR)/ShadowfaxReports.o"` beside the others.

In Xcode, add each product under **Target Dependencies**, and each object file to **Other Linker Flags**. In the ways 1 and 3, an app simply adds the further product to the target that links the package.

**For TestFlight, archive with `Beta`**: give `xcodebuild archive` `-configuration Beta`, or make a second scheme whose **Archive** uses it, so that your own stays on `Release` (**Product ▸ Scheme ▸ Edit Scheme… ▸ Duplicate Scheme**). Archive for the store with `Release`. **Never submit a `Beta` build to the App Store.** It has the package in it, and in App Store Connect choosing it for a release is one click.

With XcodeGen, write out both schemes, your own one too:

```yaml
schemes:
  MyApp:                 # your own
    build:
      targets:
        MyApp: all
    archive:
      config: Release
  MyAppBeta:             # for TestFlight
    build:
      targets:
        MyApp: all
    archive:
      config: Beta
```

**Proof:** archive with the store configuration and run the check on it.

## 3. Linked everywhere, used behind a flag

Add the package the usual way, and set `TEST_TOOLS` in the test configurations.

**XcodeGen:** `- package: Shadowfax` under the target's `dependencies`, and the `SWIFT_ACTIVE_COMPILATION_CONDITIONS` lines of way 2.

**Xcode:** **File ▸ Add Package Dependencies…**, add `Shadowfax` to your target, then step 5 of way 2.

**This does not keep the package out.** The store build holds nothing that runs: no code of yours calls it, and linked but not started it does nothing. Were it started by mistake, the [second lock](second-lock.md) would keep it shut in a customer's install. But the linker keeps the package's classes and everything they use, which is much of the menu, its words included. Run the check to see the list. It ends with 1, and it cannot tell these leftovers from a package in use: that the flag removed every use is yours to see. To have nothing, use way 1 or 2.

## Words of your own

The package speaks English and Hebrew, in the language your app runs in: the first of its own localizations that fits the phone, so an app with no Hebrew shows English on a Hebrew phone. To change a word, or to add a language the package doesn't have, give it in a String Catalog of your app named `Shadowfax`. This is optional. The menu's title can also be given as `Shadowfax(title:)`.

Start from [`Shadowfax.xcstrings`](../Sources/Shadowfax/Shadowfax.xcstrings), keep the name, and:

- **Keep only the lines you change.** A line in your catalog wins over the package's word for good, and a later version's better wording doesn't reach it.
- **Give each line in every language your app has.** With an English line and no Hebrew table at all, iOS shows your English in Hebrew too, and never asks for the package's Hebrew.
- **Delete the languages your app doesn't have.** A language in a catalog of yours counts as a language of your app, so a Hebrew line in an English app can turn the whole app right to left on a Hebrew phone.

The file is for your test builds. In a store build it is a trace of the package, and the check reports it:

- Way 1: add it to the test target only.
- Ways 2 and 3: for each store configuration, set **Excluded Source File Names** (`EXCLUDED_SOURCE_FILE_NAMES`) to `Shadowfax.xcstrings`.

## Why the package carries no resources

A Swift package's resources are in a bundle of their own, and Xcode copies it into an app that links the product. It does not copy it for way 2, where the package is a dependency that the app links by its object file. Code that then looks for its bundle stops the app. So no target of this package has resources: its words are looked up in your app, and are the ones in the code, in your app's language, where your app has none.

## How a build reaches a phone

It makes no difference here: a cable, TestFlight or another service. What the store holds is decided by the build you submit to it: archive that one with the store configuration or target, and never submit one you made for testers.
