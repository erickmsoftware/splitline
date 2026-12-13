# SPLITLINE Privacy Policy

**Effective Date:** December 12, 2026  
**Developer:** Splitline (`com.erickmurillo.splitline`)

Splitline is built on a local-first architecture. Your training history, race splits, and biometric readiness metrics belong to you and remain on your devices.

---

## 1. Data Stored Locally on Your Devices
- **Race Plans & Split Telemetry:** Your athlete profile, target finish times, custom segment overrides, and recorded race/training sessions are stored locally on your iPhone (Application Support), Apple Watch (`UserDefaults`), and Garmin watch (`Application.Storage`).
- **Apple Health (HealthKit):** With your explicit permission, Splitline reads Heart Rate Variability (HRV), Resting Heart Rate (RHR), heart rate samples, and recent running/strength workout durations to compute your 7-day concurrent training load and readiness score, and writes completed hybrid sessions back to Apple Health. HealthKit data is never transmitted to Splitline servers, advertisers, or data brokers.
- **Garmin `.FIT` Files & Watch Sync:** Splitline parses `.FIT` activity files locally on your iPhone using a pure-Swift binary parser and transfers compact split plans directly between your iPhone and paired watch.

## 2. Optional Gemini API Enrichment
- By default, all post-race performance debriefs run 100% offline using Splitline's built-in deterministic `DebriefEngine`.
- If you voluntarily enter a personal Gemini API key in **Watches → Gemini API Key (Optional)**, that key is stored exclusively in your iOS device Keychain and is only used when you explicitly tap **Gemini Deep Pass** to send anonymized numeric segment summaries (stage durations and average heart rates) to Google's Gemini API.

## 3. Subscriptions & Payments
- All Splitline Pro subscriptions (`com.erickmurillo.splitline.pro.annual`, `com.erickmurillo.splitline.pro.monthly`) are processed directly by Apple via StoreKit 2. Splitline never sees or stores your payment card details.

## 4. Data Deletion
- You can clear sample sessions at any time in **Watches → Clear Demo Data**, delete individual sessions from **Splits & Drift**, or remove all local app data by uninstalling Splitline.
