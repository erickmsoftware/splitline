# SPLITLINE — Hybrid Athlete & Race-Day Execution OS

Cross-platform race pacing, compromised-run analytics, and live wrist execution suite for **iPhone (iOS 18+)**, **Apple Watch (watchOS 11+)**, **WidgetKit / Dynamic Island**, and **Garmin Connect IQ (System 8/9 AMOLED)**.

---

## Architecture

| Layer | Path | Purpose |
| :--- | :--- | :--- |
| **Shared Core** | `Packages/SplitlineCore` | Pure Swift 6 domain models, `PacingEngine`, `CompromisedDriftAnalyzer`, `RaceComparisonEngine`, `ConcurrentLoadEngine`, `DebriefEngine`, binary `GarminFITParser`/`GarminFITWriter`, `WatchSyncCodec`, `SplitlineLiveAttributes`, and optional `GeminiCoachingClient` |
| **iOS App** | `AppleApp/Splitline` | SwiftUI Swiss-chrono instrument UI (`Onboarding`, `Today`, `Race Plan`, `Splits`, `Head-to-Head Compare`, `Watches`), live race HUD, `LiveActivityManager`, Swift Charts drift & overlay curves, PNG Split Card renderer, HealthKit, WatchConnectivity, and StoreKit 2 |
| **Widgets & Live Activities** | `AppleApp/SplitlineWidgets` | Dynamic Island + Lock Screen `ActivityConfiguration` live race timer and Small/Medium Home Screen countdown & 7-day concurrent strain widgets |
| **watchOS App** | `AppleApp/SplitlineWatch` | Standalone & companion watchOS 11 app with `HKWorkoutSession` live HR, `WCSession` plan caching, 3-page race HUD, Undo Last Split, and tactile stage haptics |
| **Garmin Connect IQ** | `garmin-app/` | Monkey C (`-l 2 -w`) watch-app with `ActivityRecording`, custom `FitContributor` stage/Roxzone/drift FIT fields, `UserProfile` 5-zone HR bar, physical-button controls (`KEY_LAP`/`KEY_ESC`), and iOS companion message listener |
| **Launch & Store Assets** | `STORE_LISTING.md`, `PRIVACY.md`, `LAUNCH_CHECKLIST.md`, `store-assets/` | App Store (`1320×2868`) & Connect IQ (`1440×720`, `500×500`, `454×454`) framed graphics, store copy, review disclosures, and release runbook |
| **Marketing & Legal Site** | `site/` | Static Swiss-chrono landing page plus hosted `privacy.html`, `terms.html`, and `support.html` ready for Cloudflare/GitHub Pages |
| **Brand & SDK Scripts** | `scripts/generate_icons.py`, `scripts/generate_store_assets.swift`, `scripts/fetch_garmin_ios_sdk.sh` | Procedural icon generator, AppKit store graphics renderer, and optional `ConnectIQ.xcframework` fetcher |

---

## Apple Setup (iOS + watchOS + Widgets + StoreKit 2)

1. Open `/Users/erickmurillo/.gemini/antigravity/scratch/splitline/Splitline.xcodeproj` in Xcode (or regenerate any time from `project.yml` via `xcodegen generate`).
2. Select your Apple Developer Team under **Signing & Capabilities** for `Splitline`, `SplitlineWatch`, and `SplitlineWidgets`. *(Optional for live Home Screen Widget sync on physical devices: enable App Group `group.com.splitline.app` on both `Splitline` and `SplitlineWidgets`.)*
3. `AppleApp/Splitline.storekit` is wired into the `Splitline` scheme for local StoreKit 2 testing (`com.erickmurillo.splitline.pro.annual` at \$79.99/yr with 7-day trial, `com.erickmurillo.splitline.pro.monthly` at \$12.99/mo).
4. Optional: Add a Gemini API key in **Watches → Gemini API Key (Optional)** (saved in iOS Keychain) to enable live Gemini deep-pass debriefs; without a key, the built-in deterministic `DebriefEngine` handles all diagnostics offline.

### CLI Build & Test Commands

```bash
# Shared SwiftPM unit tests
swift test --disable-sandbox --package-path Packages/SplitlineCore

# iOS + embedded watchOS + WidgetKit simulator build
xcodebuild -project Splitline.xcodeproj -scheme Splitline -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build

# Standalone watchOS simulator build
xcodebuild -project Splitline.xcodeproj -scheme SplitlineWatch -destination 'generic/platform=watchOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

---

## Garmin Connect IQ Setup (Sideload, Simulator & Store Export)

The Connect IQ project targets 20 flagship AMOLED devices (`fr970`, `fenix8*`, `fenix9*`, `fr570*`, `fr170*`, `marq3`, `venu4*`, `vivoactive6`, `approachs72*`, `fenixe`).

```bash
# Build .prg for Forerunner 970 (or pass --device fenix847mm)
./garmin-app/build.sh

# Launch in the Garmin Connect IQ Simulator
./garmin-app/build.sh --sim

# Export signed multi-device .iq bundle for Connect IQ Store / Beta Apps
./garmin-app/build.sh --export-iq
```

Generated artifacts live in `garmin-app/dist/` (`Splitline-fr970.prg` and `Splitline.iq`), while `garmin-app/developer_key.der` is auto-generated locally and gitignored.
