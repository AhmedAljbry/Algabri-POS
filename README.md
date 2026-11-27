<p align="center">
  <img src="assets/branding/logo.png" alt="Algabri POS Logo" width="120" />
</p>

<h1 align="center">Algabri POS · الجبري لنقاط البيع</h1>

<p align="center">
  <strong>مبيعات أذكى، وإدارة أسهل.</strong><br />
  <strong>Smart Sales. Simple Business.</strong>
</p>

<p align="center">
  تطبيق أندرويد محلي لإدارة نقاط البيع والمخزون والفواتير للمتاجر والمشاريع الصغيرة — يعمل بالكامل دون اتصال بالإنترنت.<br />
  An offline-first Android point-of-sale and inventory application for small stores, powered by Flutter and local SQLite.
</p>

---

## نظرة عامة (بالعربية)

**الجبري لنقاط البيع (Algabri POS)** هو تطبيق أندرويد لإدارة المبيعات والمخزون للمتاجر الصغيرة، يحفظ جميع بيانات النشاط التجاري محليًا على الجهاز باستخدام قاعدة بيانات SQLite دون الحاجة لاتصال مستمر بالإنترنت.

### المميزات الرئيسية

- **الحسابات والصلاحيات المحلية:** عند التشغيل الأول يتم إنشاء حساب المالك محليًا وعرض رمز استرداد لمرة واحدة، مع إمكانية إنشاء حسابات للكاشير برقم دخول (PIN) وتطبيق الصلاحيات على مستوى مستودع البيانات.
- **شاشة البيع السريعة:** البحث بالاسم أو الباركود، مسح الباركود بالكاميرا محليًا (عبر مكتبة ZXing المدمجة) أو بأجهزة المسح المتصلة (HID)، تطبيق الخصومات على الصنف أو الفاتورة، وتعليق الفواتير.
- **طرق الدفع والمرتجعات:** تسجيل الدفع النقدي وحساب الباقي، وتوثيق مدفوعات البطاقة والتحويل البنكي التي يتم التحقق منها خارج التطبيق، مع دعم المرتجع الكامل بصلاحية المالك.
- **إدارة المنتجات والمخزون:** دعم التصنيفات، رمز الصنف (SKU)، الباركود، التكلفة والسعر، تنبيهات الحد الأدنى للمخزون، صور المنتجات المحلية، بالإضافة إلى استيراد وتصدير CSV الآمن (مع التراجع التلقائي عند فشل التحقق).
- **الإيصالات والفوترة:** إنشاء إيصالات PDF حرارية بمقاسي `58 mm` و `80 mm` بخطوط مدمجة، ودعم رمز الاستجابة السريعة (ZATCA TLV) من 5 حقول لضريبة القيمة المضافة السعودية في فواتير الريال السعودي المؤهلة.
- **التقارير والنسخ الاحتياطي المشفر:** تقارير المبيعات، المرتجعات، المصروفات، والأرباح التقديرية، مع إمكانية تصدير واستعادة نسخ احتياطية محلية محمية بكلمة مرور، وتفعيل نسخة يومية خاصة أثناء تسجيل دخول المالك.
- **واجهة ثنائية اللغة:** دعم كامل للغتين العربية والإنجليزية، مع المظهر الفاتح والداكن.

---

## Overview (English)

Algabri POS is an Android register and inventory application for small stores. The device keeps the business ledger in SQLite. The first launch creates a local owner and displays a recovery code. The owner can create cashier accounts, configure tax and receipts, and export encrypted backups. Owners can enable a daily private copy while signed in.

### Daily Use

1. Create the owner account and store the recovery code away from the device.
2. Add products and stock. Create a cashier account in Settings if needed.
3. Use the register to scan, search, apply discounts, or suspend a sale.
4. Record cash, a verified external card payment, or a verified bank transfer. The app stores payment records; payment processing occurs outside the app.
5. Open an invoice from sales history to share or print it. An owner can record a full return. Android printing requires a compatible print service.
6. Export a password-protected local backup and keep a copy on separate media. Restoring replaces the workspace after verification and keeps an encrypted safety copy. Local owner credentials remain in place. The format caps each archive at 24 MiB and the combined product images at 9 MiB.

Use the focused barcode search field with keyboard-style scanners that send Enter. Product CSV imports add rows and roll back the whole import if validation fails. Exports use the same headers as the importer and escape cells that spreadsheet software could interpret as formulas.

---

## Architecture & Data

- **UI & State:** Flutter Material 3 screens, Riverpod state management, and GoRouter navigation with local session redirects.
- **Database:** Drift schema 5 over SQLite. Repositories enforce roles, store invoice snapshots, and commit invoice numbering, items, audit records, and stock changes atomically.
- **Precision:** Integer minor currency units drive new sale calculations. Legacy `REAL` columns remain readable and are preserved alongside new exact amounts.
- **Android Integration:** User-selected Android files use the Storage Access Framework. Camera results and product photos stay in the app sandbox. Android system sharing and printing hand data to the service the user selects.
- **Offline Assets:** Bundled `DejaVu Sans` fonts and on-device `ZXing` barcode recognition are available offline.
- **Package Isolation:** `com.algabri.pos` installs alongside the original `com.nexuspos.nexus_pos`. Android isolates their private databases. The schema migration preserves legacy records when a compatible legacy database is explicitly provided in the same sandbox. Existing Nexus installations remain the holders of their own data, and the Algabri backup format applies to Algabri workspace data.
- **Tax & E-Invoicing Note:** Saudi VAT configuration can produce an Arabic or bilingual simplified invoice PDF with the five-field TLV QR for qualifying SAR sales. Consult the applicable ZATCA requirements before using the app to issue tax invoices. Phase 2 onboarding, XML stamping, and submission require additional implementation ([ZATCA e-invoicing guidance](https://zatca.gov.sa/en/E-Invoicing/Introduction/Guidelines/Pages/default.aspx)).

---

## Run Locally · التشغيل محلياً

The Android project targets API 36 and supports Android 7.0 (API 24) and higher. This checkout was developed with Flutter 3.50.1, Dart 3.14, JDK 17, AGP 9.3.1, and Gradle 9.5.0. Build dependencies are retrieved during development, and the installed release keeps business operations local.

```sh
flutter doctor -v
flutter pub get
dart run build_runner build
flutter analyze
flutter test
flutter run -d <android-device-id>
```

---

## Documentation · الوثائق والتقارير

- [Delivery Report](DELIVERY_REPORT.md)
- [Security Audit](SECURITY_AUDIT.md)
- [Test Report](TEST_REPORT.md)
- [Offline Verification](OFFLINE_VERIFICATION.md)
- [Release Checklist](RELEASE_CHECKLIST.md)
- [Privacy Policy](PRIVACY_POLICY.md)
- [Google Play Listing (AR)](GOOGLE_PLAY_LISTING_AR.md) · [Google Play Listing (EN)](GOOGLE_PLAY_LISTING_EN.md)

---

## Credits & License · الحقوق والترخيص

Based on Nexus POS by Mohammed Hussein Saleh Ba Abbad. Original MIT terms remain in [LICENSE](LICENSE). Bundled assets and dependencies are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
