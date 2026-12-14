# Splitline ASO & Store Listing Metadata

Trademark-compliant App Store & Garmin Connect IQ Store metadata built around **Splitline: Hybrid Race Coach** and **Concept A (Split "S" Track Monogram)** branding.

---

## 1. Apple App Store Connect Metadata

### Core Search Fields
- **Home Screen Display Name (`CFBundleDisplayName`):** `Splitline`
- **App Name (28 / 30 chars):**
  ```
  Splitline: Hybrid Race Coach
  ```
- **Subtitle (28 / 30 chars):**
  ```
  Splits, Pacer & Rox Training
  ```
- **Hidden Keywords (97 / 100 chars — no spaces after commas, zero repeated words from Name/Subtitle):**
  ```
  fitness,running,sled,skierg,row,erg,wallball,wod,interval,timer,garmin,watch,hrv,vo2max,endurance
  ```

### Guideline 2.3.7 Trademark Safety Check
- Neither **App Name**, **Subtitle**, nor **Keywords** contain third-party registered trademarks (`HYROX`, `Garmin`, `Whoop`, etc. — note: `garmin` in hidden keywords is optional and can be swapped to `workout` if you want strictly zero third-party brand names in Apple keywords:
  - Strict zero-brand 100-char alternative (`99 / 100`):
    `fitness,running,sled,skierg,row,erg,wallball,wod,interval,timer,workout,watch,hrv,vo2max,endurance`
  ).
- Body copy uses descriptive nominative references (*"designed for 8× 1 km + 8 station hybrid fitness racing"*) without claiming official affiliation.

### Promotional Text (168 / 170 chars)
```
First-principles hybrid racing OS: compromised run drift analytics, 8-station visual form guides, Apple Health readiness, Ghost PR watch pacing & voice workout logging.
```

### What's New — Version `1.9 (1)`
```
• Dual-UUID Garmin Companion Bridge: supports both the Public Garmin Connect IQ Store app and Beta builds automatically
• Live 1-Tap Adaptive Swap: Zone 2 swaps update Today's Prescription immediately on iPhone and Apple Watch/Garmin
• Refreshed Concept A Splitline icon across iPhone, Apple Watch, and 52 Garmin watches
• Body & Physiology Calibration: set Height, Weight, Age, LTHR, Sweat Rate, and HR Zones (plus live Apple Health sync & trend chart)
• First-Principles Physiology Engine: rolling HRV Z-score, Sleep, ACWR load ratio, Eccentric Quad Recovery, 80/20 polarized bar & Cheapest Minutes PR ROI
• On-Device AI morning briefings, 1-tap Voice Workout Logger & 8-station Visual Form Guides
```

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
```

---

## 2. Garmin Connect IQ Store Metadata

- **Watch Launcher Name (`AppName` in `strings.xml`):** `Splitline`
- **Public Connect IQ Manifest App UUID (`1.0.0` Public Store):** `9cb8a676-4c18-4dfb-a1d3-d2189ca5bd7b`
- **Beta Connect IQ Manifest App UUID (`1.3.x` Beta Track):** `e4b91d7a-3f20-4c88-a712-9d0c6e51b304`
- **Connect IQ Store Title:**
  ```
  Splitline: Hybrid Race Coach & Pacer
  ```
- **Store Icon (`500×500` opaque PNG):** `store-assets/connect-iq/hero_500x500.png`
- **Store Release Notes (`v1.0.0 Public` / `v1.3.1 Beta`):**
  ```
  • Concept A Splitline launcher icon and chord-aware HUD across 52 supported Garmin watches
  • Ghost PR Pacer mode with live PR delta and projected finish vs. personal best
  • Daily Structured Workout mode pushed wirelessly from the Splitline iPhone app
  • Polished circular/rectangular HUD layouts, 5-zone HR bar, Station Coach, and post-race split summary
  ```
