# Build, Security & Deployment Guide

This guide documents local verification, Android APK packaging, Firebase configuration expectations, and release hardening steps for deploying AgriVault in production.

---

## Prerequisites

| Requirement | Verified Environment | Notes |
|---|---|---|
| **Flutter SDK** | `3.32.8` (Dart `3.8.1`, `sdk: '>=3.2.3 <4.0.0'`) | Install from [flutter.dev](https://docs.flutter.dev/get-started/install) |
| **Java JDK** | Java `17` (targets `JavaVersion.VERSION_11` bytecode) | Required to run Android Gradle Plugin `8.7.3` (`android/settings.gradle.kts`) |
| **Android NDK / SDK** | `minSdk = 23`, `ndkVersion = "27.0.12077973"` | Configure via Android Studio / `sdkmanager` |
| **Firebase Project** | Auth + Cloud Storage enabled | Requires `android/app/google-services.json` |

---

## Local Verification & Release APK Build

```bash
# 1. Fetch dependencies
flutter pub get

# 2. Run static analyzer (must report zero issues)
flutter analyze --no-pub

# 3. Execute unit and widget test suite (21 tests)
flutter test --no-pub

# 4. Build release APK (verify locally before distributing)
flutter build apk --release --no-pub
```

The release APK is generated at `build/app/outputs/flutter-apk/app-release.apk` (ignored from Git tracking via `.gitignore`; attach binaries via GitHub Releases or your website download portal).

---

## Production Hardening Checklist

> [!IMPORTANT]
> The current `android/app/build.gradle.kts` configures `applicationId = "com.example.agrivault"` and signs release builds with `signingConfigs.getByName("debug")` for local/portfolio distribution. Complete the checklist below before publishing to the Google Play Store or Apple App Store.

1. **Application ID & Release Keystore**:
   - Update `applicationId` and `namespace` in `android/app/build.gradle.kts` to your reverse-domain identifier.
   - Generate an upload keystore (`keytool -genkey ...`), store credentials in `android/key.properties` (excluded from Git), and wire a production `signingConfigs.release` block.
2. **Firebase Storage Security Rules**:
   Ensure only the owning authenticated user can read or write their backup namespace:
   ```javascript
   rules_version = '2';
   service firebase.storage {
     match /b/{bucket}/o {
       match /users/{userId}/backups/{allPaths=**} {
         allow read, write: if request.auth != null && request.auth.uid == userId;
       }
     }
   }
   ```
3. **Android Permissions**:
   `android/app/src/main/AndroidManifest.xml` declares `INTERNET` (required for Firebase Auth, Firebase Storage sync, and Open-Meteo API calls), `CAMERA`, `READ_EXTERNAL_STORAGE`, and `WRITE_EXTERNAL_STORAGE`.
4. **iOS / macOS Distribution**:
   Flutter's iOS builds require macOS with Xcode and CocoaPods (`pod install` in `ios/`), `GoogleService-Info.plist` registered in the Xcode Runner target, and an Apple Developer Team provisioning profile to archive an `.ipa`.
5. **CI/CD Automated Releases**:
   Pushing a semantic version tag (`git tag v1.1.0 && git push origin v1.1.0`) triggers [`.github/workflows/ci.yml`](../.github/workflows/ci.yml) to run `flutter analyze`, `flutter test`, build the release APK, and publish it directly to GitHub Releases.
