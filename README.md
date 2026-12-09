<div align="center">

# 🌾 AgriVault

**Enterprise-Grade Digital Ledger, Payment Reconciliation & Market Intelligence for Grain Businesses**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%3E%3D3.2.3-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Storage](https://img.shields.io/badge/Database-Per--User%20SQLite%20(v12)-003B57?logo=sqlite&logoColor=white)](https://www.sqlite.org)
[![Cloud Sync](https://img.shields.io/badge/Sync-Offline--First%20Firebase-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Tests](https://img.shields.io/badge/Tests-21%20Passing-3DAA6D)](#quality--testing)
[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-DB944B.svg)](LICENSE)

*Built for wholesale grain merchants, mandi traders, and agricultural cleaning & packaging operators—engineered with strict multi-account isolation, WhatsApp-style offline-first cloud sync, immutable payment ledgers, and live harvest analytics.*

[Architecture](docs/ARCHITECTURE.md) · [Workflows](docs/WORKFLOWS.md) · [Deployment Guide](docs/DEPLOYMENT.md) · [Citations & Sources](docs/CITATIONS.md) · [Changelog](CHANGELOG.md)

</div>

---

## Executive Overview

**AgriVault** replaces fragile paper ledgers (*kaccha/pakka khata*) and disconnected spreadsheets with a fast, offline-first mobile workspace tailored to Indian agricultural commerce. Every transaction saves locally in milliseconds—even in zero-connectivity mandis—and synchronizes automatically to the user's private cloud vault when network connectivity is available.

### Why AgriVault Stands Out
- **Zero-Leak Multi-Account Isolation**: Each Firebase-authenticated account operates inside its own dedicated SQLite database (`agrivault_<uid>.db`), preventing cross-account data exposure on shared phones.
- **WhatsApp-Style Offline-First Sync**: Instant local persistence (`Saved locally` → `Syncing to cloud...` → `Synced`) with debounced background uploads, lifecycle retry, and automatic cloud restore when logging into a fresh device.
- **Financial Integrity via Immutable Event Ledger**: Payments are never overwritten—every full or partial settlement is appended to `payment_events` with UTR/cheque references, preserving legacy baselines and supporting full workbook reconciliation.
- **Actionable Business & Agricultural Intelligence**: Deterministic customer health scoring (`0–100`) with transparent score breakdowns, plus real-time 7-day harvest/drought outlooks powered by Open-Meteo and verified Indian MSP, EXIM, and scheme references.

---

## Core Capabilities

| Domain | Highlights | Key Source |
| :--- | :--- | :--- |
| **Trade & Service Operations** | Record **Grain Trade** (**Sale** / **Purchase**) and **Cleaning & Packaging** (PP bags, medicine balls, labour, custom grains) with instant total calculation & full edit support | [`tran_page.dart`](lib/pages/tran_page.dart) |
| **Unified People Ledger** | Single person record across both Grain Trade & Cleaning Work (`All` / `Grain Trade` / `Cleaning` segmented tabs), contact/address/notes editor, and one-tap payment reminders | [`party_directory_page.dart`](lib/pages/party_directory_page.dart) |
| **Immutable Payment Ledger** | Auto-status on creation (`Credit` → Pending; `Cash/Cheque/Online` → Paid), partial settlements, mandatory UTR/Cheque references, and Outstanding Dues sheet | [`payment_service.dart`](lib/services/payment_service.dart) |
| **Customer Intelligence** | `0–100` health score (`40%` payment discipline, `30%` volume, `20%` frequency, `10%` tenure) with explicit status explanations & risk factors | [`customer_intelligence_service.dart`](lib/services/customer_intelligence_service.dart) |
| **Market & Weather Insights** | Selectable Indian grain belts, live Open-Meteo weather & soil moisture, 7-day drought/rain/harvest outlook, official India MSP rates, DGFT EXIM policies & Govt. schemes | [`market_insights_service.dart`](lib/services/market_insights_service.dart) |
| **PDF & Excel Reporting** | Isolate-powered 3-sheet workbook generator (`Summary`, `Transactions`, `Payment Ledger` + reconciliation check) exporting real `.pdf` and `.xlsx` files | [`export_service.dart`](lib/services/export_service.dart) |
| **Printable Receipts** | Share clean PNG business receipts (hiding internal audit logs and highlighting Paid vs. Balance Due) directly to WhatsApp/email | [`transaction_details_page.dart`](lib/pages/transaction_details_page.dart) |
| **Search & Multi-Filter History** | Full-text search across names, grains, notes, methods & payment references, plus filters for Work Type, Sale/Purchase, Grain Type, Payment Status & Date Range | [`history_page.dart`](lib/pages/history_page.dart) |
| **Bilingual & Adaptive UI** | 4-tab Material 3 navigation shell (`Home`, `History`, `People`, `Insights`), Light/Dark theme, English / **हिन्दी** toggle, and custom grain-themed refresh animations | [`main_shell.dart`](lib/pages/main_shell.dart) |

---

## Architecture Snapshot

```mermaid
flowchart LR
    UI["Flutter UI (MainShell, Pages & Providers)"] --> DB["DatabaseHelper (agrivault_&lt;uid&gt;.db)"]
    DB -->|Instant Local Save| SQLite[("Per-User SQLite v12")]
    DB -->|onLocalMutation Hook| Sync["SyncService (Debounced Queue)"]
    Sync -->|Online Auto-Upload| Storage[("Firebase Storage: users/&lt;uid&gt;/backups/latest.json")]
    Storage -->|Fresh Device Auto-Restore| DB
    Auth["Firebase Auth + Google Sign-In"] -->|UID Isolation & DB Switch| DB
```

For full schema definitions, migration history (`v1 → v12`), payment math, and sync state transitions, see [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) and [`docs/WORKFLOWS.md`](docs/WORKFLOWS.md).

---

## Project Structure

```text
agrivault/
├── .github/
│   └── workflows/
│       └── ci.yml                       # Automated analyze, test & APK build pipeline
├── android/                             # Android Gradle config, manifest & Firebase config
├── docs/
│   ├── ARCHITECTURE.md                  # System architecture, DB schema v12 & sync design
│   ├── CITATIONS.md                     # Official data sources, APIs & package citations
│   ├── DEPLOYMENT.md                    # Android APK/AAB, Firebase rules & iOS/TestFlight guide
│   └── WORKFLOWS.md                     # Business, payment, export & sync workflows
├── lib/
│   ├── assets/                          # Brand logo, grain artwork & UI icons
│   ├── models/                          # Transaction, Party, PaymentEvent & CustomerHealthScore
│   ├── pages/                           # Feature screens, MainShell & styled form components
│   ├── providers/                       # ProfileProvider, ThemeProvider & LocaleProvider
│   ├── services/                        # DatabaseHelper, SyncService, BackupService, ExportService, etc.
│   ├── theme/                           # Material 3 Light & Dark themes (AppTheme)
│   ├── utils/                           # Design tokens (app_constants) & bilingual strings (app_strings)
│   ├── widgets/                         # AgriCard, GrainRefreshLoader, PaymentUpdateDialog, ShimmerCard
│   └── main.dart                        # Application entry point & route wiring
├── test/
│   └── widget_test.dart                 # Unit & widget test suite (21 passing tests)
├── CHANGELOG.md                         # Release notes & version milestones
├── CONTRIBUTING.md                      # Development & contribution guidelines
├── LICENSE                              # Apache License 2.0
├── NOTICE                               # Mandatory author attribution & third-party notices
└── pubspec.yaml                         # Dependencies & asset manifest
```

---

## Quick Start

### Prerequisites
- **Flutter SDK** `>= 3.24` (Dart `>= 3.2.3 < 4.0.0`)
- **Android Studio / Android SDK** (for Android builds)
- **Firebase Project** with **Authentication** (Email/Password + Google Sign-In) and **Firebase Storage** enabled

### Local Setup
```bash
# 1. Clone the repository
git clone https://github.com/Hariom459/agrivault.git
cd agrivault

# 2. Install Dart/Flutter dependencies
flutter pub get

# 3. Verify static analysis & unit/widget tests
flutter analyze
flutter test

# 4. Run on a connected Android device or emulator
flutter run
```

### Build Release APK
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

See [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md) for Firebase Storage security rules, release keystore signing, and Apple iOS/TestFlight instructions.

---

## Quality & Testing

- **Static Analysis**: `flutter analyze --no-pub` — **0 issues**
- **Automated Tests**: `flutter test --no-pub` — **21/21 passing**, covering:
  - Model serialization (`Transaction`, `TradeDirection`, `Party` service capability flags)
  - `GrainRefreshLoader` & `GrainRefreshOverlay` animation rendering
  - `CustomerIntelligenceService` status reason & risk factor logic
  - `OpenMeteoMarketInsightsService` 7-day drought/moisture/boom outlook evaluation & MSP/EXIM/scheme data
  - `PartyLedgerPage` segmented filtering (`All` / `Grain Trade` / `Cleaning Work`) & `EditPartyContactDialog`
  - `HistoryPage` multi-criteria filter engine (`applyHistoryFilters`)
  - `ExportService` PDF (`%PDF`) and Excel (`PK`/`.xlsx`) generation with Unicode sanitization
  - Per-account DB filename isolation (`dbNameForUid`) & `SyncService` offline queue/recovery/auto-restore
  - `AppStrings` English ↔ Hindi switching

---

## Attribution, Citations & License

- **Author & Mandatory Attribution:** Created by **Hariom Pareek (`Hariom459`)**. Licensed under the [**Apache License, Version 2.0**](LICENSE). Any public use, fork, redistribution, or published build **must** preserve the copyright notice, document file modifications, and include the [`NOTICE`](NOTICE) attribution file giving visible credit to the author.
- **Third-Party Data & Service Boundaries:** All external agricultural, meteorological (Open-Meteo non-commercial/CC BY 4.0 terms), and open-source citations are documented in [`docs/CITATIONS.md`](docs/CITATIONS.md). Contributors publishing their own builds must configure their own Firebase project rather than reusing the author's Firebase resources.
