#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="archive-only"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --archive-only)
      MODE="archive-only"
      shift
      ;;
    --upload)
      MODE="upload"
      shift
      ;;
    -h|--help)
      cat <<'EOF'
Usage: ./scripts/release_apple.sh [--archive-only | --upload]

Options:
  --archive-only   Build a Release archive at /tmp/splitline-release/Splitline.xcarchive (default).
  --upload         Archive and upload directly to App Store Connect / TestFlight.

Environment (optional for unattended App Store Connect API uploads):
  ASC_KEY_PATH     Path to AuthKey_<KEY_ID>.p8 file
  ASC_KEY_ID       App Store Connect API Key ID
  ASC_ISSUER_ID    App Store Connect API Issuer ID
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

RELEASE_DIR="/tmp/splitline-release"
ARCHIVE_PATH="$RELEASE_DIR/Splitline.xcarchive"
EXPORT_DIR="$RELEASE_DIR/export"
EXPORT_PLIST="$ROOT_DIR/scripts/ExportOptions.appstore.plist"

mkdir -p "$RELEASE_DIR"
rm -rf "$ARCHIVE_PATH" "$EXPORT_DIR"

if [[ ! -d "$ROOT_DIR/Vendor/ConnectIQ-iOS" ]]; then
  echo "==> Fetching ConnectIQ iOS SDK into Vendor/ConnectIQ-iOS..."
  "$ROOT_DIR/scripts/fetch_garmin_ios_sdk.sh"
fi

echo "==> Regenerating Xcode project via xcodegen..."
(cd "$ROOT_DIR" && xcodegen generate)

echo "==> Archiving Splitline (Release, generic/platform=iOS)..."
xcodebuild \
  -project "$ROOT_DIR/Splitline.xcodeproj" \
  -scheme Splitline \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE_PATH" \
  -allowProvisioningUpdates \
  archive

APP_PLIST="$ARCHIVE_PATH/Products/Applications/Splitline.app/Info.plist"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_PLIST")"
BUILD="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP_PLIST")"
echo "==> Archived Splitline version ${VERSION} (${BUILD}) at $ARCHIVE_PATH"

if [[ "$MODE" == "upload" ]]; then
  echo "==> Uploading archive to App Store Connect..."
  AUTH_ARGS=()
  if [[ -n "${ASC_KEY_PATH:-}" && -n "${ASC_KEY_ID:-}" && -n "${ASC_ISSUER_ID:-}" ]]; then
    AUTH_ARGS+=(
      -authenticationKeyPath "$ASC_KEY_PATH"
      -authenticationKeyID "$ASC_KEY_ID"
      -authenticationKeyIssuerID "$ASC_ISSUER_ID"
    )
  fi
  xcodebuild \
    -exportArchive \
    -archivePath "$ARCHIVE_PATH" \
    -exportOptionsPlist "$EXPORT_PLIST" \
    -exportPath "$EXPORT_DIR" \
    -allowProvisioningUpdates \
    "${AUTH_ARGS[@]}"
fi
