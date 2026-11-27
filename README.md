<p align="center">
  <img src="assets/branding/logo.png" alt="Algabri POS Logo" width="110" height="110" />
</p>

<h1 align="center">Algabri POS · الجبري لنقاط البيع</h1>

<p align="center">
  <strong>Smart Sales. Simple Business. · مبيعات أذكى، وإدارة أسهل.</strong>
</p>

<p align="center">
  <em>A practical, 100% offline-first Android Point of Sale & inventory system built with Flutter and SQLite — engineered for reliability, local data ownership, and Saudi retail workflows.</em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.50+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter"/>
  <img src="https://img.shields.io/badge/Dart-3.14+-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart"/>
  <img src="https://img.shields.io/badge/Android-API_24--36-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android"/>
  <img src="https://img.shields.io/badge/SQLite-Drift_Schema_5-003B57?style=for-the-badge&logo=sqlite&logoColor=white" alt="SQLite"/>
  <img src="https://img.shields.io/badge/Security-PBKDF2_%26_AES--GCM-059669?style=for-the-badge" alt="Security"/>
  <img src="https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge" alt="License"/>
</p>

---

## نظرة عامة سريعة (العربية)

**الجبري لنقاط البيع (Algabri POS)** هو نظام نقاط بيع وإدارة مخزون عملي يعمل **بالكامل دون اتصال بالإنترنت** على أجهزة أندرويد (الهواتف والأجهزة اللوحية). يحفظ التطبيق جميع بيانات النشاط التجاري محليًا في قاعدة بيانات **SQLite** مع عزل كامل للبيانات، ودعم كامل للغتين **العربية والإنجليزية** والمظهرين الفاتح والداكن.

- **حسابات محلية محمية:** إنشاء حساب المالك محليًا مع رمز استرداد لمرة واحدة، وإدارة حسابات الكاشير برقم دخول (PIN) مع فرض الصلاحيات في طبقة البيانات والتوجيه.
- **نقطة بيع سريعة:** مسح الباركود بالكاميرا محليًا (ZXing) أو بأجهزة المسح (HID)، خصومات على الصنف أو الفاتورة، تعليق المبيعات، ودعم النقد والتحويل البنكي والبطاقة الخارجية والمرتجع الكامل.
- **إيصالات PDF ورمز ZATCA:** طباعة ومشاركة إيصالات حرارية (`58mm` و `80mm`) بخطوط مدمجة، مع رمز QR بصيغة ZATCA TLV (5 حقول) لفواتير ضريبة القيمة المضافة المؤهلة.
- **نسخ احتياطي مشفّر:** تصدير واستعادة نسخ احتياطية محلية محمية بكلمة مرور بتشفير AES-GCM، مع خيار النسخة اليومية التلقائية أثناء تسجيل دخول المالك.

---

## 🌟 What is Algabri POS?

**Algabri POS** (`com.algabri.pos`) is a local-first point of sale, inventory, and business ledger application for small retail stores. Unlike cloud-dependent POS apps, **100% of business operations run locally on the device** with zero external servers, zero telemetry, and no internet requirement during daily use.

Every sale, stock movement, invoice number, and audit log entry is committed **atomically** inside SQLite using integer minor currency units to prevent floating-point rounding drift.

---

## ✨ Key Features

### 🛒 Point of Sale (Register)
- **Fast Product Lookup:** Search by product name, SKU, or barcode, with category filtering.
- **Dual Barcode Support:** On-device Android camera scanner powered by bundled **ZXing** (`OfflineBarcodeReader.kt`) plus instant support for keyboard-emulating **HID barcode scanners**.
- **Flexible Cart & Discounts:** Line-item and invoice-level discounts, inclusive or exclusive VAT calculation, and **suspended (held) sales**.
- **Atomic Stock Protection:** Prevents overselling and deducts inventory in the same database transaction as the invoice.

### 💳 Checkout & Returns
- **Payment Recording:** Cash (with automatic change calculation) and manual recording of externally verified **Card** and **Bank Transfer** payments.
- **Owner-Authorized Full Returns:** Restores stock, logs audit entries, and preserves full invoice snapshots.
- **Exact Currency Math:** Integer minor currency units drive all new sale calculations.

