<p align="center">
  <img src="assets/logo.png" alt="Nexus POS Logo" width="100" height="100" style="border-radius: 20px"/>
</p>

<h1 align="center">⚡ Nexus POS</h1>

<p align="center">
  <strong>Offline-First Point of Sale for Saudi Retail</strong>
</p>

<p align="center">
  <em>A modern, beautifully crafted tablet POS system built with Flutter — designed to work offline first and sync seamlessly when connected.</em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.6+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter"/>
  <img src="https://img.shields.io/badge/Dart-3.6+-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart"/>
  <img src="https://img.shields.io/badge/Supabase-Cloud_Sync-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white" alt="Supabase"/>
  <img src="https://img.shields.io/badge/SQLite-Offline_DB-003B57?style=for-the-badge&logo=sqlite&logoColor=white" alt="SQLite"/>
  <img src="https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge" alt="License"/>
</p>

---

## 🌟 What is Nexus POS?

**Nexus POS** is a production-ready, offline-first point of sale application built specifically for **Saudi retail stores**. It runs on Android tablets in landscape mode and provides everything a small-to-medium retail store needs: product management, barcode scanning, cart operations, checkout with cash/card, PDF receipt generation with **ZATCA Phase 1 QR codes**, order history, sales dashboard, multi-cashier support, and bidirectional cloud sync.

The app is designed to **never lose a sale** — all transactions are stored locally in SQLite and automatically synced to Supabase when internet connectivity is available. Even if the network drops mid-shift, every order is safely persisted and queued for upload.

---

## ✨ Key Features

### 🛒 Point of Sale (POS)
- **Product grid** with category filtering (Food, Beverages, Snacks, Dairy, Household, Personal Care, Other)
- **Real-time search** across all products by name
- **Barcode scanning** via device camera with automatic product lookup
- **Smart cart** with increment, decrement, remove, and clear operations
- **Stock tracking** — prevents selling more than available inventory
- **Haptic feedback** on all interactions for tactile confirmation

### 💳 Checkout
- **Cash payments** with amount-received and change calculation
- **Card payments** (simulated for POS terminals without payment SDK integration)
- **Invoice numbering** with SHA-256 hash chain for tamper-evident records
- **Automatic stock deduction** on order completion
- **Animated success screen** with confetti-style feedback

### 🧾 Receipts & ZATCA Compliance
- **PDF receipt generation** in 58mm thermal printer format
- **ZATCA Phase 1 TLV QR code** embedded in every receipt — compliant with Saudi e-invoicing regulations
- QR encodes: seller name, VAT number, timestamp, total, and VAT amount
- **Share receipts** via any installed app (WhatsApp, email, Bluetooth, etc.)

### 📦 Product Management (Owner Only)
- **Full CRUD** — create, edit, and soft-delete products
- **Image support** — capture from camera or pick from gallery
- **Image sync** — local images automatically uploaded to Supabase Storage
- **Barcode assignment** — scan or type barcode for each product
- **Category assignment** from predefined list
- **Stock quantity management**

### 📊 Sales Dashboard
- **Today's revenue** at a glance
- **Today's order count** and **average order value**
- **Top-selling products chart** — horizontal bar chart of best performers
- All metrics update in real-time from local database

### 📋 Order History
- **Complete order list** with search by invoice number
- **Date filters** — Today, This Week, This Month, All
- **Order detail view** with full line-item breakdown
- **Sync status indicator** — see which orders have been uploaded to cloud
- **Cashiers see only their own orders** — role-based filtering

### 👥 Role-Based Access Control
- **Owner role** — full access to all features (Products, Dashboard, Settings, Cashier management)
- **Cashier role** — restricted to POS, Orders, and Settings (PIN change only)
- **PIN-based cashier login** — 4-digit PIN with SHA-256 + salt hashing
- **Owner login** via Supabase email/password authentication

### ⚙️ Settings & Management
- **Store configuration** — name, address, VAT number
- **Cashier management** — create, rename, reset PIN, deactivate/reactivate
- **Sync dashboard** — view pending operations, failed syncs, last sync time
- **Manual sync trigger** with retry for failed operations
- **PIN change** for logged-in user

### 🔄 Offline-First Cloud Sync
- **Bidirectional sync** — push local changes, pull remote updates
- **Queue-based architecture** — every mutation enqueues a sync entry
- **Last-Write-Wins (LWW)** merge strategy for conflict resolution
- **Automatic sync** on login, connectivity change, and every 60 seconds
- **Backfill detection** — automatically identifies unsynced records and queues them
- **Real-time sync indicator** in the top bar showing current status (synced, syncing, pending, offline, error)

---

## 🏗️ Architecture

