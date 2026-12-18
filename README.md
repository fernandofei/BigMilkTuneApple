<h1 align="center">BigMilkTune for Apple (iPhone, iPad &amp; Apple Watch)</h1>

<p align="center">
  <strong>Multi-Instrument String Tuner &amp; Sample-Accurate Haptic Metronome for iOS, iPadOS &amp; watchOS</strong><br/>
  11 String Instruments + Chromatic · 35 Tunings · 100% Free · Open Source · No Ads · 100% Offline
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS%20%26%20iPadOS-15.0%2B-007AFF?style=flat-square&logo=apple&logoColor=white" alt="iOS & iPadOS 15+" />
  <img src="https://img.shields.io/badge/watchOS-9.0%2B-2EE57D?style=flat-square&logo=apple&logoColor=white" alt="watchOS 9+" />
  <img src="https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AVAudioEngine-FA7343?style=flat-square&logo=swift&logoColor=white" alt="Swift" />
  <img src="https://img.shields.io/badge/Version-1.2.0-D91E3A?style=flat-square" alt="Version 1.2.0" />
  <img src="https://img.shields.io/badge/License-MIT-blue?style=flat-square" alt="MIT License" />
</p>

---

**BigMilkTuneApple** is the native Swift & SwiftUI edition of **BigMilkTune** for **iPhone**, **iPad**, **Apple Watch**, and **Apple Silicon Macs (Designed for iPad)**. It shares the exact DSP architecture, tuning library, and studio dark OLED interface of the Android & Wear OS release, rebuilt natively on top of Apple's **AVAudioEngine**, **CoreAudio**, and **SwiftUI**.

## iPhone, iPad & Apple Watch Screenshots

| iPhone | iPad (Studio Full-Screen) | Apple Watch |
| :---: | :---: | :---: |
| <img src="app-store/screenshots/iphone-tuner.png" width="190" /> | <img src="app-store/screenshots/ipad-tuner.png" width="340" /> | <img src="app-store/screenshots/watch-home.png" width="165" /> |

## Supported Instruments & Tunings (35 Presets)

| Instrument | Strings / Courses | Built-in Tunings |
| :--- | :--- | :--- |
| **Electric Guitar** | 6 & 7-string | Standard (`E A D G B e`), Drop D, Eb (Half-Step Down), D Standard, Drop C, 7-String Standard (`B E A D G B e`) |
| **Acoustic Guitar** | 6-string | Standard, Drop D, Open G, Open D, DADGAD, Open C |
| **Bass Guitar** | 4 & 5-string | 4-String Standard (`E1 A1 D2 G2`), 4-String Drop D, 4-String Eb, 5-String Standard (`B0 E1 A1 D2 G2`) |
| **Ukulele** | 4-string | Standard High-G (`G4 C4 E4 A4`), Low-G (`G3 C4 E4 A4`), Baritone (`D3 G3 B3 E4`), Traditional D Tuning |
| **Banjo** | 4 & 5-string | 5-String Open G (`g4 D3 G3 B3 D4`), 5-String Double C, 5-String Open D, 4-String Tenor Jazz (`C3 G3 D4 A4`) |
| **Cavaquinho** | 4-string | Brazilian Standard (`D4 G4 B4 D5`), Portuguese Standard (`D4 G4 B4 E5`), C Tuning / Minho (`C4 G4 A4 D5`) |
| **Viola Caipira** | 10-string (5 courses) | Cebolao in D (`A2 D3 F#3 A3 D4`), Cebolao in E (`B2 E3 G#3 B3 E4`), Rio Abaixo / Open G (`G2 D3 G3 B3 D4`) |
| **Classical Viola** | 4-string bowed | Standard (`C3 G3 D4 A4`) |
| **Violin** | 4-string bowed | Standard (`G3 D4 A4 E5`) |
| **Mandolin** | 8-string (4 courses) | Standard (`G3 D4 A4 E5`) |
| **Cello** | 4-string bowed | Standard (`C2 G2 D3 A3`) |
| **Chromatic** | Universal | All 12 notes (`28 Hz – 1600 Hz`) |

---

## Features

