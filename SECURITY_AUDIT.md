# Algabri POS security audit

## Baseline architecture

The starting Android application used Flutter, Riverpod and GoRouter. Drift maintained a version 4 SQLite database for settings, products, orders, cashiers and pending synchronization. Product images lived in app-private storage and could be mirrored to a public storage bucket. Supabase supplied owner authentication, session restoration, storage and bidirectional synchronization. The app generated receipts locally and used Android's camera, printing and sharing facilities. The original source and local edits were archived before implementation.

## Verified baseline findings

| Severity | Finding and source | Remediation target |
| --- | --- | --- |
| High | `lib/data/repositories/auth_repository.dart` queued cashier PIN hashes and salts, and `lib/services/sync_service.dart` sent them to the configured backend. `lib/core/utils/pin_hasher.dart` used one salted SHA-256 calculation for four-digit PINs. | Remove the queue and remote services. Require stronger local credentials, slow hashing and persistent attempt limits. |
| High | `lib/data/repositories/order_repository.dart` committed the invoice and lines before deducting stock. `lib/data/local/daos/product_dao.dart` clamped insufficient stock to zero. | Commit invoices, numbering, stock and audit records together. Reject insufficient inventory. |
| High | `lib/app/router.dart` and product, settings and order repositories did not enforce role-based access. Order history filtered cashier records in its screen. | Enforce authorization at routing and repository boundaries. |
| High | `lib/features/auth/providers/auth_provider.dart` granted owner access to any user returned by Supabase sign-in. `lib/app/app_startup.dart` assigned owner access to a restored remote session. | Replace remote registration and restoration with one local owner and local recovery. |
| Medium | `lib/services/product_image_service.dart` served public cloud-image URLs and resolved filenames directly under an app directory. `lib/features/pos/widgets/product_card.dart` fetched remote images. | Restrict filenames and use local image storage. |
| Medium | `pubspec.yaml` bundled `.env`. The main Android manifest allowed internet and network-state access. Sync logs could include identifiers and backend errors. | Exclude environment assets, remove the cloud code and verify merged permissions. |
| Medium | The original upgrade from schema 3 to 4 deleted same-name products. | Preserve records in subsequent upgrades and test against a legacy fixture. |
| Medium | `lib/core/utils/pdf_generator.dart` used current business settings when reprinting an existing receipt and generated a VAT QR even without a VAT number. | Snapshot issuer details and validate VAT QR inputs. |
| Medium | `lib/features/checkout/widgets/card_payment.dart` showed simulated approval without a terminal transaction. | Require explicit confirmation of externally completed payments. |

Source review establishes how these paths behave. It does not establish that an earlier installation transmitted data or that a remote tenant was compromised.

## Remediation and verification

- Removed cloud Dart code, the bundled environment file, synchronization queues, public image loading, and session restoration from a remote account. Schema 5 retains sale and stock records while removing old queued payloads. Existing cashier accounts require a new local PIN.
- Local owner passwords and cashier PINs use PBKDF2-HMAC-SHA-256 with 600,000 iterations and random salts. Login and recovery use persistent five-attempt lockouts, and sessions end on sign-out, lapse after eight hours, or end when the process is restarted. The recovery token is randomly generated, is displayed to the owner once, and rotates after use. Supported Android versions use the system key-derivation provider and older platforms use the same PBKDF2 function in Dart. [Android cryptographic providers](https://developer.android.com/reference/javax/crypto/SecretKeyFactory)
- The Android build initially inherited Google ML Kit’s transport scheduler. Google documents SDK performance metrics. The final app switches to bundled ZXing and removes the photo picker’s optional Google Play module registration. [ML Kit terms and privacy](https://developers.google.com/ml-kit/terms)
- The SQLite database remains in Android app-private storage. Owner exports use a versioned AES-GCM envelope. Restore validates record types and relationships, keeps an encrypted safety copy, and replaces records in one transaction. The optional foreground backup schedule stores its passphrase using Android Keystore-backed encryption.
- Reviewed the checked-in manifests, Gradle files, package lock sources, generated Drift files, platform channels and runtime network entry points. The Gradle wrapper JAR supplied by the installed Flutter SDK matched its cached SDK artifact. The Gradle distribution checksum is pinned. No tracked workflow, submodule, custom non-sample hook, AAR, or native shared library was present in the original Git tree.

## Dependency inventory

The final lockfile contained 122 hosted Dart packages, including build and test tools, and the Android release runtime resolved 54 Maven coordinates. OSV returned no matching advisories for those exact package names and versions during this check. The result does not cover unindexed advisories or replace reviewing native components. All hosted Dart packages examined locally had license files. The Android package resolves Flutter engine and AndroidX artifacts and ZXing. The complete Maven and advisory snapshots are under `build/reports/algabri`. [OSV API documentation](https://google.github.io/osv.dev/api/)

## Remaining security boundaries

Physical-device security and Android isolation remain part of the threat model. The database itself relies on Android storage protections, and the optional private scheduled copies remain on the same device until explicitly exported. The audit is source, dependency, and artifact verification. It does not establish the absence of undisclosed dependency vulnerabilities or protect against device compromise.
