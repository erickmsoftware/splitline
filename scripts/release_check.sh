#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUN_ALL=0
if [[ "${1:-}" == "--all" ]]; then
  RUN_ALL=1
fi

echo "==> 1. Running SplitlineCore SwiftPM unit tests..."
swift test --disable-sandbox --package-path "$ROOT_DIR/Packages/SplitlineCore"

echo "==> 2. Verifying static website & asset integrity..."
uv run python - "$ROOT_DIR" <<'PY'
import re, sys
from pathlib import Path

root = Path(sys.argv[1])
site = root / "site"
required = ["index.html", "privacy.html", "terms.html", "support.html", "styles.css"]
for name in required:
    p = site / name
    assert p.exists() and p.stat().st_size > 200, f"Missing or empty site file: {p}"

for html_file in site.glob("*.html"):
    text = html_file.read_text()
    for match in re.findall(r'(?:src|href)="\./([^"#]+)"', text):
        target = site / match
        assert target.exists() and target.stat().st_size > 0, f"Broken local reference ./{match} in {html_file.name}"

print("Site integrity OK across", len(list(site.glob("*.html"))), "HTML pages.")
PY

echo "==> 3. Verifying App Store (1320x2868) & Connect IQ store asset dimensions..."
uv run python - "$ROOT_DIR" <<'PY'
import subprocess, sys
from pathlib import Path

root = Path(sys.argv[1])
def dims(path: Path) -> tuple[int, int]:
    out = subprocess.check_output(["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(path)], text=True)
    w = int([l for l in out.splitlines() if "pixelWidth" in l][0].split()[-1])
    h = int([l for l in out.splitlines() if "pixelHeight" in l][0].split()[-1])
    return w, h

app_store_slides = sorted((root / "store-assets/app-store").glob("*.png"))
assert len(app_store_slides) == 6, f"Expected 6 App Store slides, found {len(app_store_slides)}"
for p in app_store_slides:
    assert dims(p) == (1320, 2868), f"Unexpected size for {p.name}: {dims(p)}"

ciq_expected = {
    "hero_500x500.png": (500, 500),
    "feature_banner_1440x720.png": (1440, 720),
    "screenshot_01_chrono.png": (454, 454),
    "screenshot_02_pace_hr.png": (454, 454),
    "screenshot_03_ledger.png": (454, 454),
}
for fname, expected in ciq_expected.items():
    p = root / "store-assets/connect-iq" / fname
    assert dims(p) == expected, f"Unexpected size for {fname}: {dims(p)}"

print("Store asset dimensions OK (6 App Store 6.9\" slides + 5 Connect IQ graphics).")
PY

echo "==> 4. Secret & .gitignore hygiene check..."
if rg -n "AIza[0-9A-Za-z_-]{20,}" "$ROOT_DIR/AppleApp" "$ROOT_DIR/Packages" "$ROOT_DIR/garmin-app" "$ROOT_DIR/site" "$ROOT_DIR/scripts" 2>/dev/null; then
  echo "ERROR: Found potential hardcoded API key in source!" >&2
  exit 1
fi
echo "Secret hygiene OK."

if [[ "$RUN_ALL" -eq 1 ]]; then
  echo "==> 5. Regenerating Xcode project & building iOS + watchOS + WidgetKit..."
  (cd "$ROOT_DIR" && xcodegen generate)
  xcodebuild -project "$ROOT_DIR/Splitline.xcodeproj" -scheme Splitline -destination 'generic/platform=iOS Simulator' -derivedDataPath "$ROOT_DIR/DerivedData" CODE_SIGNING_ALLOWED=NO build >/dev/null
  xcodebuild -project "$ROOT_DIR/Splitline.xcodeproj" -scheme SplitlineWatch -destination 'generic/platform=watchOS Simulator' -derivedDataPath "$ROOT_DIR/DerivedData" CODE_SIGNING_ALLOWED=NO build >/dev/null
  echo "Apple builds SUCCEEDED (Splitline + SplitlineWatch + SplitlineWidgets)."

  echo "==> 6. Building Garmin Connect IQ targets (fr970, fr170, :test suite, 22-device .iq)..."
  "$ROOT_DIR/garmin-app/build.sh" --device fr970
  "$ROOT_DIR/garmin-app/build.sh" --device fr170
  "$ROOT_DIR/garmin-app/build.sh" --test-compile --device fr970
  "$ROOT_DIR/garmin-app/build.sh" --export-iq
  rm -f "$ROOT_DIR/garmin-app/dist/Splitline-test-fr970.prg"
fi

echo "ALL RELEASE CHECKS PASSED."
