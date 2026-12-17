# Vehicle Tracker (Flutter)

Android app for tracking vehicles, refuelings, expenses, reminders, geofences
and theft alerts. All data lives on the Next.js backend (deployed on Vercel);
the app keeps no offline database and will not open without the backend.

- Backend (production): `https://vehicle-tracker-8f9z.vercel.app`
- Admin panel: `https://vehicle-tracker-8f9z.vercel.app/admin` (role `ADMIN` only)
- Android applicationId: `com.umair.vehicletracker` (registered in Firebase; never change it)

## Running locally

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=https://vehicle-tracker-8f9z.vercel.app
```

`API_BASE_URL` is required. A build without it shows a "no backend URL" screen.
If `/api/health` does not answer, the app shows **Service unavailable** and
nothing else is reachable until Retry succeeds.

## Configuration (not committed)

| Where | Key | Purpose |
|---|---|---|
| `android/local.properties` | `MAPS_API_KEY=...` | Google Maps SDK for Android key. Without it map tiles are blank. |
| `android/key.properties` + `android/upload-keystore.jks` | `storePassword`, `keyPassword`, `keyAlias`, `storeFile` | Release signing. Both gitignored. |
| Vercel env | `FIREBASE_SERVICE_ACCOUNT_JSON` | Lets the backend send FCM pushes. Without it alerts are saved but no push is sent. |
| Vercel env | `ENABLE_SIMULATE=true` | Enables the simulate-ignition / simulate-location demo endpoints in production. Redeploy after changing env vars. |

Committed Firebase files: `android/app/google-services.json` and
`lib/firebase_options.dart` (client config only, no secrets).

## Accounts and approval

1. Sign up in the app with a Pakistani phone number (`+92...`) and a password.
   The account starts as **PENDING**.
2. An admin opens `/admin` on the web, filters **Pending**, and clicks **Approve**
   (or **Reject**).
3. On the Pending screen the user taps **Refresh** and enters the app.
   A rejected user sees the Rejected screen; rejecting a signed-in user logs
   them out on their next API call (the backend answers 401).

## Signed release APK

```bash
scripts/build_release.sh https://vehicle-tracker-8f9z.vercel.app
```

which checks `/api/health`, then runs

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://vehicle-tracker-8f9z.vercel.app
```

Output: `build/app/outputs/flutter-apk/app-release.apk`. On Windows, if Flutter
reports "No Android SDK found", set `ANDROID_HOME` to
`%LOCALAPPDATA%\Android\Sdk` first.

## Firebase App Distribution

```bash
firebase login            # account with access to project vehicle-tracker-96ded
scripts/distribute.sh "tester@example.com" "Vehicle Tracker connected build v1.0"
```

which runs

```bash
firebase appdistribution:distribute build/app/outputs/flutter-apk/app-release.apk \
  --app 1:538406492303:android:90fd63e231f68c4fcc38fa \
  --testers "tester@example.com" \
  --release-notes "Vehicle Tracker connected build v1.0"
```

### For testers

1. Open the invitation email from Firebase App Distribution and accept it
   (sign in with the invited Google account).
2. Install the **App Tester** app when prompted, or download the APK from the
   link in the email, and allow installs from that source.
3. Open Vehicle Tracker, sign up with your `+92` number, and wait for an admin
   to approve you, then tap **Refresh**.
4. Allow notifications so theft and geofence alerts arrive as pushes.

## Tests

```bash
flutter analyze
flutter test --dart-define=API_BASE_URL=http://127.0.0.1:18080
```

The health-gate tests start a fake backend on port 18080. Backend API
end-to-end checks live in the web repo: `node scripts/e2e-mobile-api.mjs <baseUrl>`.
