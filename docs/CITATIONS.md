# References & Data Citations

AgriVault's market intelligence module, agrometeorological forecast analytics, and engineering stack rely on official public data sources and maintained open-source libraries. All statutory commodity figures and APIs are documented below for auditability.

---

## 1. Agricultural Policy, MSP & Trade Data (India)

Commodity reference benchmarks in `lib/services/market_insights_service.dart` are curated from official Government of India releases:

| Domain | Source Authority | Reference Scope Covered in App |
|---|---|---|
| **Minimum Support Prices (MSP)** | Commission for Agricultural Costs and Prices (CACP) / Press Information Bureau (PIB), Cabinet Committee on Economic Affairs (CCEA) | **Kharif 2026–27** (₹/qtl): Paddy Common ₹2,441 (Grade A ₹2,461), Bajra ₹2,900, Jowar Hybrid ₹4,023 (Maldandi ₹4,073), Maize ₹2,410, Tur/Arhar ₹8,450, Soybean Yellow ₹5,708.<br>**Rabi RMS 2026–27 & 2027–28** (₹/qtl): Wheat ₹2,585 (2026–27) / ₹2,610 (2027–28); Chickpeas/Chana ₹5,875 (2026–27) / ₹5,958 (2027–28). |
| **Foreign Trade & EXIM Quotas** | Directorate General of Foreign Trade (DGFT), Ministry of Commerce & Industry | Wheat restricted/prohibited regime with calibrated quotas (e.g., 25 LMT windows and G2G allocations); Basmati and Non-Basmati rice under HSN `1006` classifications; Tur & Urad free import policy extended up to March 31, 2027 (DGFT Notification No. 72/2025-26); Chana buffer procurement via NAFED/NCCF. |
| **Government Welfare & Market Infrastructure Schemes** | Ministry of Agriculture & Farmers Welfare (MoA&FW) | **PM-KISAN** (₹6,000/yr direct transfer, extended 2026–27 to 2030–31), **e-NAM** (1,656+ integrated mandis), **PM-AASHA** (NAFED/NCCF MSP procurement), **PMFBY** (crop insurance integrated with AgriStack), and **Agriculture Infrastructure Fund (AIF)**. |

---

## 2. Live Weather & Soil-Outlook Data

- **Open-Meteo Forecast API** (`https://api.open-meteo.com/v1/forecast`):
  Provides 7-day forecast datasets (`current`, `hourly`, and `daily` variables) across 6 Indian grain trading hubs (**Nagpur**, **Indore**, **Karnal**, **Jaipur**, **Nashik**, **Lucknow**) used by `MarketInsightsService.evaluateHarvestOutlook`.
  Open-Meteo Weather API data is licensed under **CC BY 4.0** for **non-commercial, personal, educational, and public research use** (<10,000 requests/day without an API key; attributed in-app on `MarketInsightsScreen`). Commercial deployments require a paid Open-Meteo commercial API plan ([open-meteo.com](https://open-meteo.com/)).

---

## 3. Core Open-Source Packages (`pubspec.yaml`)

| Package | Role in AgriVault | License / Registry |
|---|---|---|
| `sqflite` & `path` | Local multi-tenant SQLite relational ledger (`Schema v12`) | [pub.dev/packages/sqflite](https://pub.dev/packages/sqflite) |
| `firebase_core`, `firebase_auth`, `firebase_storage`, `google_sign_in` | User authentication and tenant-scoped cloud snapshot backup/restore *(forks/published builds must use their own Firebase project credentials)* | [firebase.google.com](https://firebase.google.com/) |
| `provider` | Reactive state propagation (`ProfileProvider`, `LocaleProvider`) | [pub.dev/packages/provider](https://pub.dev/packages/provider) |
| `fl_chart` | Interactive bar charts and analytical visualizations | [pub.dev/packages/fl_chart](https://pub.dev/packages/fl_chart) |
| `pdf` (`^3.11.3`) | Printable receipts and financial PDF generation | [pub.dev/packages/pdf](https://pub.dev/packages/pdf) |
| `excel` (`^4.0.6`) | 3-sheet XLSX financial export (`Summary`, `Transactions`, `Payment Ledger`) | [pub.dev/packages/excel](https://pub.dev/packages/excel) |
| `http` | Open-Meteo REST API client | [pub.dev/packages/http](https://pub.dev/packages/http) |
| `intl` | Currency and date formatting | [pub.dev/packages/intl](https://pub.dev/packages/intl) |
| `share_plus` | Native OS share sheet for invoices, reminders, PDFs, and Excel workbooks | [pub.dev/packages/share_plus](https://pub.dev/packages/share_plus) |
| `flutter_animate`, `animations`, `google_fonts`, `settings_ui`, `animated_custom_dropdown` | Motion design, typography, and adaptive UI controls | [pub.dev](https://pub.dev) |
| `image_picker`, `path_provider`, `permission_handler`, `logger`, `flutter_launcher_icons`, `flutter_lints` | Media handling, app filesystem paths, logging, icons, and lint rules | [pub.dev](https://pub.dev) |
