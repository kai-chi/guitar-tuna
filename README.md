# Guitar Tuna

A minimal iPhone guitar tuner and metronome (SwiftUI, iOS 18+).

- **Tuner**: needle gauge (±50 cents), note name with octave, and frequency. YIN pitch detection on the microphone.
- **Metronome**: 30–500 BPM via slider, −/+ buttons, tap tempo, or keypad (tap the number). Time signatures 1/4–12/8, accents, subdivisions. Sample-accurate clicks that keep playing with the screen locked.

## Setup

The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
xcodegen generate
open GuitarTuna.xcodeproj
```

To run on a device, pick your team under Signing & Capabilities (or set `DEVELOPMENT_TEAM` in `project.yml` so it survives regeneration).

## Tests

```bash
xcodebuild -project GuitarTuna.xcodeproj -scheme GuitarTuna \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
```

## App icon

Drawn in code from the app's `TunaShape`. Regenerate with `scripts/make_icon.sh`.
