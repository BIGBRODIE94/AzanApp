# Azan — Prayer Time & Adhan App for iOS

Islamic prayer time reminders with Adhan playback for iPhone. **Works for any city worldwide.**

## Features

- **Prayer times worldwide** — Search and select any city, or use your current location
- **10 calculation methods** — ISNA, Moonsighting Committee, Muslim World League, Egyptian, Karachi, Umm al-Qura, Dubai, Singapore, Tehran, Turkey
- **Intro/onboarding** — Clean 3-screen intro on first launch
- **Local notifications** at each prayer time (Fajr, Dhuhr, Asr, Maghrib, Isha)
- **Adhan audio** playback (Athan Makkah)
- **Test playback** button to hear the Adhan anytime

## Requirements

- Xcode 15+
- iOS 17+
- Mac with Apple Silicon or Intel

## Setup & Build

1. Open `AzanApp.xcodeproj` in Xcode (double-click or `open AzanApp.xcodeproj`).
2. Wait for Xcode to resolve the Adhan Swift package.
3. Select your development team in **Signing & Capabilities**.
4. Choose a simulator or connected iPhone.
5. Press **Run** (⌘R).

## Project structure

```
AzanApp/
├── AzanAppApp.swift      # App entry point
├── ContentView.swift     # Main screen with prayer times
├── SettingsView.swift    # Settings
├── Models/
│   └── PrayerTime.swift
├── Managers/
│   ├── PrayerManager.swift        # Prayer times & coordination
│   ├── NotificationManager.swift  # Local notifications
│   └── AudioManager.swift         # Adhan playback
├── azan.mp3              # Bundled Adhan audio
├── Assets.xcassets
└── Info.plist
```

## Dependencies

- [Adhan Swift](https://github.com/batoulapps/adhan-swift) — prayer time calculations (Swift Package Manager)

## App Store submission

1. Create an [Apple Developer](https://developer.apple.com) account.
2. Configure signing and capabilities in Xcode.
3. Archive the app: **Product → Archive**.
4. Upload via **Organizer** or App Store Connect.
5. Complete app metadata, screenshots, and description in App Store Connect.
6. Submit for review.
