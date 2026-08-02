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
echo "===== Installing ====="

xcrun devicectl device install app \
  --device "Bert Gold’s iPad" \
  ~/Library/Developer/Xcode/DerivedData/PaprikaForge-avrjgmluwnxcdrgzuajmmspjrgxo/Build/Products/Debug-iphoneos/PaprikaForge.app

echo
echo "===== Launching ====="

xcrun devicectl device process launch \
  --device "Bert Gold’s iPad" \
  com.bgold.PaprikaForge

echo
echo "Done."
