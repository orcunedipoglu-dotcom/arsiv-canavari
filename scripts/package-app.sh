#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/dist"
APP="$ROOT/Arşiv Canavarı.app"
ARCHIVE="$DIST/Arsiv-Canavari-macOS.zip"

"$ROOT/scripts/build-app.sh" "$APP"
mkdir -p "$DIST"
rm -f "$ARCHIVE" "$ARCHIVE.sha256"
ditto -c -k --norsrc --keepParent "$APP" "$ARCHIVE"
shasum -a 256 "$ARCHIVE" > "$ARCHIVE.sha256"
codesign --verify --deep --strict "$APP"
printf 'Paket: %s\nÖzet:  %s.sha256\n' "$ARCHIVE" "$ARCHIVE"
