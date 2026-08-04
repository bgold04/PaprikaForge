#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$SCRIPT_DIR"

cd "$PROJECT_DIR"

echo "===== Building ====="

xcodebuild \
  -project PaprikaForge.xcodeproj \
  -scheme PaprikaForge \
  -configuration Debug \
  -destination 'generic/platform=iOS' \
  -allowProvisioningUpdates \
  build

echo
echo "===== Locating app ====="

APP_PATH="$(find "$HOME/Library/Developer/Xcode/DerivedData" \
  -path '*/Build/Products/Debug-iphoneos/PaprikaForge.app' \
  -type d \
  -print \
  -quit)"

if [ -z "$APP_PATH" ]; then
  echo "ERROR: PaprikaForge.app was not found."
  exit 1
fi

echo "Using:"
echo "$APP_PATH"

echo
echo "===== Installing ====="

xcrun devicectl device install app \
  --device "Bert Gold’s iPad" \
  "$APP_PATH"

echo
echo "===== Launching ====="

xcrun devicectl device process launch \
  --device "Bert Gold’s iPad" \
  com.bgold.PaprikaForge

echo
echo "Done."
