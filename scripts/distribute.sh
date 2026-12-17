#!/usr/bin/env bash
# Uploads the release APK to Firebase App Distribution.
#
#   scripts/distribute.sh <tester-emails> ["release notes"]
#
# Needs `firebase login` with access to project vehicle-tracker-96ded.
# The app id is the Android appId in lib/firebase_options.dart.
set -euo pipefail

TESTERS="${1:?usage: scripts/distribute.sh <tester-emails> [release-notes]}"
NOTES="${2:-Vehicle Tracker connected build v1.0}"
APP_ID="1:538406492303:android:90fd63e231f68c4fcc38fa"
cd "$(dirname "$0")/.."

APK=build/app/outputs/flutter-apk/app-release.apk
[[ -f "$APK" ]] || { echo "Build first: scripts/build_release.sh" >&2; exit 1; }

firebase appdistribution:distribute "$APK" \
  --app "$APP_ID" \
  --testers "$TESTERS" \
  --release-notes "$NOTES"
