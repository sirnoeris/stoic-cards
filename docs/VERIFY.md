# Stoic — Verification

Run these checks from a Mac with Xcode and an iPhone Simulator.

## Canon and unit tests

```bash
cd ios/StoicCore
swift test
```

Expect 56 passages, unique IDs/quotes/citations, required fields including `shortQuote` (≤ 65 characters with ending punctuation), `shortAuthorName` mapping, deterministic daily selection across 365 days, 2-hour rotating widget timelines, random notification plans, and passing streak / spaced-return tests.

## Simulator build

```bash
cd ios
xcodegen generate
xcodebuild -scheme Stoic -destination 'platform=iOS Simulator,name=iPhone 27.2' -configuration Debug build
xcodebuild -scheme StoicWidgets -destination 'platform=iOS Simulator,name=iPhone 27.2' -configuration Debug build
```

Signing is automatic. Do not commit `DEVELOPMENT_TEAM`. For a device build, pass `DEVELOPMENT_TEAM=...` on the command line.

## UI tests

```bash
xcodebuild -scheme Stoic -destination 'platform=iOS Simulator,name=iPhone 27.2' -only-testing:StoicUITests test
```

Run the suite twice back-to-back. A test that passes only once is flaky.

## Screenshots

```bash
xcrun simctl ui booted appearance light
xcrun simctl io booted screenshot today-light.png
```

Capture Today in light and dark mode, the expanded meaning view, Library, and Settings.