```
lib/
├── app/                    # App shell, router, theme, startup
│   ├── app.dart            # Root widget with Riverpod
│   ├── app_startup.dart    # DB seeding, session restore, sync start
│   ├── router.dart         # GoRouter with animated transitions
│   ├── shell_screen.dart   # NavigationRail with glassmorphism
│   └── theme.dart          # Design tokens and ThemeData
│
├── core/                   # Shared utilities and constants
│   ├── constants/          # VAT rate, currency, categories
│   ├── models/             # Domain models (Product, Order, CartItem)
│   └── utils/              # PDF generator, PIN hasher, ZATCA TLV, Invoice hasher
│
├── data/                   # Data layer
│   ├── local/              # Drift (SQLite) database, tables, DAOs
│   ├── remote/             # Supabase API clients (products, orders, cashiers)
│   └── repositories/       # Business logic orchestration
│
├── features/               # Feature modules
│   ├── auth/               # Login screen, PIN screen, auth provider
│   ├── checkout/           # Checkout flow, payment methods, success screen
│   ├── dashboard/          # Metrics dashboard with charts
│   ├── orders/             # Order history and detail views
│   ├── pos/                # Main POS screen, cart, product grid
│   ├── products/           # Product CRUD (owner only)
│   └── settings/           # Store settings, cashier management, sync
│
├── services/               # Application services
│   ├── connectivity_service.dart    # Network state monitoring
│   ├── product_image_service.dart   # Image capture, storage, upload
│   └── sync_service.dart            # Core sync engine (648 lines)
│
├── shared/                 # Shared widgets
│   └── widgets/            # Reusable UI components (sync indicator, barcode scanner)
│
└── main.dart               # Entry point
```

---

## 🛠️ Tech Stack

| Category | Technology | Purpose |
|----------|-----------|---------|
| 🎯 **Framework** | Flutter 3.6+ | Cross-platform UI |
| 📱 **Platform** | Android (tablet, landscape) | Target device |
| 🗄️ **Local Database** | Drift (SQLite) | Offline-first data persistence |
| ☁️ **Cloud Backend** | Supabase | Auth, Postgres DB, Storage, Realtime |
| 🧠 **State Management** | Riverpod | Reactive state with providers |
| 🧭 **Navigation** | GoRouter | Declarative routing with transitions |
| 📷 **Barcode Scanner** | mobile_scanner | Camera-based barcode reading |
| 📄 **PDF Generation** | pdf + printing | Thermal receipt generation |
| 🔐 **Security** | crypto + flutter_secure_storage | SHA-256 hashing, secure PIN storage |
| 🖼️ **Image Caching** | cached_network_image | Efficient product image loading |
| 🌐 **Connectivity** | connectivity_plus | Online/offline detection |
| 📐 **QR Codes** | qr_flutter | ZATCA QR code rendering |
| 🆔 **UUID** | uuid | Unique record identifiers |
| 📅 **Formatting** | intl | Date and currency formatting |
| 🌍 **Environment** | flutter_dotenv | `.env` configuration management |

---

## 🚀 Getting Started

### Prerequisites

- **Flutter SDK** 3.6.0 or higher
- **Android Studio** or **VS Code** with Flutter extension
- **Android device** or emulator (tablet recommended, landscape mode)
- **Supabase account** (free tier works perfectly)

### 1️⃣ Clone the Repository

```bash
git clone https://github.com/YOUR_USERNAME/nexus-pos.git
cd nexus-pos
```

### 2️⃣ Set Up Environment Variables

Copy the example environment file and fill in your Supabase credentials:

```bash
cp .env.example .env
```

Edit `.env` with your Supabase project details:

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here
```

> 💡 **Where to find these?** Go to your [Supabase Dashboard](https://supabase.com/dashboard) → Project Settings → API → Copy the **URL** and **anon/public** key.

### 3️⃣ Set Up Supabase Database

Create the following tables in your Supabase SQL editor:

<details>
<summary>📋 Click to expand SQL schema</summary>

```sql
-- Products table
CREATE TABLE products (
  id UUID PRIMARY KEY,
  name TEXT NOT NULL,
  price DOUBLE PRECISION NOT NULL,
  category TEXT NOT NULL,
  stock_qty INTEGER DEFAULT 0,
  barcode TEXT,
  image_filename TEXT,
  image_url TEXT,
  is_deleted BOOLEAN DEFAULT FALSE,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL
);

-- Orders table
CREATE TABLE orders (
  id UUID PRIMARY KEY,
  invoice_number TEXT NOT NULL,
  cashier_name TEXT NOT NULL,
  subtotal DOUBLE PRECISION NOT NULL,
  tax_amount DOUBLE PRECISION NOT NULL,
  total DOUBLE PRECISION NOT NULL,
  payment_method TEXT NOT NULL,
  amount_received DOUBLE PRECISION,
  change_amount DOUBLE PRECISION,
  previous_hash TEXT DEFAULT '0',
  created_at BIGINT NOT NULL
);

-- Order items table
CREATE TABLE order_items (
  id UUID PRIMARY KEY,
  order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
  product_id UUID NOT NULL,
  product_name TEXT NOT NULL,
  product_price DOUBLE PRECISION NOT NULL,
  quantity INTEGER NOT NULL,
  subtotal DOUBLE PRECISION NOT NULL
);