### 🧾 Receipts & ZATCA Phase 1
- **Thermal PDF Receipts:** Generates `58 mm` and `80 mm` receipts using locally bundled **DejaVu Sans** fonts for crisp Arabic and English rendering.
- **ZATCA TLV QR Code:** Produces Arabic or bilingual simplified tax invoices with the 5-field TLV QR (seller name, VAT number, timestamp, total, VAT amount) for qualifying SAR sales.
  > *Note: Phase 2 ZATCA onboarding, XML stamping, and government API submission require additional implementation ([ZATCA Guidance](https://zatca.gov.sa/en/E-Invoicing/Introduction/Guidelines/Pages/default.aspx)).*
- **Share & Print:** Hands PDFs directly to Android's native print service or share sheet.

### 📦 Products & Inventory (Owner Only)
- **Full Catalog Management:** Categories, SKU, barcode, cost price, selling price, minimum stock alerts, archiving, restocking, and stock adjustments.
- **Local Image Sandbox:** Product photos are captured/picked via Android's Storage Access Framework and stored strictly inside the app's private directory.
- **Safe CSV Import & Export:** Atomic rollback if any row fails validation, plus formula-injection escaping on exports. A ready-to-import sample catalog is provided at [`examples/sample_products.csv`](examples/sample_products.csv).

### 📊 Business, Reports & Encrypted Backups
- **Reports & Expenses:** Date-filtered sales summaries, net sales, returns, expenses, estimated profit, customer purchase history, and data exports.
- **AES-GCM Encrypted Backups:** Password-protected workspace archives (capped at `24 MiB` total and `9 MiB` for product images) with integrity verification and encrypted pre-restore safety copies.
- **Scheduled Daily Copy:** Optional daily local backup while the owner is signed in, with passphrases protected via **Android Keystore** (`BackupCredentialStore.kt`).

### 👥 Role-Based Access Control
- **Local Owner:** Password-protected account created on first launch with a one-time cryptographic recovery code.
- **Cashier Accounts:** PIN-based sign-in managed by the owner, restricted from catalog editing, reports, settings, and returns.
- **Defense in Depth:** Role permissions are enforced at both **GoRouter** navigation guards and **repository** boundaries.

---

## 🏗️ Architecture

```text
lib/
├── app/                         # App root, startup, theme, appearance (AR/EN, Light/Dark), router, shell
├── core/
│   ├── auth/                    # Local PBKDF2 credentials & 8-hour session state
│   ├── constants/               # VAT, currency & app constants
│   ├── models/                  # Domain models & integer minor-unit sale totals
│   └── utils/                   # PDF receipt generator, ZATCA TLV encoder, safe CSV utilities
├── data/
│   ├── local/                   # Drift (SQLite) database (Schema 5), DAOs & tables
│   └── repositories/            # Role-enforced business logic (Auth, Business, Order, Product, Settings)
├── features/
│   ├── auth/                    # Local owner onboarding, login, recovery & cashier PIN screens
│   ├── business/                # Business hub, reports, records & encrypted backup/restore UI
│   ├── checkout/                # Checkout flow, payment recording & receipt success screen
│   ├── orders/                  # Sales history, invoice detail & full return workflow
│   ├── pos/                     # Register screen, search/barcode & cart state
│   ├── products/                # Product catalog CRUD, stock adjustment & CSV import/export
│   └── settings/                # Store tax/receipt config, cashier management & appearance
├── services/                    # AES-GCM backup codec/service/scheduler, local documents & product images
├── shared/widgets/              # Barcode scanner dialog, local image widget & shared UI components
└── main.dart                    # Application entry point

android/app/src/main/kotlin/com/algabri/pos/
├── MainActivity.kt              # Flutter embedding & platform channel bridge
├── OfflineBarcodeReader.kt      # On-device ZXing barcode decoder
└── BackupCredentialStore.kt     # Android Keystore-backed passphrase storage
```

---

## 🛠️ Tech Stack

| Category | Technology | Purpose |
| :--- | :--- | :--- |
| **Framework** | Flutter `3.50+` (Material 3) | Cross-platform UI with Arabic RTL & English LTR |
| **Language** | Dart `3.14+` & Kotlin | App logic & Android native bridges |
| **Local Database** | Drift `2.35+` (`sqlite3`) | Offline-first SQLite persistence (Schema 5) |
| **State Management** | `flutter_riverpod` | Reactive state & dependency injection |
| **Navigation** | `go_router` | Declarative routing with local session guards |
| **Cryptography** | `pointycastle` & `crypto` | PBKDF2-HMAC-SHA-256 (600k iterations) & AES-GCM |
| **Barcode Scanning** | Bundled ZXing (Android) | 100% offline camera & HID scanner support |
| **PDF & Printing** | `pdf` & `printing` | 58mm / 80mm thermal receipts with bundled `DejaVuSans` |
| **Android Platform** | Min API 24 / Target API 36 | Android 7.0+ support with Storage Access Framework |

---

## 🔒 Security Highlights

| Control | Implementation |
| :--- | :--- |
| **Password & PIN Hashing** | PBKDF2-HMAC-SHA-256 with **600,000 iterations** and unique random salts |
| **Brute-Force Protection** | Persistent **5-attempt lockout** on login and recovery; **8-hour** session timeout |
| **Encrypted Backups** | Versioned **AES-GCM** archive envelope + Android Keystore for scheduled passphrases |
| **Atomic Ledger** | Invoice numbering, line items, stock deduction, and audit logs commit in one SQLite transaction |
| **Zero Cloud / Zero Telemetry** | No bundled `.env`, no remote analytics, and no ML Kit transport dependencies |
| **Package Isolation** | Distinct Android ID (`com.algabri.pos`) keeps workspace isolated from legacy installations |

> Full verification details are available in [SECURITY_AUDIT.md](SECURITY_AUDIT.md), [OFFLINE_VERIFICATION.md](OFFLINE_VERIFICATION.md), and [TEST_REPORT.md](TEST_REPORT.md).

---

## 🚀 Getting Started

### Prerequisites
- **Flutter SDK** `3.50.1` (Dart `3.14+`)
- **JDK 17**, **AGP 9.3.1**, **Gradle 9.5.0**
- **Android device or emulator** (Android 7.0 / API 24 or higher)

### Run Locally

```bash
# 1. Clone the repository
git clone https://github.com/AhmedAljbry/Algabri-POS.git
cd Algabri-POS

# 2. Verify environment & install dependencies
flutter doctor -v
flutter pub get

# 3. Generate Drift database code (if needed)
dart run build_runner build --delete-conflicting-outputs

# 4. Run static analysis & tests
flutter analyze
flutter test

# 5. Launch on a connected Android device
flutter run -d <android-device-id>
```

### Build Release APK / AAB

```bash
flutter build apk --release
flutter build appbundle --release
```

---

## 📚 Project Documentation

- [Delivery Report](DELIVERY_REPORT.md) — Release scope, build artifacts & verification summary
- [Security Audit](SECURITY_AUDIT.md) — Threat model, cryptographic controls & dependency inventory
- [Test Report](TEST_REPORT.md) — Unit, widget & offline integration test results
- [Offline Verification](OFFLINE_VERIFICATION.md) — Airplane-mode verification log
- [Release Checklist](RELEASE_CHECKLIST.md) — Play Console & signing readiness checklist
- [Privacy Policy](PRIVACY_POLICY.md) — Offline-only data handling policy
- [Google Play Listing (AR)](GOOGLE_PLAY_LISTING_AR.md) · [Google Play Listing (EN)](GOOGLE_PLAY_LISTING_EN.md)

---

## 📄 Credits & License

Developed by **Eng. Ahmed Algabri** (`تطوير: م. أحمد الجبري`).

Based on **Nexus POS** by Mohammed Hussein Saleh Ba Abbad. Original MIT terms are preserved in [LICENSE](LICENSE), and bundled fonts/libraries are documented in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

<p align="center">
  <sub>Built with Flutter • 100% Offline-First • Arabic & English • ZATCA Phase 1 Ready</sub>
</p>