### Multi-Instrument String Tuner
- **Adaptive YIN Pitch Detection (`AVAudioEngine`, `44.1 kHz / 48 kHz`, `27.5 Hz – 1600 Hz`):** Uses `.measurement` audio session mode so iOS does not high-pass filter low bass strings (`B0 = 30.87 Hz`, `E1 = 41.20 Hz`), with automatic 2× decimation for bass instruments, 3-sample median filtering, and fast string-switch smoothing.
- **Studio Curved Arc Gauge:** Smooth spring-animated `-50¢` to `+50¢` visual gauge with a glowing emerald-green `±5¢` sweet spot and `UINotificationFeedbackGenerator` haptic confirmation when locked in tune.
- **Instrument-Matched Reference Tones + String Lock:** Tap any string to hear a synthesized reference tone tailored to the instrument (plucked electric, acoustic, bright, harmonic-enhanced bass for iPhone/iPad speakers, or bowed string) and lock onto that target string.

### Sample-Accurate Haptic Metronome
- **Real-Time CoreAudio Render Thread (`AVAudioSourceNode`):** Zero-drift PCM synthesis from **30 to 240 BPM**.
- **Flexible Controls:** BPM slider, `−5/−1/+1/+5`, **Tap Tempo**, 7 time signatures (`2/4` – `7/8` & `Free`), 4 subdivisions (`1x` – `4x`), 4 sound presets (`Classic` woodblock, `Click`, `Drum` rimshot/hi-hat, `Silent`), beat-1 accent, and haptic feedback.

### Adaptive iPhone, iPad & Apple Watch Support
- **iOS & iPadOS 15.0+** — supports older and modern iPads (iPad Air 2, iPad mini 4, iPad Pro 1st gen+, iPad 5th gen+) and iPhones (iPhone 6s / 7 / 8 / SE through the latest models), with scaled-up studio typography and controls on iPad (portrait, landscape, Split View) and Apple Silicon Macs.
- **watchOS 9.0+** — standalone Apple Watch app compatible with Series 4 through Ultra, featuring Digital Crown BPM control and native wrist haptics.
- Screen stays awake automatically while tuning or running the metronome.

---

## Project Structure

- `Packages/BigMilkTuneCore/` — Pure Swift package containing `YinPitchDetector`, `TuningPresets` (35 tunings), `TunerEngine`, `ToneGenerator`, `MetronomeEngine`, `BigMilkTuneViewModel`, and `BigMilkTuneCoreTests`.
- `App/` — SwiftUI universal iPhone & iPad app (`BigMilkTuneApp`, `TunerView`, `MetronomeView`, `AboutView`, `BigMilkTheme`, `Assets.xcassets`, `Info.plist`).
- `WatchApp/` — Standalone Apple Watch app (`watchOS 9+`, `BigMilkTuneWatchApp`, `WatchHomeView`, `WatchTunerView`, `WatchInstrumentPickerView`, `WatchMetronomeView` with Digital Crown BPM control, `WatchAboutView`).
- `BigMilkTuneApple.xcodeproj` — Ready-to-open Xcode project with both `BigMilkTuneApple` (iPhone/iPad) and `BigMilkTuneWatch` (Apple Watch) schemes.
- `app-store/` — App Store Connect listing copy, keywords, review notes, and submission checklist.
- `docs/` — Standalone Privacy Policy (`privacy-policy.html`).

---

## Build & Test

```bash
# 1. Run Swift unit tests (verifies all 11 instruments & 35 tunings at 44.1 kHz and 48 kHz)
cd Packages/BigMilkTuneCore && swift test

# 2. Open in Xcode to run on your iPhone, iPad, or Simulator
open BigMilkTuneApple.xcodeproj

# 3. Build Release for iOS/iPadOS and watchOS from the command line
xcodebuild -project BigMilkTuneApple.xcodeproj -scheme BigMilkTuneApple -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project BigMilkTuneApple.xcodeproj -scheme BigMilkTuneWatch -configuration Release -sdk watchos -destination 'generic/platform=watchOS' CODE_SIGNING_ALLOWED=NO build
```

---

## Privacy

BigMilkTune works **100% offline** with zero ads, zero analytics, and zero data collection. Microphone audio is analyzed strictly on-device in volatile memory and is never recorded or transmitted.

## Author & License

Created by **Fernando Morgado Leitao**.  
Released under the [MIT License](LICENSE).
