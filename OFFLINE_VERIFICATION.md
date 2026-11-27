# Offline verification

The app runtime uses local SQLite, app-private photos, local accounts, bundled fonts and a bundled barcode decoder. Network permission verification applies to the merged release manifest. Debug and profile builds retain Flutter’s development permission.

The Android integration test is in `integration_test/offline_register_test.dart`. Use the emulator with Wi-Fi and mobile data disabled. An active ADB bridge on the host is independent of Android internet access.

```sh
flutter test integration_test/offline_register_test.dart -d emulator-5554
```

The final isolated integration run passed with airplane mode on, Wi-Fi disabled and mobile data disabled. It verified the native password derivation and bundled barcode decoder, first-launch local owner registration, local sign-in, barcode product lookup, atomic checkout and stock deduction, Arabic PDF generation, full return, encrypted backup and restore, cashier authorization, and database persistence after reopening SQLite. The log is `build/reports/algabri/offline-integration-final.log`. The separate QA release APK smoke launch reached the fresh owner setup screen; a transient emulator system UI prompt appeared once during emulator recovery. Physical printing and user-selected third-party file providers still require separate hardware or provider verification.

## Release package inspection

The merged release manifest and APK dump contain `android.permission.CAMERA` and the app-specific `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. The built APK requests no internet, network state, Wi-Fi state or advertising ID permission. The launcher is exported for Android. AndroidX Profile Installer’s receiver is permission-protected by `android.permission.DUMP`. The barcode activity and file providers are private.

The absence of an internet permission and the source review establish the app’s direct networking constraints. Packet capture was outside this verification. Android system handoffs and the operating system have their own connectivity behavior. The emulator reported a 4096-byte system page size. APK ZIP alignment and native ELF alignment in both final archives passed static checks. The AAB bundle alignment setting was verified on the preceding build before the Kotlin credential-bridge change; Gradle bundle configuration is unchanged. Static checks do not replace runtime verification on 16 KB hardware.
