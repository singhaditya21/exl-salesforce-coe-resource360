#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

ARCHIVE_PATH="build/ImpulsePause.xcarchive"

if [ ! -d "$ARCHIVE_PATH" ]; then
  echo "Building signed Release archive..."
  xcodebuild -project ImpulsePause.xcodeproj \
    -scheme ImpulsePause \
    -configuration Release \
    -destination "generic/platform=iOS" \
    -archivePath "$ARCHIVE_PATH" \
    -allowProvisioningUpdates \
    archive
fi

echo "Uploading $ARCHIVE_PATH to App Store Connect..."
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportOptionsPlist Config/ExportOptions-AppStoreUpload.plist \
  -exportPath build/AppStoreUpload \
  -allowProvisioningUpdates
