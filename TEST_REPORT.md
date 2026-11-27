# Algabri POS test report

The Windows development environment uses Flutter 3.50.1 with Dart 3.14.0, JDK 17.0.21, AGP 9.3.1, Gradle 9.5.0 and SDK Build Tools 36.0.0. Android release builds used the Android Studio Java 25 runtime for Gradle because Android Lint failed under Java 17.

## Tests executed

`flutter test --no-pub` passed all 11 tests. The suite includes a widget test that creates the owner account from the setup form, acknowledges the recovery code and signs in. The suite covers onboarding, password lockout, recovery-code rotation, PIN verification, session expiration, minor-unit arithmetic, discount and VAT handling, cash change, authorization, duplicate sale detection, inventory and full returns, CSV quoting, ZATCA TLV bytes, PDF generation, v4 migration, encrypted backup integrity, and restore rollback safety.

Flutter static analysis completed with no issues. The receipt renderer produced an Arabic 58 mm sample and a bilingual 80 mm sample. Both were rendered with Poppler and visually reviewed after correcting the Arabic payment field direction. Evidence PNGs are in `build/reports/algabri/receipt-review`.

## Android acceptance

The final Android integration run passed with airplane mode on, Wi-Fi off and mobile data off. It checked the native PBKDF2 compatibility vector, bundled ZXing image decode, local owner setup and sign-in, product lookup by barcode, checkout and stock deduction, PDF receipt creation, full return, encrypted backup and restore, cashier restrictions, and persisted records after reopening SQLite. The log is `build/reports/algabri/offline-integration-final.log`. A separate QA release APK startup smoke check reached the fresh owner setup screen. An Android system UI prompt appeared once while the emulator was recovering; this did not recur on the passing offline integration run.

## Android artifacts

The final APK and AAB rebuilt successfully. APK aapt inspection confirmed version 1.0.0+1, minimum SDK 24 and target SDK 36. Android SDK zipalign reported correct 16 KB ZIP alignment. Every native library in both final archives has ELF load alignment of at least 16 KB. Bundletool’s AAB `PAGE_ALIGNMENT_16K` setting was checked on the preceding build before the native credential bridge change. The release outputs are unsigned; the separate QA APK was signed with the local debug certificate. Archive SHA-256 hashes are in [Delivery report](DELIVERY_REPORT.md).

## Device coverage

See [OFFLINE_VERIFICATION.md](OFFLINE_VERIFICATION.md) for device verification. Physical thermal printers, USB/Bluetooth HID scanners, and the production signing key require owner-side acceptance. A scanner fixture is only evidence of bundled decoder operation. Inspect camera behavior with real barcodes under ordinary retail lighting before release.
