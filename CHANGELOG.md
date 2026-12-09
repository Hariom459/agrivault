# Changelog

All notable changes to **AgriVault** are documented in this file.

## [1.1.0] - 2026-12-09

### Added
- **Per-Account Local Storage & Offline-First Sync**:
  - Isolated SQLite database per authenticated Firebase UID (`agrivault_<uid>.db`) with owner-verified legacy migration and clean connection teardown on sign-out (`DatabaseHelper`, `AuthService`).
  - WhatsApp-style `SyncService` (`Saved locally` → `Syncing to cloud...` → `Synced`) with 2s debounced auto-upload, lifecycle retry, and automatic cloud restore on fresh logins.
  - Live sync status pill on Home (`_SyncStatusPill`).
- **Unified People Ledger & Contact Management**:
  - Merged same-name customers/farmers into a single unified party record (`v10` DB migration) with `Grain Trade` & `Cleaning Work` capability chips.
  - Segmented `All` / `Grain Trade` / `Cleaning` tabs inside `PartyLedgerPage` with dynamic segment stats.
  - Stateful `EditPartyContactDialog` (phone, address, notes) and one-tap payment reminder sharing.
- **Transaction Enhancements**:
  - `TradeDirection` (`Sale` / `Purchase`) selector for Grain Trade (`v11` DB schema).
  - Custom grain entry (`Other (Custom)`) and full transaction edit support (`/edit_transaction`).
  - Clean printable receipt capture mode in `TransactionDetailsPage`.
- **Real PDF & Excel Export**:
  - Implemented `ExportService.exportToPdf` (`.pdf`) and `ExportService.exportToExcel` (3-sheet `.xlsx`) with OS share integration.
- **Market Insights & Customer Intelligence**:
  - Upgraded `OpenMeteoMarketInsightsService` with 6 selectable Indian grain hubs, 7-day harvest/drought/moisture outlook, official India MSP rates, DGFT EXIM policies, and central schemes.
  - Added `statusReason` and 4-pillar score breakdown bars to `CustomerIntelligenceScreen`.
- **Navigation, History Filters & UX**:
  - 4-tab `MainShell` bottom navigation (`Home`, `History`, `People`, `Insights`), bilingual English/Hindi (`LocaleProvider`, `AppStrings`) toggle, interactive `AnalyticsPage` tooltips & top-grains card, `GrainRefreshLoader` overlay, and multi-criteria `HistoryPage` filters (Work Type, Grain Sale/Purchase, Grain Type, Payment Status, Date Range).

### Fixed
- Awaited async transaction persistence before popping `TransactionPage` so Recent Activity refreshes immediately.
- Persisted `transactionNote` on `DatabaseHelper.createTransaction`.
- Fixed `AnalyticsPage._forecastNextMonth` to average the 3 most recent months instead of the 3 oldest.
- Made all schema column migrations idempotent via `_addColumnIfNotExists` and aligned `schemaVersion` metadata.
- Coalesced concurrent `ProfileProvider` loads and made `ensureUserProfile` safe against `UNIQUE constraint failed: users.email`.
- Guarded `FileImage` checks with `.existsSync()`, added `mounted` guards in `BackupPage`, surfaced password-reset errors, and declared `INTERNET` permission in `AndroidManifest.xml`.

## [1.0.0] - Initial Release
- Core Grain Purchase/Sale & Cleaning/Packaging ledger with SQLite storage, Firebase Auth & Google Sign-In, manual Cloud Backup/Restore, Customer Intelligence, and Market Insights foundation.
