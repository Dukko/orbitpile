#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

ARCHIVE_PATH="$ROOT/DerivedData/Archives/OrbitPILE.xcarchive"
EXPORT_PATH="$ROOT/DerivedData/Export"

echo "Checking version consistency..."
python3 "$ROOT/scripts/bump_version.py" --check

echo "Archiving OrbitPILE (Release)..."
rm -rf "$ARCHIVE_PATH" "$EXPORT_PATH"
xcodebuild archive \
  -project "$ROOT/OrbitPILE.xcodeproj" \
  -scheme OrbitPILE \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE_PATH" \
  -allowProvisioningUpdates

echo "Uploading to App Store Connect / TestFlight..."
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportOptionsPlist "$ROOT/ExportOptions.plist" \
  -exportPath "$EXPORT_PATH" \
  -allowProvisioningUpdates

echo "Done. Check App Store Connect -> OrbitPILE -> TestFlight."