-- Cashier profiles table
CREATE TABLE cashier_profiles (
  id UUID PRIMARY KEY,
  name TEXT NOT NULL,
  pin_hash TEXT NOT NULL,
  pin_salt TEXT NOT NULL,
  is_active BOOLEAN DEFAULT TRUE,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL
);

-- Enable RLS on all tables
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE cashier_profiles ENABLE ROW LEVEL SECURITY;

-- Create a public storage bucket for product images
INSERT INTO storage.buckets (id, name, public) VALUES ('product-images', 'product-images', true);
```

</details>

### 4️⃣ Install Dependencies

```bash
flutter pub get
```

### 5️⃣ Generate Drift Code (if needed)

```bash
dart run build_runner build --delete-conflicting-outputs
```

### 6️⃣ Run the App

```bash
flutter run
```

### 7️⃣ Build Release APK

```bash
flutter build apk --release
```

The APK will be at: `build/app/outputs/flutter-apk/app-release.apk`

---

## 🔒 Security

| Aspect | Implementation |
|--------|---------------|
| 🔑 **PIN Storage** | SHA-256 hash with random 16-byte salt — plain PINs are never stored |
| 🌐 **API Keys** | Supabase anon key (client-side, public by design) loaded from `.env` |
| 🛡️ **Data Protection** | Row Level Security (RLS) on Supabase tables |
| 📵 **Backup** | `android:allowBackup="false"` prevents data extraction |
| 🔗 **Invoice Integrity** | SHA-256 hash chain — each invoice references the previous hash |
| 🚫 **No Secrets in Code** | All credentials loaded via `flutter_dotenv` from `.env` (gitignored) |

---

## 🎨 Design Philosophy

Nexus POS follows a **premium, glassmorphism-inspired design language**:

- 🎯 **Curated color palette** — Primary Blue (`#1A56DB`), Accent Green (`#059669`), Warning Amber, Error Red
- 🪟 **Glassmorphism** — frosted glass effects on nav rail, cards, and overlays
- ✨ **Micro-animations** — smooth page transitions, scale-on-tap buttons, fade-in lists, staggered item animations
- 📱 **Landscape-first** — designed for tablet use with split-panel layouts (65/35 POS, 55/45 checkout)
- 🎭 **Haptic feedback** — light impact on add-to-cart, heavy impact on errors, medium on PIN success
- 🧭 **Intuitive navigation** — animated NavigationRail with active state indicators

---

## 🗂️ Project Structure

```
nexus-pos/
├── 📁 android/          # Android platform config
├── 📁 assets/           # App logo
├── 📁 lib/              # Dart source code (75 files)
├── 📁 test/             # Test stubs
├── 📄 .env.example      # Environment template
├── 📄 .gitignore        # Ignores .env, build/, etc.
├── 📄 pubspec.yaml      # Dependencies & Flutter config
└── 📄 README.md         # You are here!
```

---

## 📱 Offline-First Architecture

```
┌─────────────────────────────────────────────────────┐
│                    Flutter App                        │
│  ┌──────────┐  ┌──────────┐  ┌──────────────────┐   │
│  │   UI      │  │ Riverpod │  │   Repositories   │   │
│  │ Features  │→ │ Providers│→ │   (Business       │   │
│  │           │  │          │  │    Logic)         │   │
│  └──────────┘  └──────────┘  └───────┬──────────┘   │
│                                       │               │
│                          ┌───────────┴──────────┐    │
│                          ▼                      ▼    │
│                   ┌────────────┐        ┌──────────┐ │
│                   │  Drift DB  │        │  Sync    │ │
│                   │  (SQLite)  │        │  Queue   │ │
│                   │  ══════════│        │  ════════│ │
│                   │  Products  │        │  Pending │ │
│                   │  Orders    │◄──────▶│  Entries │ │
│                   │  Cashiers  │        │          │ │
│                   │  Settings  │        │          │ │
│                   └────────────┘        └────┬─────┘ │
│                                              │       │
└──────────────────────────────────────────────┼───────┘
                                               │
                              ☁️ When Online ☁️  │
                                               ▼
                                    ┌──────────────────┐
                                    │    Supabase       │
                                    │    ═══════════    │
                                    │  🔐 Auth          │
                                    │  🗄️ PostgreSQL    │
                                    │  📦 Storage       │
                                    └──────────────────┘
```

**How sync works:**
1. Every local mutation (create product, place order, etc.) creates a **sync queue entry**
2. The **SyncService** watches the queue and processes entries when online
3. On each sync cycle, it also **pulls** remote changes (products, cashiers, orders)
4. **Last-Write-Wins** strategy resolves conflicts using `updated_at` timestamps
5. Failed entries are retried up to 5 times with exponential backoff

---

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

---

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

---

<p align="center">
  <strong>Built with ❤️ using Flutter</strong>
</p>

<p align="center">
  <sub>Designed for Saudi retail • Offline-first • ZATCA compliant</sub>
</p>
