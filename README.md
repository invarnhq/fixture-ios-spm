# invarn fixture: ios-spm

A small SwiftUI iOS app, SPM-only (no CocoaPods, no Carthage), with a unit test target and a UI test target. Used by [invarnhq/templates](https://github.com/invarnhq/templates) curated templates that target the iOS stack without CocoaPods.

This is a standalone fixture repo — the matching curated template targets this repo at root, the same shape as a customer-connected iOS app.

## What's checked in

- `project.yml` — [XcodeGen](https://github.com/yonaskolb/XcodeGen) project spec. Source of truth.
- `IosSpmDemo.xcodeproj/` — generated from `project.yml` and **committed** so the matching curated template's iOS detector can recognize this repo as an iOS project at clone time. Regenerate locally if it drifts from `project.yml`.
- `IosSpmDemo/` — SwiftUI app source: a home screen, a 30-item catalog with search, sorting and a detail screen, a counter, a sign-up form with validation, and a settings sheet. `Logic/` holds the plain Swift the tests exercise (formatters, validators, a small expression parser, a CSV reader, a counter reducer, an LRU cache, page maths, task-group helpers). `Components/` holds small views shared by the screens and the picture tests.
- `IosSpmDemoTests/` — unit tests, picture comparisons, and a handful of slower and concurrent tests:
  - `Unit/` — XCTest cases, including `SlowTests` (each test takes roughly 0.5 to 2 seconds) and `ConcurrencyTests` (task groups, actors, async streams).
  - `Spec/` — Swift Testing suites (`@Test`, many parameterized).
  - `Pictures/` — picture comparisons with no third-party library (see below); reference PNGs live in `Pictures/References/` and are bundled into the test target.
- `IosSpmDemoUITests/` — XCUITest cases that launch the app and drive every screen.
- `DesignKit/` — a SwiftPM package with a `Screens` library target holding three parameterless SwiftUI views (`HomeScreen`, `ChartScreen`, `SettingsScreen`) that compile for both iOS and macOS. Targeted by templates that render screens from a package. Deliberately standalone — the app target does not link it, so the app build stays dependency-free.

## What's NOT checked in

- `xcuserdata/` — per-user Xcode state. Gitignored.
- `DerivedData/`, `.build/`, `build/` — Xcode build output. Gitignored.

## Regenerate the project locally

If you change `project.yml`, rebuild the `.xcodeproj` and commit the result:

```bash
xcodegen generate
git add IosSpmDemo.xcodeproj
```

You'll need [XcodeGen](https://github.com/yonaskolb/XcodeGen) installed (`brew install xcodegen`).

## Build it locally

```bash
xcodebuild -project IosSpmDemo.xcodeproj -scheme IosSpmDemo -destination 'platform=iOS Simulator,OS=latest,name=iPhone 17' build test
```

The whole suite runs the same way a build machine runs it:

```bash
xcodebuild test -project IosSpmDemo.xcodeproj -scheme IosSpmDemo \
  -destination 'platform=iOS Simulator,OS=latest,name=iPhone 17' -parallel-testing-enabled NO
```

All tests are deterministic: fixed seeds for generated inputs, no wall-clock, locale or time-zone dependence, and no ordering between tests.

## Picture comparisons

`IosSpmDemoTests/Pictures/PictureTests.swift` renders app views with `ImageRenderer` at a fixed size, scale 2, light mode and a fixed text size, then compares them with the reference PNGs pixel by pixel. A picture passes when at least 98% of pixels are within 10/255 per colour channel. On a mismatch the test attaches the reference, the rendered picture and a difference picture, and the failure message gives the share of pixels that matched.

Text and symbol rendering can shift slightly between iOS releases, so record the references on the iOS version the tests run on. To (re)record:

```bash
TEST_RUNNER_RECORD_PICTURES=1 xcodebuild test -project IosSpmDemo.xcodeproj -scheme IosSpmDemo \
  -destination 'platform=iOS Simulator,OS=latest,name=iPhone 17' \
  -only-testing:IosSpmDemoTests/PictureTests
```

`xcodebuild` passes `TEST_RUNNER_`-prefixed variables to the tests without the prefix, so the tests see `RECORD_PICTURES=1` and write into `IosSpmDemoTests/Pictures/References/` in the source tree. A recording run fails every picture test on purpose; run again without the variable to compare, then commit the PNGs. A brand-new reference (a new picture test) only lands in the test bundle after `xcodegen generate`, because the project lists each file; re-recording an existing one needs no regeneration.

## Which curated templates target this fixture

- `ios-pr-gate` — `requires_when: { pods: true }` drops the deps step, leaving build + test green against this fixture.
- `ui-fidelity` — renders the `Screens` views from `DesignKit/` and pairs each with an uploaded reference image. Exercises real SwiftPM dependency resolution via the package's single pinned dependency.
- `ios-coverage` (future) — same shape, coverage flag set.

## Properties

- Small hand-written source (the `.xcodeproj` is generated).
- A few-minute clean build on the standard macOS runner.
- The app target has no external dependencies. `DesignKit/` pins exactly one ([apple/swift-numerics](https://github.com/apple/swift-numerics) `1.1.1`, `Package.resolved` committed) so dependency resolution performs a real fetch.
- Single scheme (`IosSpmDemo`).
- Two test targets (`IosSpmDemoTests`, `IosSpmDemoUITests`), both in the scheme's Test action.
