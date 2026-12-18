# BigMilkTune — Apple App Store Connect Submission Guide (v1.2.0)

## 1. App Identity
- **App Name:** `BigMilkTune`
- **Bundle Identifier:** `com.bigmilk.tune`
- **SKU:** `bigmilktune-ios`
- **Version:** `1.2.0` (`Build 1`)
- **Minimum OS:** iOS 15.0 / iPadOS 15.0 (iPhone 6s+, iPad Air 2+, iPad mini 4+, all modern iPhone/iPad & Apple Silicon Mac) · watchOS 9.0+ (Apple Watch Series 4+)
- **Primary Category:** Music
- **Secondary Category:** Utilities
- **Price:** Free (Tier 0)
- **Age Rating:** `4+` (No objectionable content, no user-generated content, no internet access)

---

## 2. App Store Listing Copy — English (`en-US`)

### Name (max 30 chars — 11 chars)
```
BigMilkTune
```

### Subtitle (max 30 chars — 30 chars)
```
String Tuner & Haptic Beat Pro
```

### Promotional Text (max 170 chars)
```
Tune 11 string instruments (35 tunings + Chromatic) and practice with a zero-drift haptic metronome on iPhone and iPad — 100% free, offline, and ad-free.
```

### Keywords (max 100 chars — 99 chars)
```
guitar,tuner,metronome,bass,ukulele,banjo,violin,cello,mandolin,cavaquinho,viola,chromatic,pitch,bpm
```

### Description (max 4000 chars)
```
BigMilkTune puts a fast, studio-grade multi-instrument string tuner and sample-accurate haptic metronome on your iPhone and iPad — completely free, 100% offline, and ad-free.

Designed with a high-contrast dark OLED interface, 1-tap instrument switching, adaptive iPhone and iPad layouts, and real-time YIN pitch detection, BigMilkTune lets you tune virtually any string instrument and practice rhythm anywhere.

MULTI-INSTRUMENT STRING TUNER (11 INSTRUMENTS + CHROMATIC · 35 TUNINGS)
• Real-time YIN pitch detection (28 Hz – 1600 Hz) with iOS Measurement audio mode so low bass strings (5-string Bass B0 at 30.9 Hz) and high strings (Violin & Cavaquinho E5 at 659.3 Hz) lock in accurately
• Curved studio arc gauge with ±5 cent emerald-green sweet spot and haptic confirmation when in tune
• Tap any string to hear an instrument-matched synthesized reference tone and lock onto that target string

SUPPORTED INSTRUMENTS & TUNINGS
• Electric Guitar: Standard, Drop D, Eb (Half-Step Down), D Standard, Drop C, 7-String Standard
• Acoustic Guitar: Standard, Drop D, Open G, Open D, DADGAD, Open C
• Bass Guitar: 4-String Standard (E-A-D-G), 4-String Drop D, 4-String Eb, 5-String Standard (B-E-A-D-G)
• Ukulele: Standard High-G (G-C-E-A), Low-G, Baritone (D-G-B-E), Traditional D Tuning
• Banjo: 5-String Open G, 5-String Double C, 5-String Open D, 4-String Tenor Jazz
• Cavaquinho: Brazilian Standard (D-G-B-D), Portuguese Standard (D-G-B-E), C Tuning (Minho)
• Viola Caipira (10-String / 5 Courses): Cebolao in D, Cebolao in E, Rio Abaixo (Open G)
• Classical Viola: Standard (C-G-D-A)
• Violin: Standard (G-D-A-E)
• Mandolin (8-String / 4 Courses): Standard (G-D-A-E)
• Cello: Standard (C-G-D-A)
• Chromatic Mode: All 12 notes (28 Hz – 1600 Hz)

SAMPLE-ACCURATE HAPTIC METRONOME
• CoreAudio real-time PCM engine with zero drift (30 – 240 BPM)
• Adjust BPM via slider, −5/−1/+1/+5 buttons, or Tap Tempo
• Time signatures: 2/4, 3/4, 4/4, 5/4, 6/8, 7/8, and Free
• Subdivisions: Quarter (1x), Eighth (2x), Triplet (3x), Sixteenth (4x)
• 4 sound presets: Classic woodblock, Digital Click, Drum rim/hi-hat, and Silent (visual + haptic only)
• Configurable beat-1 accent and haptic pulse

PRIVACY FIRST
• 100% free, no ads, no accounts, no tracking, works completely offline
• Microphone audio is analyzed strictly on-device in volatile memory and is never recorded or transmitted
```

### What's New in Version 1.2.0
```
Initial Apple release of BigMilkTune for iPhone & iPad!
• 11 string instruments + Chromatic (35 tunings): Electric Guitar (6 & 7-string), Acoustic Guitar, Bass (4 & 5-string), Ukulele, Banjo, Cavaquinho, Viola Caipira, Classical Viola, Violin, Mandolin, and Cello
• Native CoreAudio & AVAudioEngine YIN pitch detection (28 Hz – 1600 Hz)
• Instrument-matched reference tones and sample-accurate haptic metronome (30 – 240 BPM)
```

---

## 3. App Privacy & App Review Checklist

- **App Privacy ("Nutrition Label"):**
  - *Do you or your third-party partners collect data from this app?* → **No, we do not collect data from this app.**
- **Privacy Policy URL:**
  - `https://fernandofei.github.io/BigMilkTuneApple/privacy-policy.html`
- **Export Compliance (`ITSAppUsesNonExemptEncryption`):**
  - Already set to `NO` in `App/Resources/Info.plist`.
- **App Review Notes (optional helpful note):**
  - *"BigMilkTune is a 100% offline musical instrument tuner and metronome. Microphone permission is used exclusively for real-time on-device pitch detection while the Tuner tab is open. No account or login is required."*

---

## 4. Building & Uploading to TestFlight / App Store via Xcode

1. Open `BigMilkTuneApple.xcodeproj` in **Xcode**.
2. Select the `BigMilkTuneApple` target → **Signing & Capabilities** → select your **Apple Developer Team** (Xcode automatically manages signing for `com.bigmilk.tune`).
3. Set the destination to **Any iOS Device (arm64)**.
4. Menu: **Product → Archive**.
5. In the **Organizer** window, click **Distribute App → App Store Connect → Upload** to publish to **TestFlight** (up to 10,000 external testers on iPhone & iPad!) and **App Store**.
