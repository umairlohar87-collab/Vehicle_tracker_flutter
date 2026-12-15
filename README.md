# Vehicle Tracker (Flutter)

Offline-first (`sqflite`) Flutter application for tracking vehicles, refuelings, expenses, reminders, theft alerts, and map locations.

## Running Locally

```bash
flutter pub get
flutter run
```

## Google Maps Setup (Android)

1. In Google Cloud Console, enable **Maps SDK for Android** and ensure billing is enabled.
2. Paste your API key into `android/app/src/main/AndroidManifest.xml`:
   ```xml
   <meta-data
       android:name="com.google.android.geo.API_KEY"
       android:value="YOUR_GOOGLE_MAPS_API_KEY" />
   ```
   (Map tiles require an internet connection; all other app features work offline.)

## Signed Release APK & Firebase App Distribution

1. Ensure `android/upload-keystore.jks` and `android/key.properties` exist locally (both are gitignored).
2. Build the signed release APK:
   ```bash
   flutter build apk --release
   ```
   Output: `build/app/outputs/flutter-apk/app-release.apk`
3. Distribute via Firebase App Distribution:
   ```bash
   firebase appdistribution:distribute build/app/outputs/flutter-apk/app-release.apk \
     --app 1:538406492303:android:90fd63e231f68c4fcc38fa \
     --testers "umairwork020@gmail.com" \
     --release-notes "Vehicle Tracker v1.0 test build"
   ```

## Verification Checklist

- [x] `flutter analyze` passes with zero issues
- [x] `flutter test` unit tests pass
- [x] Signed release APK builds (`app-release.apk`)
- [x] Distributed to Firebase App Distribution
- [ ] On-device manual walkthrough (auth/OTP `123456`, vehicles + theft alert, refueling, expense, reminders, analysis charts, map marker, ignition simulation, sharing, subscription, biometric toggle)
