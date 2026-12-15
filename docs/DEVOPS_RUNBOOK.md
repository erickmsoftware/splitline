# Splitline DevOps Runbook

Operational reference for maintaining builds, CI, static site deployments, App Store Connect releases, Garmin Connect IQ builds, and Hermes Agent orchestration.

## 1. Local & Hermes Verification
- Hermes project slug: `splitline` (`/Users/erickmurillo/.gemini/antigravity/scratch/splitline`), bound to kanban board `splitline`.
- Hermes manifest: `.hermes/environment.json` defines `bootstrap`, `build`, and `test` phases.
- Run standard checks:
  ```bash
  # Inspect Hermes project & verify recipe
  hermes project show splitline
  hermes verify --skip-start --phase test .

  # Full cross-platform verification
  ./scripts/release_check.sh --all
  ```
- Python scripts must use `uv run python` locally (CI runners use standard `python3`).

## 2. GitHub Actions CI & GitHub Pages
- **`CI` (`.github/workflows/ci.yml`):** Runs on `macos-15` for pushes to `main`, PRs, and manual dispatch. Verifies `SplitlineCore` tests, `site/` links, store screenshot dimensions (`1320×2868` App Store, `500×500` / `1440×720` / `454×454` Connect IQ), and secret/artifact hygiene.
- **`Deploy Static Site to GitHub Pages` (`.github/workflows/pages.yml`):** Uses separate `build` (`upload-pages-artifact` from `site/`) and `deploy` (`needs: build`) jobs to avoid artifact indexing races.
- Check recent runs:
  ```bash
  gh run list --limit 10
  gh run view <run-id> --log-failed
  ```

## 3. Apple Release & App Review Checklist
1. Bump `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` across all 3 targets in `project.yml`.
2. Ensure `PaywallView.swift`, `site/terms.html`, `site/privacy.html`, `site/support.html`, `STORE_LISTING.md`, and `docs/ASO_METADATA.md` agree on pricing, trial eligibility, and EULA URLs:
   - Apple Standard EULA: `https://www.apple.com/legal/internet-services/itunes/dev/stdeula/`
   - Splitline Terms: `https://erickmsoftware.github.io/splitline/terms.html`
   - Privacy Policy: `https://erickmsoftware.github.io/splitline/privacy.html`
   - Support: `https://erickmsoftware.github.io/splitline/support.html` (`erickmsoftware@gmail.com`)
3. Run `./scripts/release_check.sh --all`.
4. Build Release archive (and only upload after explicit user approval):
   ```bash
   ./scripts/release_apple.sh --archive-only
   # With explicit approval:
   ./scripts/release_apple.sh --upload
   ```
5. Verify App Name, Subtitle, and Keywords contain zero third-party trademarks (Guideline 2.3.7) and App Store Description includes the EULA link + renewal disclosure (Guideline 3.1.2).

## 4. Garmin Connect IQ Release Checklist
- Build single target / run simulator / compile tests / export `.iq`:
  ```bash
  ./garmin-app/build.sh --device fr970
  ./garmin-app/build.sh --test-compile --device fr970
  ./garmin-app/build.sh --export-iq
  ```
- Output lives in gitignored `garmin-app/dist/`. Never commit `developer_key.der`, `.prg`, or `.iq` files.
- Never alter Connect IQ portal listings unless explicitly asked.
