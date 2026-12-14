#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIST_DIR="$ROOT_DIR/dist"
DEV_KEY="$ROOT_DIR/developer_key.der"
DEVICE="${GARMIN_DEVICE:-fr970}"
TYPECHECK_LEVEL="${GARMIN_TYPECHECK_LEVEL:-2}"

EXPORT_IQ=0
RUN_SIM=0
TEST_COMPILE=0
APP_ID_OVERRIDE=""
OUT_OVERRIDE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --export-iq)
      EXPORT_IQ=1
      shift
      ;;
    --test-compile)
      TEST_COMPILE=1
      shift
      ;;
    --sim)
      RUN_SIM=1
      shift
      ;;
    --device)
      DEVICE="$2"
      shift 2
      ;;
    --app-id)
      APP_ID_OVERRIDE="$2"
      shift 2
      ;;
    --out)
      OUT_OVERRIDE="$2"
      shift 2
      ;;
    -h|--help)
      cat <<'EOF'
Usage: ./build.sh [--export-iq] [--test-compile] [--sim] [--device fr970] [--app-id <uuid>] [--out <path>]

Options:
  --export-iq      Export signed .iq package to dist/Splitline.iq for Connect IQ Store.
  --test-compile   Compile Monkey C (:test) unit test binary for --device.
  --sim            Launch the compiled .prg in the Garmin Connect IQ Simulator.
  --device <id>    Target Garmin product ID (default: fr970).
  --app-id <uuid>  Temporarily override manifest iq:application id during build/export.
  --out <path>     Override output file path (for --export-iq, .prg, or --test-compile).
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [[ -d "/opt/homebrew/opt/openjdk@21/bin" ]]; then
  export PATH="/opt/homebrew/opt/openjdk@21/bin:$PATH"
fi

if ! command -v java >/dev/null 2>&1; then
  echo "ERROR: Java runtime not found. Install via: brew install openjdk@21" >&2
  exit 1
fi

CIQ_HOME="$HOME/Library/Application Support/Garmin/ConnectIQ"
SDK_DIR=""
if [[ -d "$CIQ_HOME/Sdks" ]]; then
  SDK_DIR="$(ls -1d "$CIQ_HOME/Sdks"/connectiq-sdk-mac-* 2>/dev/null | sort -V | tail -n 1 || true)"
fi

if [[ -z "$SDK_DIR" || ! -x "$SDK_DIR/bin/monkeyc" ]]; then
  echo "ERROR: Garmin Connect IQ SDK not found under $CIQ_HOME/Sdks" >&2
  exit 1
fi

MONKEYC="$SDK_DIR/bin/monkeyc"
MONKEYDO="$SDK_DIR/bin/monkeydo"
CONNECTIQ="$SDK_DIR/bin/connectiq"

mkdir -p "$DIST_DIR"

if [[ ! -f "$DEV_KEY" ]]; then
  echo "Generating local Garmin developer key ($DEV_KEY)..."
  PEM_TMP="$(mktemp)"
  trap 'rm -f "$PEM_TMP"' EXIT
  openssl genrsa -out "$PEM_TMP" 4096 >/dev/null 2>&1
  openssl pkcs8 -topk8 -inform PEM -outform DER -in "$PEM_TMP" -out "$DEV_KEY" -nocrypt
  chmod 600 "$DEV_KEY"
  rm -f "$PEM_TMP"
fi

echo "Using SDK: $SDK_DIR"
echo "Target device: $DEVICE"

MANIFEST_BACKUP=""
restore_manifest() {
  if [[ -n "$MANIFEST_BACKUP" && -f "$MANIFEST_BACKUP" ]]; then
    mv "$MANIFEST_BACKUP" "$ROOT_DIR/manifest.xml"
  fi
}
trap restore_manifest EXIT

if [[ -n "$APP_ID_OVERRIDE" ]]; then
  MANIFEST_BACKUP="$(mktemp)"
  cp "$ROOT_DIR/manifest.xml" "$MANIFEST_BACKUP"
  python3 -c '
import re, sys
path, new_id = sys.argv[1], sys.argv[2]
txt = open(path, "r", encoding="utf-8").read()
updated = re.sub(r"(<iq:application\b[^>]*\bid=\")[^\"]+(\")", rf"\g<1>{new_id}\g<2>", txt, count=1)
open(path, "w", encoding="utf-8").write(updated)
' "$ROOT_DIR/manifest.xml" "$APP_ID_OVERRIDE"
  echo "Temporarily overriding Connect IQ App ID -> $APP_ID_OVERRIDE"
fi

if [[ "$EXPORT_IQ" -eq 1 ]]; then
  OUT_IQ="${OUT_OVERRIDE:-$DIST_DIR/Splitline.iq}"
  mkdir -p "$(dirname "$OUT_IQ")"
  echo "Exporting Connect IQ Store package -> $OUT_IQ ..."
  "$MONKEYC" \
    -e \
    -r \
    -f "$ROOT_DIR/monkey.jungle" \
    -o "$OUT_IQ" \
    -y "$DEV_KEY" \
    -l "$TYPECHECK_LEVEL" \
    -w
  echo "Exported: $OUT_IQ ($(stat -f%z "$OUT_IQ") bytes)"
  exit 0
fi

if [[ ! -d "$CIQ_HOME/Devices/$DEVICE" ]]; then
  echo "ERROR: Device definition '$DEVICE' not found under $CIQ_HOME/Devices." >&2
  exit 1
fi

if [[ "$TEST_COMPILE" -eq 1 ]]; then
  OUT_TEST="${OUT_OVERRIDE:-$DIST_DIR/Splitline-test-${DEVICE}.prg}"
  echo "Compiling Monkey C (:test) suite -> $OUT_TEST ..."
  "$MONKEYC" \
    -t \
    -d "$DEVICE" \
    -f "$ROOT_DIR/monkey.jungle" \
    -o "$OUT_TEST" \
    -y "$DEV_KEY" \
    -l "$TYPECHECK_LEVEL" \
    -w
  echo "Test binary built: $OUT_TEST ($(stat -f%z "$OUT_TEST") bytes)"
  exit 0
fi

OUT_PRG="${OUT_OVERRIDE:-$DIST_DIR/Splitline-${DEVICE}.prg}"
echo "Compiling Splitline -> $OUT_PRG ..."
"$MONKEYC" \
  -d "$DEVICE" \
  -f "$ROOT_DIR/monkey.jungle" \
  -o "$OUT_PRG" \
  -y "$DEV_KEY" \
  -l "$TYPECHECK_LEVEL" \
  -w
echo "Built: $OUT_PRG ($(stat -f%z "$OUT_PRG") bytes)"

if [[ "$RUN_SIM" -eq 1 ]]; then
  echo "Launching Connect IQ Simulator..."
  "$CONNECTIQ" &
  sleep 2
  "$MONKEYDO" "$OUT_PRG" "$DEVICE"
fi
