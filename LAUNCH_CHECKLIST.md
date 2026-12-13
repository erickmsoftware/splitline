# SPLITLINE — Release & Store Submission Checklist

Follow these steps in order using your **Apple Developer** and **Garmin Developer** accounts.

---

## 1. Live Marketing & Legal URLs (`site/` → GitHub Pages)
Both Apple App Store Connect and Garmin Connect IQ require live HTTPS URLs for Privacy Policy, Terms of Use, and Support:
- **Marketing / Overview:** `https://erickmsoftware.github.io/splitline/`
- **Privacy Policy:** `https://erickmsoftware.github.io/splitline/privacy.html`
- **Terms of Use:** `https://erickmsoftware.github.io/splitline/terms.html`
- **Support:** `https://erickmsoftware.github.io/splitline/support.html`

---

## 2. Garmin Connect IQ Beta Test & Store Submission
1. Open the Garmin Connect IQ Developer Portal (`https://apps.garmin.com/developer/upload`).
2. Upload `garmin-app/dist/Splitline.iq` (built across all 22 AMOLED target devices).
3. Mark it as a **Beta App** first so only your Garmin account can install it wirelessly via the Connect IQ mobile app.
4. Test a quick simulation on your Garmin watch:
   - Confirm `LAP / BACK` advances cleanly through `R1 → TZ1 → SK`.
   - Confirm `START / ENTER` opens Pause / Undo Last Split / Save & Exit / Discard.
   - Save a short test session and verify `Splitline Stage`, `Roxzone Total`, and `Compromised Drift` appear in Garmin Connect, then export or open `.FIT` in Splitline iOS.
5. Switch listing to **Public**, upload graphics from `store-assets/connect-iq/`:
   - Hero Icon: `hero_500x500.png` (`500×500`)
   - Feature Banner: `feature_banner_1440x720.png` (`1440×720`)
   - Watch Screenshots: `screenshot_01_chrono.png`, `screenshot_02_pace_hr.png`, `screenshot_03_ledger.png` (`454×454`)
6. Paste copy and the transparent iOS companion subscription disclosure from `STORE_LISTING.md`.

---

## 3. Optional Direct Garmin Wireless Push (`ConnectIQ.xcframework`)
If you want one-tap Bluetooth plan push from iPhone → Garmin Connect Mobile → Watch:
```bash
./scripts/fetch_garmin_ios_sdk.sh
```
Add the printed `ConnectIQ` local package lines to `project.yml` and run `xcodegen generate`. (`GarminCompanionBridge.swift`, `splitline-ciq://` URL routing, and `LSApplicationQueriesSchemes: [gcm-ciq]` are already wired.)

---

## 4. Apple Developer Portal & App Store Connect
1. **Enroll in the Apple Small Business Program** (15% App Store commission instead of 30%).
2. **Identifiers (`developer.apple.com`):**
   - `group.com.splitline.app` (App Group)
   - `com.erickmurillo.splitline` (enable **HealthKit** + **App Groups**)
   - `com.erickmurillo.splitline.watchkitapp` (enable **HealthKit**)
   - `com.erickmurillo.splitline.widgets` (enable **App Groups**)
3. **App Store Connect (`appstoreconnect.apple.com`):**
   - Create app `com.erickmurillo.splitline` using metadata, 100-char keywords, and review notes from `STORE_LISTING.md`.
   - Upload the 6 framed 6.9" slides (`1320×2868`) from `store-assets/app-store/` (`01_command_deck.png` through `06_dual_watch.png`).
   - Under **Subscriptions**, create group **Splitline Pro** with:
     - `com.erickmurillo.splitline.pro.annual` (**$79.99/yr**, 7-day introductory free trial)
     - `com.erickmurillo.splitline.pro.monthly` (**$12.99/mo**)
   - Attach your live Privacy Policy and Terms of Use URLs from Step 1.
4. **Xcode Archive & TestFlight:**
   - Open `Splitline.xcodeproj`, select your Team under **Signing & Capabilities** on `Splitline`, `SplitlineWatch`, and `SplitlineWidgets`.
   - Archive (`Product → Archive`) and upload to **TestFlight** to verify real HealthKit HRV, Apple Watch `HKWorkoutSession`, Dynamic Island Live Activities, Home Screen Widgets, and Sandbox StoreKit purchases before submitting for App Review.
