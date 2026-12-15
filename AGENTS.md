# Splitline — Agent & DevOps Instructions

Splitline (`com.erickmurillo.splitline`) is a hybrid endurance racing platform spanning iOS 18+, watchOS 11+, WidgetKit/Live Activities, Garmin Connect IQ (Monkey C), and a static marketing/legal site on GitHub Pages.

## Identifiers & Store References
- **Apple Bundle ID:** `com.erickmurillo.splitline` (`SplitlineWatch`: `.watchkitapp`, `SplitlineWidgets`: `.widgets`)
- **Apple Team ID:** `QA54PKWZ5Z` | **App Store Connect ID:** `6846606176`
- **App Group:** `group.com.splitline.app`
- **Subscriptions (`Splitline Pro`):** `com.erickmurillo.splitline.pro.annual`, `com.erickmurillo.splitline.pro.monthly`
- **GitHub Pages Site (`site/`):** `https://erickmsoftware.github.io/splitline/` (`privacy.html`, `terms.html`, `support.html`)
- **Garmin Connect IQ:** `garmin-app/` (public/beta UUIDs documented in `docs/ASO_METADATA.md`)

## Architecture Map
- `Packages/SplitlineCore/` — Swift 6 shared pacing, drift, physiology, FIT parser/writer, and Watch sync codecs (`swift test` target).
- `AppleApp/Splitline/` — iOS SwiftUI client, HealthKit, StoreKit 2 (`PaywallView.swift`, `StoreKitManager.swift`), Live Activities, Garmin Companion bridge.
- `AppleApp/SplitlineWatch/` & `AppleApp/SplitlineWidgets/` — watchOS app and WidgetKit/Dynamic Island extension.
- `garmin-app/` — Monkey C watch app + unit tests (`garmin-app/build.sh`).
- `project.yml` — Source of truth for `Splitline.xcodeproj` (regenerate via `xcodegen generate` after adding/removing files or changing versions).
- `scripts/` — `release_check.sh`, `release_apple.sh`, `ExportOptions.appstore.plist`, `fetch_garmin_ios_sdk.sh`, asset generators.
- `.github/workflows/` — `ci.yml` (macOS verification on push/PR) and `pages.yml` (`build` → `deploy` GitHub Pages).

## Canonical Verification & Build Commands
```bash
# Fast core unit tests + site/asset/secret checks
./scripts/release_check.sh

# Full local verification (SwiftPM tests + iOS/watchOS simulator builds + Garmin builds & .iq)
./scripts/release_check.sh --all

# Hermes recipe verification (configured in .hermes/environment.json)
hermes verify --skip-start --phase test .

# Release archive (default dry archive; pass --upload ONLY after explicit human approval)
./scripts/release_apple.sh --archive-only

# GitHub Actions monitoring
gh run list --limit 10
```

## Strict DevOps Guardrails
1. **Never commit secrets or build artifacts:** keep `.env*`, API keys, `*.xcarchive`, `*.ipa`, `*.iq`, `*.prg`, `*.der`, `DerivedData/`, `Vendor/`, and `xcuserdata/` out of git.
2. **Edit `project.yml`, not `.xcodeproj` by hand:** run `xcodegen generate` after changing targets, capabilities, build numbers, or file paths.
3. **Never upload or mutate live stores unprompted:** do not run `./scripts/release_apple.sh --upload`, push live App Store/TestFlight submissions, or modify Garmin Connect IQ store listings without explicit user confirmation.
4. **Enforce App Review Guideline 3.1.2 & 2.3.7:** any subscription or metadata update must preserve functional Apple Standard EULA + Privacy Policy links in both `PaywallView.swift` and `STORE_LISTING.md`/`docs/ASO_METADATA.md`, and keep third-party trademarks out of App Name, Subtitle, and Keywords.
5. **Verify before pushing:** run `./scripts/release_check.sh` (or `--all` when touching Apple/Garmin code) before committing and confirm green GitHub Actions after pushing.
