#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST_DIR="$ROOT_DIR/Vendor/ConnectIQ-iOS"

if [[ -d "$DEST_DIR/.git" ]]; then
  echo "Updating existing Garmin Connect IQ iOS Mobile SDK in $DEST_DIR..."
  git -C "$DEST_DIR" pull --ff-only
else
  mkdir -p "$ROOT_DIR/Vendor"
  echo "Cloning Garmin Connect IQ iOS Mobile SDK into $DEST_DIR..."
  git clone --depth 1 https://github.com/garmin/connectiq-companion-app-sdk-ios.git "$DEST_DIR"
fi

cat <<'EOF'

Next step to enable direct iPhone -> Garmin Connect IQ wireless BLE push:
1. In project.yml under `packages:`, add:
     ConnectIQ:
       path: Vendor/ConnectIQ-iOS
2. In project.yml under `targets.Splitline.dependencies:`, add:
     - package: ConnectIQ
3. Run:
     xcodegen generate

GarminCompanionBridge.swift already includes the #if canImport(ConnectIQ) wireless bridge and splitline-ciq:// URL handler.
EOF
