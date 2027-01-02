<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/horse-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="docs/horse-light.svg">
    <img src="docs/horse.svg" width="240" alt="Shadowfax: a silver horse at full gallop">
  </picture>
</p>

# Shadowfax

[![CI](https://github.com/avihut/shadowfax-swift/actions/workflows/ci.yml/badge.svg?branch=master)](https://github.com/avihut/shadowfax-swift/actions/workflows/ci.yml?query=branch%3Amaster)
[![version](https://img.shields.io/github/v/tag/avihut/shadowfax-swift?sort=semver&label=version&color=2F3850)](https://github.com/avihut/shadowfax-swift/releases)
![iOS 18+](https://img.shields.io/badge/iOS-18%2B-2F3850?logo=apple&logoColor=white)
![Swift 6.2+](https://img.shields.io/badge/Swift-6.2%2B-F05138?logo=swift&logoColor=white)
[![licence: MIT](https://img.shields.io/badge/licence-MIT-2F3850)](LICENSE)

A debug menu for your iPhone app's test builds, as a Swift package. Your store build holds none of it, and a check reads the finished app to prove it.

## Quick start

For a SwiftUI app on iOS 18 or later, with Xcode 26.3 or later. Tried with Xcode 26.3, 26.6 and 27.3.

### 1. Add the package, kept out of your store build

Here `Debug` is what you test, and `Release` is what goes to the store.

Until 1.0.0, a change that could break an app gets a new middle number, so **Up to Next Minor Version** is the safe rule.

**Added it when its address ended in `/shadowfax`?** Swift knows a package by the last part of its address, so in a `Package.swift` change the `url:` and every `package: "shadowfax"` to `shadowfax-swift` together, and never name both addresses in one app. With XcodeGen change the `url:` alone, since `package: Shadowfax` there is XcodeGen's own name for it. In Xcode, the sure way is to remove the package and add it again, then check its products and targets.

1. **File ▸ Add Package Dependencies…**, paste `https://github.com/avihut/shadowfax-swift`, and set **Dependency Rule** to **Up to Next Minor Version**, from 0.1.0. Add it to **no target**: in **Choose Package Products**, choose **None** for each. If one lands in your target all the same, remove it under **General ▸ Frameworks, Libraries, and Embedded Content**.
2. Your target ▸ **Build Phases ▸ Target Dependencies ▸ +** ▸ `Shadowfax`.
3. Your target ▸ **Build Settings**, for `Debug` only: add `TEST_TOOLS` to **Active Compilation Conditions**, and `"$(BUILT_PRODUCTS_DIR)/Shadowfax.o"`, quotes too, to **Other Linker Flags**.

<details><summary>With XcodeGen, in place of the three steps</summary>

```yaml
packages:
  Shadowfax:
    url: https://github.com/avihut/shadowfax-swift
    minorVersion: 0.1.0
targets:
  MyApp:                 # your app's target: add these to what it has
    dependencies:
      - package: Shadowfax
        link: false
    settings:            # settings you already have here go under `base:`, beside `configs:`
      configs:
        Debug:
          SWIFT_ACTIVE_COMPILATION_CONDITIONS: $(inherited) TEST_TOOLS
          OTHER_LDFLAGS: $(inherited) "$(BUILT_PRODUCTS_DIR)/Shadowfax.o"
```

</details>

**Testers on TestFlight do not get the menu from `Debug` alone**, since TestFlight takes a release build. They need a third configuration, built like `Release`, with the same two settings: [how to add it](docs/keeping-it-out.md#2-one-target-linked-per-configuration). Archive that one for TestFlight, and **never submit that build to the App Store**: the package is in it.

### 2. Write one file

`TestTools.swift`, in your app:

```swift
#if TEST_TOOLS
import Shadowfax
import SwiftUI

@MainActor
enum TestTools {
    static let menu: Shadowfax = Shadowfax {     // with the type written, a row can name `menu`
        Shake()                                  // how it opens
        Rows {                                   // what it shows: any SwiftUI rows
            Button("Say hello") { print("Hello from the menu") }
        }
    }
}
#endif
```

### 3. Add one line

On your root view, before any `.environment(…)` or `.modelContainer(…)`, so that the rows can read them:

```swift
ContentView()
#if TEST_TOOLS
    .debugMenu(TestTools.menu)
#endif
```

Run, and shake (in the simulator, **Device ▸ Shake**).

## Before you upload

Check the app you are about to submit to the App Store. Copy one file, [`tools/absent.sh`](tools/absent.sh), into your repository as `tools/absent.sh`. Then archive, and check the archive:

```sh
xcodebuild archive -scheme MyApp -configuration Release \
  -destination 'generic/platform=iOS' -archivePath MyApp.xcarchive
bash tools/absent.sh MyApp.xcarchive
```

It ends with 0 when nothing of Shadowfax is in it. [What else it takes and says](docs/keeping-it-out.md#the-check).

Other ways to keep the package out: [a second app target](docs/keeping-it-out.md#1-a-second-app-target), or [a flag alone](docs/keeping-it-out.md#3-linked-everywhere-used-behind-a-flag), which leaves unused code in the store build.

## Good to know

**Your menu**

- Keep it in a `static let`, as above. A menu that your app makes anew loses what its actions were doing.
- Open it from your own button or gesture with `TestTools.menu.open()`, behind your flag. Then you may leave `Shake()` out.
- A menu of four rows or fewer comes up at half the screen and can be dragged to full. A longer one comes up full, and so does every menu at an accessibility text size. `.sheet(heights:)` after its closing brace names other heights.
- A row that destroys something goes in a `Section` of its own, so there is a gap above it.
- Ready rows, where SwiftUI has none: `ActionRow` (running, done, failed, progress, Stop), `SliderRow`, `.copies(_:)`.
- If your app has a type of its own called `Shake` or `Rows`, write `Shadowfax::Shake` (Xcode 26.4 or later). On an older Xcode, rename yours.

**More of it**

- `BuildInfo()` and `SlowAnimations()` are in a second product, `ShadowfaxDiagnostics`: [add it the same way](docs/keeping-it-out.md#2-one-target-linked-per-configuration), then `import ShadowfaxDiagnostics`.
- Slow animations slows sheets and pushes, not what `withAnimation` moves. A UI test that switches it on should relaunch the app before it goes on: in the run that flipped the switch, XCTest waits up to a minute at nearly each step.
- Have a debug menu already? [Move it over](docs/moving-from-your-own-menu.md).
- The package speaks English and Hebrew, by the language your app runs in. [Change a word, or add a language](docs/keeping-it-out.md#words-of-your-own).
- Should the package get into an App Store install all the same, a [second lock](docs/second-lock.md) is made to keep the menu shut.

**Tried:** with Xcode 26.6 and 27.3, in the simulator on iOS 26.2, 26.5, 27.2 and 27.3, and by hand on an iPhone with iOS 27.3: the shake, slow animations, VoiceOver behind a full menu, a low one made tall and a question. Before 0.1.2, which changed how the share sheet ends, also from that sheet: a large file by AirDrop, Save to Files, and backing out of Mail. With Xcode 26.3, in the simulator on iOS 18.6, on an iPhone 16, and not on a real iPhone: 54 of the 58 tap tests of that time passed at the first run, the other four once the tests were mended, and the two tests added then, of the menu's last row, passed too.

**Not tried yet:** nothing here has run on a real iPad, or on an iPhone with an iOS before 27.3. Nor has a TestFlight or an App Store install been tried, or the second lock on one. Nor has anybody clicked through the steps for Xcode's window. iOS 26.1 was not tried, and 26.0 only in part: about two thirds of the tests ran, and four failed. There, in the simulator, the menu's first opening took up to 2.5 seconds, and it isn't known why. Xcode 26.4 and 26.5 were not tried, nor iOS 18.0 to 18.5, nor any iPhone with iOS 18.

Reports, with the log and a composer for the tester's words, come after version 1.

## About

Trail Log, the [sample app](Samples/TrailLog/), shows it all: `mise run sim`, and on an iPhone `mise run device`. The [design](docs/design/README.md) says what Shadowfax is meant to be, and the [plan](docs/plan.md) what comes in which order.

MIT licence. See [`LICENSE`](LICENSE).
