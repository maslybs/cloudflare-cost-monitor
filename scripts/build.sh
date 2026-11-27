#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
APP="dist/Cloudflare Cost Monitor.app"
EXEC="CloudflareCostMonitor"
if [[ "${1:-}" == "--universal" ]]; then
  for arch in arm64 x86_64; do
    swift build -c release --arch "$arch" --scratch-path ".build/release-$arch"
  done
  mkdir -p "$APP/Contents/MacOS"
  lipo -create ".build/release-arm64/arm64-apple-macosx/release/$EXEC" \
    ".build/release-x86_64/x86_64-apple-macosx/release/$EXEC" \
    -output "$APP/Contents/MacOS/$EXEC"
  lipo "$APP/Contents/MacOS/$EXEC" -verify_arch arm64 x86_64
elif [[ $# -eq 0 ]]; then
  swift build -c release --scratch-path .build/native-release
  mkdir -p "$APP/Contents/MacOS"
  cp "$(swift build -c release --scratch-path .build/native-release --show-bin-path)/$EXEC" "$APP/Contents/MacOS/$EXEC"
else
  echo "Usage: $0 [--universal]" >&2; exit 2
fi
cp Resources/Info.plist "$APP/Contents/Info.plist"
if [[ -n "${CODESIGN_IDENTITY:-}" ]]; then
  codesign --force --options runtime --timestamp --sign "$CODESIGN_IDENTITY" "$APP"
else
  codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP"
echo "$APP"
