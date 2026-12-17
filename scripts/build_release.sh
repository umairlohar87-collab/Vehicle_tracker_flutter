#!/usr/bin/env bash
# Builds the signed release APK against a deployed backend.
#
#   scripts/build_release.sh [API_BASE_URL]
#
# Signing comes from android/key.properties + the keystore it names (both
# gitignored, never committed). The Maps key comes from MAPS_API_KEY in
# android/local.properties or the environment; without it maps render blank.
set -euo pipefail

API_BASE_URL="${1:-https://vehicle-tracker-8f9z.vercel.app}"
cd "$(dirname "$0")/.."

[[ -f android/key.properties ]] || { echo "android/key.properties is missing: release builds must be signed." >&2; exit 1; }
grep -q '^MAPS_API_KEY=' android/local.properties 2>/dev/null || [[ -n "${MAPS_API_KEY:-}" ]] \
  || echo "warning: MAPS_API_KEY not set; maps will be blank in this build." >&2

echo "Checking ${API_BASE_URL}/api/health ..."
curl -fsS -m 20 "${API_BASE_URL}/api/health" >/dev/null || { echo "Backend health check failed." >&2; exit 1; }

flutter build apk --release --dart-define=API_BASE_URL="${API_BASE_URL}"

APK=build/app/outputs/flutter-apk/app-release.apk
[[ -f "$APK" ]] || { echo "APK not found at $APK" >&2; exit 1; }
echo "APK: $(cd "$(dirname "$APK")" && pwd)/$(basename "$APK")"
