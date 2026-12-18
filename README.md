# Speedy Circles

A native iOS game in SwiftUI, and a sample that your coding agent in Linux can build and test
using Limrun with remote Xcode & iOS simulator.

Pick a time limit (2.0s, 3.0s or 5.0s) and tap Start. Tap the circle before the countdown runs
out: each hit scores a point, and the circle shrinks, changes color, jumps to a new spot and
resets the countdown. Miss, and the game shows your final score and a Retry button that returns
to the start screen. The circle never shrinks below Apple's 44 pt minimum hit target and always
stays inside the play area.

## Setup

First, you need to get an API key from [Limrun Console](https://console.limrun.com).

```bash
export LIM_API_KEY=lim_....
```

Install `lim` CLI.

```bash
npm install --global lim
```

That's it! Now, make sure to recognize the skills stored in `.agents/skills` folder
so you know how to use the `lim` CLI to build and test iOS apps.

## Drive the app

Build it, attach a simulator, start a game, and score a point:

```bash
lim xcode build .
lim ios create --attach
lim ios ax tap --ax-unique-id startButton
lim ios ax tap --ax-unique-id circle
lim ios ax tree --json | grep -A2 '"score"'
lim ios app-log com.limrun.sample-native --tail 50 | grep '\[speedy\]'
```

The score reads `1`, and the app logs `[speedy] hit, score 1`. Stop tapping and the game ends
when the countdown runs out (`[speedy] game over, final score 1`).

| Element | Identifier |
| --- | --- |
| Time limit picker (segments labeled `2.0s`, `3.0s`, `5.0s`) | `timeLimitPicker` |
| Start button | `startButton` |
| Circle | `circle` |
| Score (value is the score) | `score` |
| Time left (value is the countdown) | `timeLeft` |
| Final score (value is the score) | `finalScore` |
| Retry button | `retryButton` |

## Local Builds

If you're on macOS with access to Xcode, you can get a simulator build of this
project and upload to Limrun Asset Storage so that you can get simulators
with this app pre-installed.

Build with the following command:
```bash
xcodebuild -project sample-native-app.xcodeproj \
  -scheme sample-native-app \
  -sdk iphonesimulator \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build \
  build
```

Once completed, archive the `.app` folder.
```bash
tar -czf sample-native-app.app.tar.gz \
  -C build/Build/Products/Debug-iphonesimulator \
  sample-native-app.app
```

Push to Limrun Asset Storage.
```bash
lim asset push sample-native-app.app.tar.gz
```

Now you can use it in your iOS instances!

```bash
lim ios create --install-asset sample-native-app.app.tar.gz
```

## Run the tests

The scheme has a unit test target with Swift Testing cases for the game rules and the game model,
and a UI test target that plays a round.

```bash
lim xcode test . --scheme sample-native-app
```

The command builds the tests, runs them on the simulator, and prints one line per test case.
It exits non-zero when a test fails.

### Keep a result bundle with coverage

Add `--result-bundle` to download Xcode's `.xcresult` bundle and `--coverage` to collect line
coverage. Both need `lim` 0.53.0 or later.

```bash
lim xcode test . --scheme sample-native-app --result-bundle Tests.xcresult --coverage
```

To rerun one test suite, skip the build. The command reuses the last test build, so it takes
no path or scheme:

```bash
lim xcode test --without-building \
  --only-testing sample-native-appTests/GameRulesTests \
  --result-bundle GameRules.xcresult --coverage
```

Read a bundle on a Mac with the tools that ship with Xcode:

```bash
# Test counts and failures
xcrun xcresulttool get test-results summary --path Tests.xcresult

# Line coverage per target and file
xcrun xccov view --report Tests.xcresult

# The screenshot that the UI test attaches
xcrun xcresulttool export attachments --path Tests.xcresult --output-path attachments
```

See [Run XCTest suites](https://docs.limrun.com/testing/xctest) for every option.
