# SPLITLINE — App Store & Connect IQ Store Launch Kit

---

## 0. Hosted Store & Legal URLs (GitHub Pages)
- **Marketing URL:** `https://erickmsoftware.github.io/splitline/`
- **Privacy Policy URL:** `https://erickmsoftware.github.io/splitline/privacy.html`
- **Terms of Use (EULA) URL:** `https://erickmsoftware.github.io/splitline/terms.html`
- **Support URL:** `https://erickmsoftware.github.io/splitline/support.html`

---

## 1. Apple App Store Listing (`com.erickmurillo.splitline`)

### App Name (30 chars max)
`Splitline: Hybrid Race Pacing`

### Subtitle (30 chars max)
`Garmin & Apple Watch Splits`

### Promotional Text (170 chars max)
`Dial in your 24-stage hybrid race splits, track compromised run drift after heavy sleds and lunges, and sync live wrist pacing to both Garmin and Apple Watch.`

### Categories
- **Primary:** Health & Fitness
- **Secondary:** Sports

### Keywords (100 chars max, comma-separated)
`hyrox,hybrid,garmin,pacing,running,fitness,sled,roxzone,splits,fit,workout,endurance,timer,hrv`

### Pricing & Subscription Tier (`Splitline Pro`)
- **Annual Plan (`com.erickmurillo.splitline.pro.annual`):** `$79.99 / year` — Includes a **7-day free trial**
- **Monthly Plan (`com.erickmurillo.splitline.pro.monthly`):** `$12.99 / month`

### App Store Description
```
SPLITLINE is the race-day execution operating system built specifically for hybrid endurance athletes racing across 8× 1 km runs and 8 functional workout stations.

Stop guessing your pacing after heavy Sled Push, Burpee Broad Jumps, or Sandbag Lunges—and stop managing separate apps for your iPhone, Apple Watch, and Garmin.

PRECISION 24-STAGE PACING ENGINE
• Generate division-calibrated target splits for Open Men/Women, Pro Men/Women, Doubles, and Team Relay with exact official weights, distances, and rep counts.
• Physiological compromised-run curve models real post-station pace drift across Runs 1–8 instead of naive flat averages.
• Tap any run, station, or Roxzone gate to lock a custom target; remaining segments automatically rebalance to protect your goal finish time.

LIVE RACE HUD & DYNAMIC ISLAND
• Full-screen pitch-black timing deck with tabular monospaced digits, cumulative ahead/behind target delta, next-stage preview, and Undo Last Split safety.
• Live Activities keep your current stage timer and target delta pinned to your Lock Screen and Dynamic Island.
• Home Screen Race Countdown & Readiness widgets keep your T-minus countdown and 7-day concurrent strain visible at a glance.

DUAL-WATCH EXECUTION (APPLE WATCH + GARMIN CONNECT IQ)
• Apple Watch (watchOS 11+): Standalone & companion HUD with HKWorkoutSession heart rate zones, stage-specific haptics, and WatchConnectivity split sync.
• Garmin Connect IQ: Dedicated watch app with physical LAP-button stage advances for sweaty/chalky hands, custom FIT fields (Stage, Roxzone Total, Compromised Drift), and instant binary .FIT import/export.

COMPROMISED DRIFT & HEAD-TO-HEAD ANALYTICS
• Interactive Swift Charts plot Run 1–8 pace fade against your fresh Run 1 baseline and identify the exact station triggering your biggest leak.
• Head-to-Head Comparison overlays two races stage-by-stage to show net gains across runs, stations, and Roxzone transitions.
• Export high-resolution Swiss-chrono Split Card PNGs or standard Garmin .FIT files.

SUBSCRIPTION TERMS
Splitline offers Splitline Pro via auto-renewable Annual ($79.99/yr with 7-day free trial) and Monthly ($12.99/mo) subscriptions. Payment is charged to your Apple ID account at confirmation of purchase and renews automatically unless cancelled at least 24 hours before the end of the current period.
```

### App Review Notes (For Apple App Store Review)
- **HealthKit Usage:** Splitline reads HRV, resting heart rate, and recent running/strength workouts locally on-device to compute the athlete's 7-day Concurrent Load & Readiness score, and writes completed hybrid sessions back to Apple Health. No health data is sold or transmitted to third-party servers.
- **StoreKit 2 Testing:** Subscriptions are configured in `AppleApp/Splitline.storekit` (`com.erickmurillo.splitline.pro.annual`, `com.erickmurillo.splitline.pro.monthly`).
- **Garmin Compatibility:** Splitline communicates with the companion Garmin Connect IQ watch app using Garmin's public Connect IQ SDK / standard binary `.FIT` activity files. No proprietary Garmin private APIs or credentials are used.
- **Optional Gemini API Key:** Users can optionally enter their own Gemini API key in Settings (stored exclusively in the iOS Keychain). Without a key, all debriefs run 100% locally via the deterministic `DebriefEngine`.

---

## 2. Garmin Connect IQ Store Listing (`garmin-app`)

### App Name
`Splitline — Hybrid Race Splits`

### App Type & Minimum API
- **Type:** Watch App (`watch-app`)
- **Minimum API:** Connect IQ 5.0.0+ (System 7/8/9 AMOLED flagships: `fr970`, `fenix8*`, `fenix9*`, `fr570*`, `fr170*`, `marq3`, `venu4*`, `vivoactive6`, `approachs72*`, `fenixe`)

### Short Description
`24-stage hybrid race pacer, physical-button split timer, Roxzone tracker & compromised run drift HUD.`

### Full Description
```
Splitline turns your Garmin AMOLED watch into a dedicated hybrid race-day split computer for 8× 1 km runs, Roxzone transitions, and 8 functional stations.

BUILT FOR SWEATY & CHALKY HANDS
• Advance cleanly through every Run, Roxzone, and Station using physical buttons (LAP / BACK)—no touchscreen required mid-race.
• Distinct vibration signatures distinguish entering Roxzone, starting a station, and starting a run.
• Configurable Roxzone alert vibrates if a transition exceeds your target threshold (default 25s).
• Press START/ENTER for Pause, Undo Last Split (rolls back accidental lap presses), Save, or Discard.

3-PAGE CIRCULAR OLED HUD
1. Primary Chrono: Stage badge, giant monospaced segment timer, cumulative ahead/behind target delta, live HR, and Next Stage preview.
2. Compromised Pace & HR Zone: Live GPS pace vs target, real-time Run 1 Compromised Drift (+/- s/km), stage distance, and a 5-zone HR bar calibrated from your Garmin UserProfile zones.
3. Split Ledger: Cumulative Roxzone total and your 4 most recent completed splits with green/ember deltas.

NATIVE FIT TELEMETRY + COMPANION APP SYNC
• Records a standard Garmin Activity with laps per stage plus custom FIT Contributor fields (Splitline Stage, Roxzone Total, Compromised Drift).
• Works 100% standalone or pairs with the Splitline iOS companion app to receive custom 24-stage pacing targets and analyze post-race compromised drift.

COMPANION APP & PRICING DISCLOSURE
The Garmin Connect IQ watch app includes standalone race timing, full/half/doubles modes, FIT recording, and on-watch drift telemetry for free. Syncing custom AI-rebalanced iPhone plans and full post-race analytics uses the optional Splitline iOS companion app, which offers Splitline Pro subscriptions ($12.99/mo or $79.99/yr) via Apple In-App Purchase.
```
