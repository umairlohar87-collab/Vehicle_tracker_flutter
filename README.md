# Vehicle Tracker (Flutter)

Android app for tracking vehicles, refuelings, expenses, reminders, geofences,
live locations, and theft alerts. All data lives on the Next.js backend
(deployed on Vercel); the app keeps no offline database and will not open
without a reachable backend.

- **Backend (production):** `https://vehicle-tracker-8f9z.vercel.app`
- **Admin panel:** `https://vehicle-tracker-8f9z.vercel.app/admin` (role `ADMIN` only)
- **Android `applicationId`:** `com.umair.vehicletracker` (registered in Firebase; never change it)
- **Version:** `1.0.0+1`
- **Dart SDK:** `^3.14.0`

---

## Table of Contents

1. [Features](#features)
2. [Architecture & Tech Stack](#architecture--tech-stack)
3. [Project Structure](#project-structure)
4. [Startup & Auth Gate Flow](#startup--auth-gate-flow)
5. [Backend API Endpoints](#backend-api-endpoints)
6. [Configuration (not committed)](#configuration-not-committed)
7. [Running Locally](#running-locally)
8. [Accounts and Approval](#accounts-and-approval)
9. [Signed Release APK](#signed-release-apk)
10. [Firebase App Distribution](#firebase-app-distribution)
11. [Tests & Analysis](#tests--analysis)

---

## Features

- **Authentication & Approval Gate**
  - Sign up / log in with Pakistani mobile numbers (`+92...`) and password.
  - New accounts start as `PENDING` until an admin approves or rejects them.
  - Optional biometric lock (`local_auth`) after session restore.
  - Central 401 handling logs out revoked/rejected users automatically.
  - Profile editing and password change.
- **Vehicles & Live Tracking**
  - Create, edit, and delete vehicles with fuel types (`Petrol`, `Diesel`, `CNG`, `Hybrid`, `Electric`).
  - Live Google Maps screen polling vehicle location every 10 seconds (`kLivePollInterval`).
  - Toggle theft alerts per vehicle and trigger demo `simulate-ignition` / `simulate-location` actions (when enabled on backend).
- **Refuelings & Expenses**
  - Full refueling log, add refueling form, and refueling summary.
  - Expense log across categories (`fuel`, `service`, `insurance`, `toll`, `parking`, `repair`, `other`), add expense form, and expense summary.
- **Reminders & Notifications**
  - Maintenance reminders (`Oil Change`, `Service`, `Insurance`, `Tyre Rotation`, `Registration`, `Other`) with done/pending state.
  - Local notifications (`flutter_local_notifications`) and Firebase Cloud Messaging (`firebase_messaging`) push alerts for theft, ignition, geofence, overspeed, power cut, SOS, low fuel, and maintenance due events.
  - In-app notifications inbox with mark-read and mark-all-read support.
- **Geofences**
  - List, create, edit, enable/disable, and delete geofences per vehicle.
- **Vehicle Sharing**
  - Share vehicles with other users by phone number with `viewer` or `editor` roles.
  - Accept or decline pending invitations.
- **Analytics & Reports**
  - Analysis tab with charts (`fl_chart`), 6-month fuel cost trends, and category breakdowns.
  - Monthly report with daily spend, cost per km, trip segmentation between fill-ups, and CSV export/sharing (`share_plus`).
  - Top history rankings (top expenses, refuelings, and trips).
- **Subscriptions & Admin**
  - Subscription status screen.
  - In-app admin users management screen (approve/reject pending accounts).

---

## Architecture & Tech Stack

- **State Management:** `provider` (`ChangeNotifierProvider` via `MultiProvider` in `lib/main.dart`)
- **Networking:** `http` wrapped in singleton `ApiClient` (`lib/services/api_client.dart`) with `Authorization: Bearer <token>`, `kHealthTimeout` (5s), and `kApiTimeout` (20s).
- **Storage:**
  - `flutter_secure_storage` for the auth token (`SessionService`).
  - `shared_preferences` for lightweight preferences such as biometric toggle (`PrefsService`).
  - No local SQLite/offline database; the app fails closed if the backend is down.
- **Key Packages:**
  - `provider`, `http`, `intl`, `uuid`, `path`, `path_provider`, `timezone`
  - `google_maps_flutter` (live map & geofences)
  - `fl_chart` (analytics charts)
  - `firebase_core`, `firebase_messaging` (FCM push notifications)
  - `flutter_local_notifications` (local notifications)
  - `local_auth` (biometric lock gate)
  - `flutter_secure_storage`, `shared_preferences`
  - `image_picker`, `share_plus`, `material_ui`, `cupertino_icons`

---

## Project Structure

```text
vehicle_tracker_flutter/
├── android/                     # Android project (Gradle, google-services.json, signing config)
├── lib/
│   ├── main.dart                # Entry point, Firebase/Prefs/Notifications init, MultiProvider
│   ├── app.dart                 # MaterialApp, root gate switcher (_Root), MisconfiguredApp
│   ├── config.dart              # API_BASE_URL (--dart-define), timeouts, poll interval
│   ├── firebase_options.dart    # Generated Firebase client options
│   ├── core/
│   │   ├── constants.dart       # Currency (Rs), fuel/expense/reminder/alert constants & icons
│   │   ├── format.dart          # Date, month, and number formatting helpers
│   │   ├── nav.dart             # Global rootNavigatorKey
│   │   ├── phone.dart           # Pakistani (+92) phone normalization
│   │   └── theme.dart           # AppColors and buildAppTheme()
│   ├── models/
│   │   ├── _json.dart           # JSON parsing helpers
│   │   ├── admin_user.dart
│   │   ├── alert.dart
│   │   ├── app_notification.dart
│   │   ├── expense.dart
│   │   ├── geofence.dart
│   │   ├── refueling.dart
│   │   ├── reminder.dart
│   │   ├── shared_vehicle.dart
│   │   ├── subscription.dart
│   │   ├── user.dart
│   │   └── vehicle.dart
│   ├── providers/
│   │   ├── auth_provider.dart         # Health gate, auth state machine, login/signup/profile
│   │   ├── expense_provider.dart
│   │   ├── notification_provider.dart
│   │   ├── refresh.dart
│   │   ├── refueling_provider.dart
│   │   ├── reminder_provider.dart
│   │   ├── settings_provider.dart
│   │   └── vehicle_provider.dart
│   ├── repositories/
│   │   ├── admin_repo.dart
│   │   ├── auth_repo.dart
│   │   ├── expense_repo.dart
│   │   ├── geofence_repo.dart
│   │   ├── notification_repo.dart
│   │   ├── refueling_repo.dart
│   │   ├── reminder_repo.dart
│   │   ├── report_repo.dart           # Pure client-side monthly/trip/CSV aggregation
│   │   ├── shared_vehicle_repo.dart
│   │   ├── subscription_repo.dart
│   │   └── vehicle_repo.dart
│   ├── services/
│   │   ├── api_client.dart            # HTTP client, error mapping, 401/unreachable hooks
│   │   ├── biometric_service.dart
│   │   ├── notification_service.dart
│   │   ├── prefs_service.dart
│   │   ├── push_service.dart
│   │   └── session_service.dart
│   ├── screens/
│   │   ├── splash_screen.dart
│   │   ├── biometric_gate_screen.dart
│   │   ├── map_screen.dart
│   │   ├── notifications_screen.dart
│   │   ├── subscription_screen.dart
│   │   ├── admin/admin_users_screen.dart
│   │   ├── auth/                      # auth_scaffold, login_screen, signup_screen
│   │   ├── expenses/                  # add_expense, expense_log, expense_summary
│   │   ├── gate/                      # gate_scaffold, pending_approval, rejected, service_unavailable
│   │   ├── geofence/                  # geofence_form, geofence_list
│   │   ├── home/home_shell.dart       # Main tabbed shell + drawer
│   │   ├── profile/                   # edit_profile, change_password
│   │   ├── refueling/                 # add_refueling, refueling_log, refueling_summary
│   │   ├── reminders/reminder_form_screen.dart
│   │   ├── reports/                   # monthly_report, top_history
│   │   ├── sharing/                   # pending_invitations, shared_vehicles, share_vehicle_form
│   │   ├── tabs/                      # dashboard, vehicles, analysis, reminder, profile
│   │   └── vehicles/                  # vehicle_detail, vehicle_form
│   └── widgets/
│       ├── app_drawer.dart
│       ├── charts.dart
│       ├── common_widgets.dart
│       ├── month_year_picker.dart
│       └── vehicle_selector.dart
├── scripts/
│   ├── build_release.sh         # Health-checks backend & builds signed release APK
│   └── distribute.sh            # Uploads APK to Firebase App Distribution
├── test/
│   ├── health_gate_test.dart
│   ├── logic_test.dart
│   └── service_unavailable_gate_test.dart
├── firebase.json
├── pubspec.yaml
└── README.md
```

---

## Startup & Auth Gate Flow

`AuthProvider.bootstrap()` enforces a strict gate driven by `AuthStatus` in `lib/app.dart`:

1. **No `API_BASE_URL` at build time** → `MisconfiguredApp` (blocks startup immediately).
2. **`AuthStatus.unknown`** → `SplashScreen` while checking `GET /api/health` (5s timeout).
3. **`AuthStatus.serviceUnavailable`** → `ServiceUnavailableScreen` if `/api/health` fails or any request hits network/DNS/timeout/502/503/504 errors. Nothing else is reachable until **Retry** succeeds.
4. **`AuthStatus.signedOut`** → `LoginScreen` (with navigation to `SignupScreen`).
5. **`AuthStatus.pendingApproval`** → `PendingApprovalScreen` (keeps credentials in memory only so **Refresh** can re-attempt login).
6. **`AuthStatus.rejected`** → `RejectedScreen`.
7. **`AuthStatus.locked`** → `BiometricGateScreen` (when biometric lock is enabled).
8. **`AuthStatus.signedIn`** → `HomeShell(key: ValueKey('home-${auth.user?.id}'))` and registers the FCM token with the backend.

---

## Backend API Endpoints

All routes are relative to `API_BASE_URL` and send `Authorization: Bearer <token>` once signed in:

| Area | Method & Path | Purpose |
|---|---|---|
| Health | `GET /api/health` | Startup gate check (`{ "ok": true }`) |
| Auth | `POST /api/auth/login` | Sign in with phone & password |
| Auth | `POST /api/auth/register` | Create a `PENDING` user account |
| Auth | `GET /api/auth/me` | Restore session / fetch current user |
| Auth | `PATCH /api/auth/me` | Update profile or change password |
| Push | `POST /api/users/fcm-token` | Register device FCM token |
| Admin | `GET /api/admin/users?status=...` | List users by status |
| Admin | `POST /api/admin/users/:id/approve` | Approve pending user |
| Admin | `POST /api/admin/users/:id/reject` | Reject user |
| Vehicles | `GET /api/vehicles` | List user & shared vehicles |
| Vehicles | `POST /api/vehicles` | Create vehicle |
| Vehicles | `PATCH /api/vehicles/:id` | Update vehicle |
| Vehicles | `DELETE /api/vehicles/:id` | Delete vehicle |
| Vehicles | `PATCH /api/vehicles/:id/theft-alert` | Toggle theft alert |
| Vehicles | `GET /api/vehicles/:id/location` | Latest GPS location for live map |
| Vehicles | `POST /api/vehicles/:id/simulate-ignition` | Demo ignition event |
| Vehicles | `POST /api/vehicles/:id/simulate-location` | Demo location update |
| Geofences | `GET /api/vehicles/:id/geofences` | List geofences for a vehicle |
| Geofences | `POST /api/vehicles/:id/geofences` | Create geofence |
| Geofences | `PATCH /api/geofences/:id` | Update or toggle geofence |
| Geofences | `DELETE /api/geofences/:id` | Delete geofence |
| Refuelings | `GET /api/refuelings` | List refuelings |
| Refuelings | `POST /api/refuelings` | Add refueling |
| Refuelings | `DELETE /api/refuelings/:id` | Delete refueling |
| Expenses | `GET /api/expenses` | List expenses |
| Expenses | `POST /api/expenses` | Add expense |
| Expenses | `DELETE /api/expenses/:id` | Delete expense |
| Reminders | `GET /api/reminders` | List reminders |
| Reminders | `POST /api/reminders` | Create reminder |
| Reminders | `PATCH /api/reminders/:id` | Mark reminder done/undone |
| Reminders | `DELETE /api/reminders/:id` | Delete reminder |
| Sharing | `GET /api/shares` | List shares & invitations |
| Sharing | `POST /api/shares` | Invite user by phone with role |
| Sharing | `POST /api/shares/:id/respond` | Accept or decline invitation |
| Sharing | `DELETE /api/shares/:id` | Remove share |
| Notifications | `GET /api/notifications` | Fetch notification inbox |
| Notifications | `POST /api/notifications/:id/read` | Mark notification read |
| Notifications | `POST /api/notifications/read-all` | Mark all notifications read |
| Subscription | `GET /api/subscription` | Fetch subscription status |

---

## Configuration (not committed)

| Where | Key | Purpose |
|---|---|---|
| `android/local.properties` | `MAPS_API_KEY=...` | Google Maps SDK for Android key. Without it map tiles are blank. |
| `android/key.properties` + `android/upload-keystore.jks` | `storePassword`, `keyPassword`, `keyAlias`, `storeFile` | Release signing. Both gitignored. |
| Vercel env | `FIREBASE_SERVICE_ACCOUNT_JSON` | Lets the backend send FCM pushes. Without it alerts are saved but no push is sent. |
| Vercel env | `ENABLE_SIMULATE=true` | Enables the simulate-ignition / simulate-location demo endpoints in production. Redeploy after changing env vars. |

Committed Firebase files: `android/app/google-services.json` and
`lib/firebase_options.dart` (client config only, no secrets).

---

## Running Locally

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=https://vehicle-tracker-8f9z.vercel.app
```

`API_BASE_URL` is required. A build without it shows a "no backend URL" screen.
If `/api/health` does not answer, the app shows **Service unavailable** and
nothing else is reachable until Retry succeeds.

---

## Accounts and Approval

1. Sign up in the app with a Pakistani phone number (`+92...`) and a password.
   The account starts as **PENDING**.
2. An admin opens `/admin` on the web, filters **Pending**, and clicks **Approve**
   (or **Reject**).
3. On the Pending screen the user taps **Refresh** and enters the app.
   A rejected user sees the Rejected screen; rejecting a signed-in user logs
   them out on their next API call (the backend answers 401).

---

## Signed Release APK

```bash
scripts/build_release.sh https://vehicle-tracker-8f9z.vercel.app
```

which checks `/api/health`, then runs:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://vehicle-tracker-8f9z.vercel.app
```

Output: `build/app/outputs/flutter-apk/app-release.apk`. On Windows, if Flutter
reports "No Android SDK found", set `ANDROID_HOME` to
`%LOCALAPPDATA%\Android\Sdk` first.

---

## Firebase App Distribution

```bash
firebase login            # account with access to project vehicle-tracker-96ded
scripts/distribute.sh "tester@example.com" "Vehicle Tracker connected build v1.0"
```

which runs:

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

---

## Tests & Analysis

```bash
flutter analyze
flutter test --dart-define=API_BASE_URL=http://127.0.0.1:18080
```

The health-gate tests start a fake backend on port 18080. Backend API
end-to-end checks live in the web repo: `node scripts/e2e-mobile-api.mjs <baseUrl>`.
