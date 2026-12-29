#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${1:-$ROOT/Arşiv Canavarı.app}"
SIGNING_IDENTITY="${CODESIGN_IDENTITY:--}"
if [[ "$APP" != /* ]]; then APP="$ROOT/$APP"; fi
cd "$ROOT"

mkdir -p "$ROOT/.build/ModuleCache"
CLANG_MODULE_CACHE_PATH="$ROOT/.build/ModuleCache" swift build --disable-sandbox --configuration debug
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/debug/ArsivCanavari "$APP/Contents/MacOS/ArsivCanavari"
cp AppInfo.plist "$APP/Contents/Info.plist"
if [[ -d "$ROOT/Resources/en.lproj" ]]; then
  mkdir -p "$APP/Contents/Resources/en.lproj"
  cp "$ROOT/Resources/en.lproj/Localizable.strings" "$APP/Contents/Resources/en.lproj/Localizable.strings"
fi
xcrun actool "$ROOT/Assets.xcassets" \
  --compile "$APP/Contents/Resources" \
  --output-format human-readable-text \
  --errors --warnings \
  --platform macosx \
  --target-device mac \
  --minimum-deployment-target 14.0 \
  --app-icon AppIcon \
  --include-all-app-icons \
  --output-partial-info-plist "$ROOT/.build/ActoolInfo.plist"
if [[ "$SIGNING_IDENTITY" == "-" ]]; then
  codesign --force --deep --sign - "$APP"
else
  codesign --force --deep --options runtime --timestamp --sign "$SIGNING_IDENTITY" "$APP"
fi
codesign --verify --deep --strict "$APP"
