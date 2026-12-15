# SPLITLINE — App Store & Connect IQ Store Launch Kit

---

## 0. Hosted Store & Legal URLs (GitHub Pages)
- **Marketing URL:** `https://erickmsoftware.github.io/splitline/`
- **Privacy Policy URL:** `https://erickmsoftware.github.io/splitline/privacy.html`
- **Terms of Use (EULA) URL:** `https://erickmsoftware.github.io/splitline/terms.html`
- **Support URL:** `https://erickmsoftware.github.io/splitline/support.html`

---

## 1. Apple App Store Listing (`com.erickmurillo.splitline`)

### App Name (28 / 30 chars)
`Splitline: Hybrid Race Coach`

### Subtitle (28 / 30 chars)
`Splits, Pacer & Rox Training`

### Promotional Text (168 / 170 chars)
`First-principles hybrid racing OS: compromised run drift analytics, 8-station visual form guides, Apple Health readiness, Ghost PR watch pacing & voice workout logging.`

### Categories
- **Primary:** Health & Fitness
- **Secondary:** Sports

### Keywords (99 / 100 chars — strict zero-trademark list)
`fitness,running,sled,skierg,row,erg,wallball,wod,interval,timer,workout,watch,hrv,vo2max,endurance`

### Pricing & Subscription Tier (`Splitline Pro`)
- **Annual Plan (`com.erickmurillo.splitline.pro.annual`):** `$79.99 / year` — Includes a **7-day free trial**
- **Monthly Plan (`com.erickmurillo.splitline.pro.monthly`):** `$12.99 / month`

### App Store Description
```
Splitline is the precision execution and physiology OS for hybrid endurance athletes combining 8× 1 km runs, transition zones, and 8 functional stations across iPhone, Apple Watch, and Garmin Connect IQ.

PACING & DUAL-WATCH EXECUTION
• Target-calibrated 24-stage race architecture (Runs 1–8, Roxzone Transitions, SkiErg, Sled Push, Sled Pull, Burpee Broad Jumps, RowErg, Farmers Carry, Sandbag Lunges, Wall Balls)
• Custom division weights (Open, Pro, Doubles, Relay) in Metric (km/kg) or Imperial (mi/lb)
• Live Ghost PR Pacer & Structured Daily Workout sync directly to Apple Watch & Garmin

FIRST-PRINCIPLES PHYSIOLOGY & BIOMETRICS
• Intensity-weighted TRIMP, Acute-to-Chronic Workload Ratio (ACWR), and 80/20 Polarized Zone Audit
• Eccentric Quad Recovery tracker & rolling 30-day HRV/RHR/Sleep readiness from Apple Health
• 1-Tap Adaptive Workout Swap pushes recovery-safe Zone 2 adjustments straight to your watch
• Cardiac Decoupling (Speed ÷ HR Efficiency Factor) separates aerobic drift from local quad fade
• "Cheapest Minutes" ROI ranks where to reclaim 2–5 minutes first
• Body-weight and sweat-rate calibrated race fueling, sodium, fluid & caffeine gates

STATION FORM GUIDES & ON-DEVICE AI
• Interactive biomechanics plates & Pass vs. No-Rep judge schematics for all 8 stations
• 1-tap Voice Workout Logger turns natural speech into structured splits and load history
• Private on-device morning physiology briefings + iCloud & JSON workout backup

SUBSCRIPTION TERMS & LEGAL
Splitline offers Splitline Pro via auto-renewable Annual ($79.99/yr with 7-day free trial where eligible) and Monthly ($12.99/mo) subscriptions. Payment is charged to your Apple Account at confirmation of purchase and renews automatically unless cancelled at least 24 hours before the end of the current period. Manage or cancel anytime in Apple Account Settings.
• Terms of Use (EULA): https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
• Splitline Terms of Use: https://erickmsoftware.github.io/splitline/terms.html
• Privacy Policy: https://erickmsoftware.github.io/splitline/privacy.html
```

### App Review Notes (For Apple App Store Review)
- **Subscription & EULA Links:** Functional Terms of Use (Apple Standard EULA + Splitline Terms) and Privacy Policy links are included directly in the App Store Description (`SUBSCRIPTION TERMS & LEGAL`), inside `PaywallView`, and in Settings.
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
