# Algabri POS 1.0.0 delivery report

## Delivered locally

Algabri POS uses package `algabri_pos` and Android ID `com.algabri.pos`. The rebuild added Arabic and English navigation, light and dark appearances, a geometric logo, locally bundled fonts, Android splash and launcher resources, and Play listing graphics. The original MIT copyright and terms are preserved.

- Local onboarding creates an owner and displays a one-use recovery code. The owner administers cashier accounts, and the repository enforces roles even when the UI is bypassed. The owner can change or recover the local password, and cashiers can change their PINs.
- Checkout supports item and invoice discounts, inclusive or exclusive tax, cash and change, manual recording of verified external card and bank payments, suspended sales, and owner-authorized full returns. The local ledger records invoice issuer and line snapshots, stock movements and audit entries.
- Products support local images, categories, SKU, barcode, cost, price, minimum stock, archive, CSV import/export, adjustment and restocking. The register accepts typed or keyboard-scanner barcodes and includes an Android camera scanner backed by bundled ZXing.
- The business area includes customer contacts and purchase history, expenses, inventory, reports, and encrypted backup and restore. Reporting includes selectable dates, net sales, returns, expenses, estimated profit, inventory, and data exports.
- Thermal-size PDF receipts render at 58 mm and 80 mm with locally bundled fonts. Arabic labels are used for valid Saudi VAT receipts, with optional English labels. The generated QR uses the first five ZATCA TLV fields for qualifying receipts.

## Security and data migration

Baseline findings included cloud synchronization of cashier PIN verifiers and transaction data, a single SHA-256 PIN hash, UI-only authorization, non-atomic sale and stock updates, and simulated card approval. The implementation removed the cloud sync and replaced these paths with local PBKDF2, attempt limits, repository controls and atomic SQLite operations. The Android package also replaced a barcode SDK with metrics transport with bundled ZXing. [Security audit](SECURITY_AUDIT.md)

A local archive of the original checkout and its existing edits was created before changes. The schema 4 test fixture upgraded to schema 5 with legacy product rows, sales, lines and the invoice counter intact. Obsolete sync payloads and old weak cashier verifiers are removed by the migration. The new Android ID creates a separate sandbox, so data from an installed Nexus POS remains with that original package and is not imported across package IDs. [Database and workspace details](README.md)

The Android release manifest includes camera permission and an app-scoped compatibility permission. Android system sharing, photo selection and printing pass control to the service the user selects. The app includes no bundled environment file or service credentials. [Privacy policy draft](PRIVACY_POLICY.md)

## Release artifacts and store preparation

| Artifact | Status | SHA-256 |
| --- | --- | --- |
| `build/app/outputs/flutter-apk/app-release.apk` | Rebuilt from final source; unsigned. | `363ce712e3371e3662448044b28b46b2552ace0f50b7cdbc4b790ffa1af639a0` |
| `build/app/outputs/bundle/release/app-release.aab` | Rebuilt from final source; unsigned. | `33adfd11cba413a5306cf3d5f74be365f73a1746840fc70264bec6e0118de02c` |

The final APK passed Android SDK ZIP alignment verification. ELF load alignment was checked in the final APK and AAB. The AAB’s `PAGE_ALIGNMENT_16K` setting was verified on the earlier build before the native credential bridge change; Gradle bundle configuration is unchanged. Binary alignment checks do not cover runtime behavior on 16 KB hardware. The Android minimum is API 24 and the target is API 36. The published-app URL returned HTTP 404 for the proposed package ID. Play Console is needed to confirm reservation and publisher ownership. [Release checklist](RELEASE_CHECKLIST.md)

Store materials include [Arabic listing](GOOGLE_PLAY_LISTING_AR.md), [English listing](GOOGLE_PLAY_LISTING_EN.md), [privacy policy draft](PRIVACY_POLICY.md), and [marketing graphics](assets/branding/). These materials remain drafts pending owner details and store validation.

An installable QA copy is available at `build/app/outputs/quality-assurance/Algabri-POS-1.0.0-local-test.apk`. It is the final release APK signed separately with Android’s local debug certificate and was installed and launched on the local emulator to the fresh owner setup screen. Its SHA-256 is `134731620ba28d3f79e61ed5c12e5a475ae7a2ff0cbc8d9ebc4b1d08cffd8194`. This certificate is for local sampling only.

## Verification and readiness

