# Google Play release checklist

Reviewed on 2026-11-26.

| Item | Current position |
| --- | --- |
| Product ID | `com.algabri.pos`, version `1.0.0+1`. A public Google Play lookup returned HTTP 404. Confirm availability in the owner’s Play Console. A public-store lookup cannot exclude private, reserved or unpublished listings. |
| Android | Target and compile API 36, minimum API 24. Google Play requires API 36 for new mobile app submissions from 2026-08-31. |
| Signing | `android/key.properties` is optional for unsigned validation builds. Supply the owner-controlled upload key locally before distributing an APK or uploading the AAB. Production falls back to an unsigned artifact when credentials are absent. |
| Store assets | Original 512 × 512 icon and 1024 × 500 feature graphic are in `assets/branding`. Capture real screenshots on a clean test workspace. |
| App content | Complete developer verification and package registration, Data safety, app access, content rating, and distribution questionnaires. Publish the completed privacy policy at an accessible public URL and provide a support email. |
| Account and testing | For eligible new personal accounts, complete the closed test with 12 continuously opted-in testers for 14 days before requesting production access. |
| Hardware | Validate phone and tablet behavior, real camera scans, compatible printers and 16 KB runtime behavior on appropriate hardware or emulator images. |
| Publication | Owner authorization is required before any upload or publication. |

Sources [Target Android API level](https://support.google.com/googleplay/android-developer/answer/11926878), [Android 16 KB compatibility](https://developer.android.com/guide/practices/page-sizes), [Play Console closed testing](https://support.google.com/googleplay/android-developer/answer/14151465), [Play Data safety](https://support.google.com/googleplay/android-developer/answer/10787469).

## Signing

Create or use the owner’s upload keystore and store it securely outside Git. In private `android/key.properties`, set `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`. Use a forward-slash absolute path for `storeFile` on Windows. Do not send the passwords in chat.

```sh
flutter build apk --release
flutter build appbundle --release
```

On this Windows host, AGP 9.3.1 Android Lint requires the Android Studio Java runtime. Run the two Flutter build commands in the same PowerShell session after setting the Gradle JVM for that session.

```powershell
$env:GRADLE_OPTS = '-Dorg.gradle.java.home="C:\Program Files\Android\Android Studio\jbr"'
```

Keep Flutter’s default dependency resolution enabled on release builds so it regenerates the native registrant without test plugins.

Verify the APK using Android SDK `apksigner verify --print-certs`. Verify the AAB signing certificate and compare it to the owner-authorized upload certificate. Play App Signing controls the certificate used on Play-distributed APKs. [Android signing guide](https://developer.android.com/studio/publish/app-signing)

## Data safety draft

Check the release manifest, SDK behavior and the distribution build before submitting the form. The intended release design has no first-party data collection endpoint. Business and customer data are processed on the device. The user initiates the system handoffs for backup files, sharing and printing. Google’s definitions and exemptions determine how those handoffs are declared. Describe authentication as local and provide instructions for reviewers to create a test workspace. Recheck SDK disclosure guidance and the final policy before submitting. [Play Data safety guidance](https://support.google.com/googleplay/android-developer/answer/10787469)