All 11 unit and widget tests passed. The Android offline integration run also passed with airplane mode, Wi-Fi and mobile data disabled. It verified local owner setup, barcode lookup, a cash sale with stock deduction, Arabic PDF output, a complete return, encrypted restore, cashier restrictions and persisted data after reopening SQLite. The QA release APK installed and opened to the fresh owner setup screen on the emulator. See [Test report](TEST_REPORT.md) and [Offline verification](OFFLINE_VERIFICATION.md) for the logs and test scope. The project supports full-order returns. A partial-return workflow, separate manager role, and biometric sign-in are outside the current implementation. Daily local backups run while the owner is signed in and the application process is active.

Production release requires the owner’s signing credentials and Play Console registration, completion of whichever Play testing requirements apply to the owner’s account, and hardware acceptance for physical camera scanning, HID scanners and printing. Android’s current requirements are documented in [Release checklist](RELEASE_CHECKLIST.md). ZATCA Phase 2 XML generation, signing, onboarding and reporting are outside the offline scope. Publication and production readiness remain pending. [Official ZATCA guidance](https://zatca.gov.sa/en/E-Invoicing/Introduction/Guidelines/Pages/default.aspx)

## Changed files

The following inventory includes the source, assets, test and documentation changes in this delivery. Generated build files and the user’s pre-existing analyzer configuration are excluded.

### Created (56)

- `CHANGELOG.md`
- `DELIVERY_REPORT.md`
- `GOOGLE_PLAY_LISTING_AR.md`
- `GOOGLE_PLAY_LISTING_EN.md`
- `OFFLINE_VERIFICATION.md`
- `PRIVACY_POLICY.md`
- `RELEASE_CHECKLIST.md`
- `SECURITY_AUDIT.md`
- `TEST_REPORT.md`
- `THIRD_PARTY_NOTICES.md`
- `android/app/src/main/assets/licenses/ZXing-Apache-2.0.txt`
- `android/app/src/main/kotlin/com/algabri/pos/BackupCredentialStore.kt`
- `android/app/src/main/kotlin/com/algabri/pos/MainActivity.kt`
- `android/app/src/main/kotlin/com/algabri/pos/OfflineBarcodeReader.kt`
- `android/app/src/main/res/drawable-nodpi/algabri_foreground.png`
- `android/app/src/main/res/drawable-nodpi/algabri_monochrome.png`
- `android/app/src/main/res/drawable-nodpi/algabri_splash.png`
- `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`
- `android/app/src/main/res/mipmap-anydpi-v33/ic_launcher.xml`
- `android/app/src/main/res/values-ar/strings.xml`
- `android/app/src/main/res/values-night-v31/styles.xml`
- `android/app/src/main/res/values-v31/styles.xml`
- `android/app/src/main/res/values/colors.xml`
- `android/app/src/main/res/values/strings.xml`
- `android/app/src/release/AndroidManifest.xml`
- `assets/branding/app_icon.png`
- `assets/branding/google_play_feature.png`
- `assets/branding/google_play_icon.png`
- `assets/branding/logo.png`
- `assets/branding/logo.svg`
- `assets/branding/logo_white.png`
- `assets/branding/splash_logo.png`
- `assets/fonts/DejaVuSans-Bold.ttf`
- `assets/fonts/DejaVuSans.ttf`
- `assets/fonts/LICENSE`
- `integration_test/offline_register_test.dart`
- `lib/app/appearance.dart`
- `lib/core/auth/local_credentials.dart`
- `lib/core/auth/local_session.dart`
- `lib/core/models/sale_totals.dart`
- `lib/core/utils/csv_file.dart`
- `lib/data/repositories/business_repository.dart`
- `lib/features/business/providers/backup_provider.dart`
- `lib/features/business/screens/backup_screen.dart`
- `lib/features/business/screens/business_home.dart`
- `lib/features/business/screens/records_screen.dart`
- `lib/features/business/screens/report_screen.dart`
- `lib/services/backup_codec.dart`
- `lib/services/backup_schedule.dart`
- `lib/services/backup_service.dart`
- `lib/services/local_documents.dart`
- `lib/shared/widgets/field_dialog.dart`
- `lib/shared/widgets/local_product_image.dart`
- `test/local_onboarding_widget_test.dart`
- `test/local_store_test.dart`
- `test/sale_rules_test.dart`

### Modified (67)

- `.gitignore`
- `README.md`
- `android/app/build.gradle`
- `android/app/src/debug/AndroidManifest.xml`
- `android/app/src/main/AndroidManifest.xml`
- `android/app/src/main/res/drawable-v21/launch_background.xml`
- `android/app/src/main/res/drawable/launch_background.xml`
- `android/app/src/main/res/mipmap-hdpi/ic_launcher.png`
- `android/app/src/main/res/mipmap-mdpi/ic_launcher.png`
- `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png`
- `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png`
- `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`
- `android/app/src/main/res/values-night/styles.xml`
- `android/app/src/main/res/values/styles.xml`
- `android/app/src/profile/AndroidManifest.xml`
- `android/gradle.properties`
- `android/gradle/wrapper/gradle-wrapper.properties`
- `android/settings.gradle`
- `lib/app/app.dart`
- `lib/app/app_startup.dart`
- `lib/app/router.dart`
- `lib/app/shell_screen.dart`
- `lib/app/theme.dart`
- `lib/core/models/cart_item_model.dart`
- `lib/core/models/order_model.dart`
- `lib/core/models/product_model.dart`
- `lib/core/utils/pdf_generator.dart`
- `lib/core/utils/zatca_tlv.dart`
- `lib/data/local/daos/cashier_dao.dart`
- `lib/data/local/daos/cashier_dao.g.dart`
- `lib/data/local/daos/order_dao.dart`
- `lib/data/local/daos/order_dao.g.dart`
- `lib/data/local/daos/product_dao.dart`
- `lib/data/local/daos/product_dao.g.dart`
- `lib/data/local/daos/settings_dao.dart`
- `lib/data/local/daos/settings_dao.g.dart`
- `lib/data/local/database.dart`
- `lib/data/local/database.g.dart`
- `lib/data/local/database_provider.dart`
- `lib/data/local/tables/cashier_profiles_table.dart`
- `lib/data/local/tables/order_items_table.dart`
- `lib/data/local/tables/orders_table.dart`
- `lib/data/local/tables/products_table.dart`
- `lib/data/repositories/auth_repository.dart`
- `lib/data/repositories/order_repository.dart`
- `lib/data/repositories/product_repository.dart`
- `lib/data/repositories/settings_repository.dart`
- `lib/features/auth/providers/auth_provider.dart`
- `lib/features/auth/screens/login_screen.dart`
- `lib/features/auth/screens/pin_screen.dart`
- `lib/features/checkout/providers/checkout_provider.dart`
- `lib/features/checkout/screens/checkout_screen.dart`
- `lib/features/checkout/screens/success_screen.dart`
- `lib/features/orders/providers/order_provider.dart`
- `lib/features/orders/screens/order_detail_screen.dart`
- `lib/features/orders/screens/order_list_screen.dart`
- `lib/features/pos/providers/cart_provider.dart`
- `lib/features/pos/providers/product_provider.dart`
- `lib/features/pos/screens/pos_screen.dart`
- `lib/features/products/screens/product_form_screen.dart`
- `lib/features/products/screens/product_list_screen.dart`
- `lib/features/settings/screens/settings_screen.dart`
- `lib/main.dart`
- `lib/services/product_image_service.dart`
- `lib/shared/widgets/barcode_scanner_dialog.dart`
- `pubspec.lock`
- `pubspec.yaml`

### Removed (29)

- `.env.example`
- `android/app/src/main/kotlin/com/nexuspos/nexus_pos/MainActivity.kt`
- `assets/logo.png`
- `lib/core/utils/pin_hasher.dart`
- `lib/data/local/daos/sync_dao.dart`
- `lib/data/local/daos/sync_dao.g.dart`
- `lib/data/local/tables/sync_queue_table.dart`
- `lib/data/remote/cashier_remote.dart`
- `lib/data/remote/order_remote.dart`
- `lib/data/remote/product_remote.dart`
- `lib/data/remote/supabase_config.dart`
- `lib/data/repositories/sync_repository.dart`
- `lib/features/checkout/widgets/card_payment.dart`
- `lib/features/checkout/widgets/cash_payment.dart`
- `lib/features/dashboard/providers/dashboard_provider.dart`
- `lib/features/dashboard/screens/dashboard_screen.dart`
- `lib/features/dashboard/widgets/metric_card.dart`
- `lib/features/dashboard/widgets/top_products_chart.dart`
- `lib/features/pos/widgets/cart_item_tile.dart`
- `lib/features/pos/widgets/cart_panel.dart`
- `lib/features/pos/widgets/category_tabs.dart`
- `lib/features/pos/widgets/product_card.dart`
- `lib/features/pos/widgets/product_grid.dart`
- `lib/services/connectivity_service.dart`
- `lib/services/sync_service.dart`
- `lib/shared/widgets/empty_state.dart`
- `lib/shared/widgets/loading_overlay.dart`
- `lib/shared/widgets/sync_indicator.dart`
- `test/widget_test.dart`
